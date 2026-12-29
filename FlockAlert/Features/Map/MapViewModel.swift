import SwiftUI
import MapKit
import SwiftData
import CoreLocation
import Combine

@MainActor
final class MapViewModel: ObservableObject {
    // Map
    @Published var cameraPosition: MapCameraPosition = .userLocation(fallback: .automatic)
    @Published var visibleCameras: [Camera] = []
    @Published var cityClusters: [CityCluster] = []
    @Published var isClusterMode: Bool = false
    @Published var activeFilters = CameraFilters()
    @Published var mapStyle: MapStyle = .standard(pointsOfInterest: .excludingAll)
    @Published var isHybridMap = false
    @Published var visibleCount: Int = 0

    // Sync / stats
    @Published var syncState: SyncState = .idle
    @Published var totalCameraCount: Int = 0

    // Pin display thresholds
    // ~40 km = 0.36° lat; above this, collapse to city cluster bubbles
    private let clusterModeThreshold: Double = 0.36
    private let maxVisiblePins = 100
    private let capPinsSpanThreshold: Double = 0.08   // ~9 km, start capping to nearest 100

    // Spatial grid, O(1) proximity lookups instead of scanning all cameras.
    // With a ~148k-row nationwide store we never load everything into memory;
    // the grid holds only the cameras near the region the map is showing.
    private var spatialGrid: SpatialGrid = SpatialGrid()
    private var allCameras: [Camera] = []

    // A SECOND grid scoped to the user's physical location, kept loaded as they
    // move so proximity alerts, geofences and the widget count keep working even
    // when the map is panned to a different part of the country.
    private var proximityGrid: SpatialGrid = SpatialGrid()
    private var proximityCenter: CLLocationCoordinate2D?

    // How far around a focus point we pull cameras into the map grid. 1.2° is
    // ~130 km; the densest metros hold well under the fetch cap in that radius.
    private let loadHalfSpanDeg: Double = 1.2
    private let regionFetchLimit = 16000
    private let proximityHalfSpanDeg: Double = 0.25   // ~27 km around the user
    private let proximityFetchLimit = 6000
    /// Centre of the cameras currently in the map grid; triggers a reload once
    /// the map is panned more than ~65 km away from it.
    private var loadedCenter: CLLocationCoordinate2D?
    private let defaultUSCenter = CLLocationCoordinate2D(latitude: 39.5, longitude: -98.35)

    private var modelContext: ModelContext?
    private weak var appState: AppState?
    private let syncManager = SyncManager()
    private var hasCenteredOnUser = false
    private var lastSyncCoord: CLLocationCoordinate2D?
    private var lastRegionSpan: Double = 0
    /// The region currently on screen. Used to keep pins region-limited when a
    /// background sync completes, so panning/zooming never makes pins "disappear."
    private var lastRegion: MKCoordinateRegion?
    private var cancellables = Set<AnyCancellable>()
    private var prefetchedClusterIDs: Set<String> = []

    // Debounce region changes so Overpass isn't hit on every tiny pan
    private var regionSubject = PassthroughSubject<MKCoordinateRegion, Never>()
    // Fired immediately when user zooms INTO a city from cluster mode
    private var zoomInSubject  = PassthroughSubject<MKCoordinateRegion, Never>()
    private var wasInClusterMode = false

    func setup(appState: AppState, modelContext: ModelContext) {
        guard self.appState == nil else { return }
        self.appState  = appState
        self.modelContext = modelContext

        syncManager.configure(with: modelContext)
        bindSyncState()
        bindLocationUpdates(appState: appState)
        setupRegionDebounce()

        let startCenter = appState.userLocation?.coordinate ?? defaultUSCenter
        if let loc = appState.userLocation {
            centerOnUserIfNeeded(loc)
        }

        // Import the bundled nationwide seed on a background context (never blocks
        // the UI), then load the cameras around wherever the map is pointed so pins
        // appear the instant the data lands.
        Task { [weak self] in
            guard let self else { return }
            let seedFocus = self.appState?.userLocation?.coordinate ?? self.lastRegion?.center
            await self.syncManager.ensureSeedLoaded(container: modelContext.container, near: seedFocus)
            let center = self.lastRegion?.center ?? self.appState?.userLocation?.coordinate ?? startCenter
            await self.loadCameras(around: center)
            // Top up with fresh Overpass data for the user's immediate area.
            if let loc = self.appState?.userLocation {
                await self.syncAndReload(center: loc.coordinate, radiusKm: 10)
            }
        }
    }

    // MARK: - Camera Loading (region-scoped)

    /// Pulls the cameras within ~130 km of `center` from the store and rebuilds the
    /// map grid. Bounded by `regionFetchLimit`, so memory stays flat no matter how
    /// large the nationwide store grows.
    private func loadCameras(around center: CLLocationCoordinate2D) async {
        guard let context = modelContext else { return }
        let half = loadHalfSpanDeg
        let minLat = center.latitude - half
        let maxLat = center.latitude + half
        let minLng = center.longitude - half
        let maxLng = center.longitude + half

        var descriptor = FetchDescriptor<Camera>(predicate: #Predicate { cam in
            cam.isActive &&
            cam.latitude >= minLat && cam.latitude <= maxLat &&
            cam.longitude >= minLng && cam.longitude <= maxLng
        })
        descriptor.fetchLimit = regionFetchLimit
        let cameras = (try? context.fetch(descriptor)) ?? []

        let grid = SpatialGrid()
        grid.build(cameras: cameras)
        self.allCameras = cameras
        self.spatialGrid = grid
        self.loadedCenter = center
        self.totalCameraCount = syncManager.totalCameraCount
        self.refreshVisibleForCurrentRegion()
    }

    /// True once the map has panned far enough from the loaded cameras that we
    /// should pull in the new area.
    private func needsRegionReload(for center: CLLocationCoordinate2D) -> Bool {
        guard let loaded = loadedCenter else { return true }
        let threshold = loadHalfSpanDeg * 0.5   // ~65 km
        return abs(center.latitude - loaded.latitude) > threshold
            || abs(center.longitude - loaded.longitude) > threshold
    }

    func refreshForRegion(_ region: MKCoordinateRegion) {
        lastRegion = region
        let c = region.center
        let latSpan = region.span.latitudeDelta
        let lngSpan = region.span.longitudeDelta

        // ── Cluster mode: zoomed out past ~40 km ─────────────────────
        if latSpan >= clusterModeThreshold {
            isClusterMode = true
            wasInClusterMode = true
            visibleCameras = []
            cityClusters = buildClusters(near: c, latDelta: latSpan * 0.65, lngDelta: lngSpan * 0.65)
            visibleCount = 0  // count unknown, don't show inaccurate numbers
            regionSubject.send(region)
            prefetchClustersBackground(cityClusters)
            return
        }

        // ── Individual pin mode ───────────────────────────────────────
        let comingFromClusters = wasInClusterMode
        isClusterMode = false
        wasInClusterMode = false
        cityClusters = []

        let nearby = spatialGrid.cameras(
            near: c,
            latDelta: latSpan * 0.65,
            lngDelta: lngSpan * 0.65
        )
        let filtered = applyActiveFilters(to: nearby)

        // Cap to nearest 100 when the view is wide enough to have many cameras
        if latSpan > capPinsSpanThreshold && filtered.count > maxVisiblePins {
            let centerLoc = CLLocation(latitude: c.latitude, longitude: c.longitude)
            let capped = filtered
                .sorted { centerLoc.distance(from: $0.clLocation) < centerLoc.distance(from: $1.clLocation) }
                .prefix(maxVisiblePins)
            visibleCameras = Array(capped)
        } else {
            visibleCameras = filtered
        }

        visibleCount = nearby.count

        // Zoomed into a city from cluster view → fetch from Overpass immediately
        if comingFromClusters {
            zoomInSubject.send(region)
        } else {
            regionSubject.send(region)
        }
    }

    // Groups cameras into geographic cells and computes a centroid + count for
    // each. Grouping by position (not city name) keeps cluster bubbles spread
    // across the map even though the nationwide seed carries no city labels; when
    // a camera in the cell does have a city name (e.g. a community report) we use
    // it, otherwise the bubble just shows its count.
    private func buildClusters(near center: CLLocationCoordinate2D, latDelta: Double, lngDelta: Double) -> [CityCluster] {
        // Use a wider window so clusters near the edge still show
        let nearby = spatialGrid.cameras(near: center, latDelta: latDelta * 2.0, lngDelta: lngDelta * 2.0)
        let filtered = applyActiveFilters(to: nearby)

        // Cell size scales with zoom so you get a readable number of bubbles at
        // any altitude (coarser when zoomed way out, finer when closer in).
        let cellDeg = max(0.08, min(0.5, latDelta * 0.5))

        struct CellKey: Hashable { let r: Int; let c: Int }
        var groups: [CellKey: [Camera]] = [:]
        for cam in filtered {
            let k = CellKey(r: Int((cam.latitude / cellDeg).rounded()),
                            c: Int((cam.longitude / cellDeg).rounded()))
            groups[k, default: []].append(cam)
        }

        return groups.compactMap { _, cams -> CityCluster? in
            guard !cams.isEmpty else { return nil }
            let avgLat = cams.map(\.latitude).reduce(0, +) / Double(cams.count)
            let avgLng = cams.map(\.longitude).reduce(0, +) / Double(cams.count)
            let city  = cams.first(where: { ($0.city?.isEmpty == false) })?.city ?? ""
            let state = cams.first(where: { ($0.state?.isEmpty == false) })?.state ?? ""
            return CityCluster(
                id: "\(Int(avgLat * 1000)),\(Int(avgLng * 1000))",
                city: city,
                state: state,
                coordinate: CLLocationCoordinate2D(latitude: avgLat, longitude: avgLng),
                count: cams.count
            )
        }.sorted { $0.count > $1.count }  // biggest clusters on top
    }

    // MARK: - Background Prefetch

    private func prefetchClustersBackground(_ clusters: [CityCluster]) {
        let newClusters = clusters
            .filter { !prefetchedClusterIDs.contains($0.id) }
            .prefix(5)
        guard !newClusters.isEmpty else { return }

        for cluster in newClusters {
            prefetchedClusterIDs.insert(cluster.id)
        }

        Task.detached(priority: .background) { [weak self] in
            for (index, cluster) in newClusters.enumerated() {
                if index > 0 {
                    try? await Task.sleep(nanoseconds: 500_000_000) // 0.5s stagger
                }
                await self?.syncAndReload(center: cluster.coordinate, radiusKm: 15)
            }
        }
    }

    private func setupRegionDebounce() {
        // Normal debounced sync for panning/zooming within pin mode
        regionSubject
            .debounce(for: .seconds(0.8), scheduler: DispatchQueue.main)
            .filter { [weak self] region in
                guard let self else { return false }
                let span = region.span.latitudeDelta
                let moved = self.lastSyncCoord.map {
                    abs($0.latitude  - region.center.latitude)  > span * 0.3 ||
                    abs($0.longitude - region.center.longitude) > span * 0.3
                } ?? true
                let spanChanged = abs(span - self.lastRegionSpan) > self.lastRegionSpan * 0.5
                return moved || spanChanged
            }
            .sink { [weak self] region in
                guard let self else { return }
                self.lastSyncCoord  = region.center
                self.lastRegionSpan = region.span.latitudeDelta
                let radius = min(50, max(5, region.span.latitudeDelta * 111))
                Task { await self.syncAndReload(center: region.center, radiusKm: radius) }
            }
            .store(in: &cancellables)

        // Immediate sync when user zooms into a city from cluster view
        zoomInSubject
            .debounce(for: .milliseconds(400), scheduler: DispatchQueue.main)
            .sink { [weak self] region in
                guard let self else { return }
                self.lastSyncCoord  = region.center
                self.lastRegionSpan = region.span.latitudeDelta
                let radius = min(50, max(5, region.span.latitudeDelta * 111))
                Task { await self.syncAndReload(center: region.center, radiusKm: radius) }
            }
            .store(in: &cancellables)
    }

    // MARK: - Filters

    func applyFilters() {
        refreshVisibleForCurrentRegion()
    }

    /// The region-limited, filtered, distance-capped set of pins for a region.
    /// Always scoped to what's on screen — never a global prefix — so pins can't
    /// jump to unrelated cameras or vanish after a sync.
    private func computeVisiblePins(for region: MKCoordinateRegion) -> [Camera] {
        let c = region.center
        let latSpan = region.span.latitudeDelta
        let lngSpan = region.span.longitudeDelta
        let nearby = spatialGrid.cameras(near: c, latDelta: latSpan * 0.65, lngDelta: lngSpan * 0.65)
        let filtered = applyActiveFilters(to: nearby)
        if latSpan > capPinsSpanThreshold && filtered.count > maxVisiblePins {
            let centerLoc = CLLocation(latitude: c.latitude, longitude: c.longitude)
            return Array(
                filtered
                    .sorted { centerLoc.distance(from: $0.clLocation) < centerLoc.distance(from: $1.clLocation) }
                    .prefix(maxVisiblePins)
            )
        }
        return filtered
    }

    /// Refresh what's on screen for the region we're actually looking at. Called
    /// after a background sync or a filter change so the CURRENT view updates in
    /// place. This is the fix for pins flickering/disappearing on pan and zoom.
    private func refreshVisibleForCurrentRegion() {
        guard let region = lastRegion else {
            // No map region yet (cold launch). Prefer pins near the user; otherwise
            // show a small sample so the map is never blank.
            if let loc = appState?.userLocation {
                let r = MKCoordinateRegion(center: loc.coordinate, latitudinalMeters: 3000, longitudinalMeters: 3000)
                visibleCameras = computeVisiblePins(for: r)
            } else {
                let filtered = applyActiveFilters(to: allCameras)
                visibleCameras = filtered.count > maxVisiblePins ? Array(filtered.prefix(maxVisiblePins)) : filtered
            }
            visibleCount = visibleCameras.count
            return
        }

        if isClusterMode {
            cityClusters = buildClusters(
                near: region.center,
                latDelta: region.span.latitudeDelta * 0.65,
                lngDelta: region.span.longitudeDelta * 0.65
            )
        } else {
            visibleCameras = computeVisiblePins(for: region)
            let nearby = spatialGrid.cameras(
                near: region.center,
                latDelta: region.span.latitudeDelta * 0.65,
                lngDelta: region.span.longitudeDelta * 0.65
            )
            visibleCount = applyActiveFilters(to: nearby).count
        }
    }

    private func applyActiveFilters(to cameras: [Camera]) -> [Camera] {
        guard activeFilters.isActive else { return cameras }
        return cameras.filter { cam in
            if !activeFilters.ownerTypes.isEmpty,
               !activeFilters.ownerTypes.contains(cam.ownerType) { return false }
            if let minConf = activeFilters.minimumConfidence,
               cam.confidenceScore < minConf { return false }
            if activeFilters.verifiedOnly,
               cam.verificationCount < 3 { return false }
            return true
        }
    }

    // MARK: - Center on User

    func centerOnUserIfNeeded(_ location: CLLocation) {
        guard !hasCenteredOnUser else { return }
        hasCenteredOnUser = true
        withAnimation(.easeInOut(duration: 0.7)) {
            cameraPosition = .region(MKCoordinateRegion(
                center: location.coordinate,
                latitudinalMeters: 2500,
                longitudinalMeters: 2500
            ))
        }
    }

    // MARK: - Map Style

    func cycleMapStyle() {
        isHybridMap.toggle()
        mapStyle = isHybridMap
            ? .hybrid(elevation: .realistic, pointsOfInterest: .excludingAll)
            : .standard(pointsOfInterest: .excludingAll)
    }

    // MARK: - FOV Polygon

    func fovPolygon(for camera: Camera) -> [CLLocationCoordinate2D] {
        guard let facing = camera.facingDirection,
              let fov   = camera.fieldOfViewDegrees else { return [] }
        let centre = camera.coordinate
        let range: Double = 80
        var pts: [CLLocationCoordinate2D] = [centre]
        for i in 0...12 {
            let angle = facing - fov / 2 + (fov / 12) * Double(i)
            pts.append(offset(from: centre, bearing: angle, metres: range))
        }
        pts.append(centre)
        return pts
    }

    // MARK: - Location / Proximity

    private func bindLocationUpdates(appState: AppState) {
        appState.$userLocation
            .compactMap { $0 }
            // Throttle more aggressively, proximity check only every 5 seconds
            .throttle(for: .seconds(5), scheduler: DispatchQueue.main, latest: true)
            .sink { [weak self] loc in
                guard let self else { return }
                self.centerOnUserIfNeeded(loc)
                Task { await self.refreshProximity(for: loc) }
            }
            .store(in: &cancellables)
    }

    /// Proximity, geofencing and the widget count run off a grid scoped to the
    /// user's PHYSICAL location, reloaded as they travel. Keeping it separate from
    /// the map grid means alerts keep firing even while the map is panned to a
    /// different city, and the grid stays tiny regardless of the nationwide store.
    @MainActor
    private func refreshProximity(for location: CLLocation) async {
        guard let appState, let context = modelContext else { return }

        // Reload the proximity grid when the user travels more than ~14 km from
        // where it was last centred, so coverage stays ahead of them.
        let needsReload = proximityCenter.map {
            abs(location.coordinate.latitude  - $0.latitude)  > proximityHalfSpanDeg * 0.5 ||
            abs(location.coordinate.longitude - $0.longitude) > proximityHalfSpanDeg * 0.5
        } ?? true
        if needsReload {
            let half = proximityHalfSpanDeg
            let minLat = location.coordinate.latitude - half
            let maxLat = location.coordinate.latitude + half
            let minLng = location.coordinate.longitude - half
            let maxLng = location.coordinate.longitude + half
            var d = FetchDescriptor<Camera>(predicate: #Predicate { cam in
                cam.isActive &&
                cam.latitude >= minLat && cam.latitude <= maxLat &&
                cam.longitude >= minLng && cam.longitude <= maxLng
            })
            d.fetchLimit = proximityFetchLimit
            let cams = (try? context.fetch(d)) ?? []
            let g = SpatialGrid()
            g.build(cameras: cams)
            proximityGrid = g
            proximityCenter = location.coordinate
        }

        let radius = appState.alertRadiusMetres
        let nearby = proximityGrid.cameras(
            near: location.coordinate,
            latDelta: 0.05,   // ~5.5 km
            lngDelta: 0.05
        )

        var nearest: Camera?
        var minDist = Double.infinity
        for cam in nearby {
            let dd = location.distance(from: cam.clLocation)
            if dd < minDist { minDist = dd; nearest = cam }
        }

        let showNearest  = minDist <= radius * 3 ? nearest  : nil
        let showDistance = minDist <= radius * 3 ? minDist  : nil

        let fenceList = nearby
            .sorted { location.distance(from: $0.clLocation) < location.distance(from: $1.clLocation) }

        // Real "cameras near you" count for the home-screen widget, active
        // cameras within 5 miles.
        let widgetRadiusM = 8047.0  // 5 miles
        let wideSlice = proximityGrid.cameras(
            near: location.coordinate,
            latDelta: 0.16,
            lngDelta: 0.18
        )
        let within5Miles = wideSlice.filter {
            $0.isActive && location.distance(from: $0.clLocation) <= widgetRadiusM
        }
        let within5IDs = Set(within5Miles.map { $0.id })

        // Re-engagement: alert when new cameras get mapped within 5 miles (rate-limited).
        NewCameraWatcher.shared.evaluate(nearbyCameraIDs: within5IDs)

        appState.updateNearestCamera(showNearest, distance: showDistance)
        appState.updateWidgetNearbyCount(within5Miles.count)
        appState.geofenceManager.refresh(with: Array(fenceList.prefix(20)), radius: radius)
    }

    private func bindSyncState() {
        syncManager.$state
            .receive(on: DispatchQueue.main)
            .sink { [weak self] state in
                self?.syncState = state
                if case .done(let inserted) = state, inserted > 0 {
                    Task { [weak self] in
                        guard let self else { return }
                        let center = self.lastRegion?.center ?? self.loadedCenter ?? self.defaultUSCenter
                        await self.loadCameras(around: center)
                    }
                }
            }
            .store(in: &cancellables)

        syncManager.$totalCameraCount
            .receive(on: DispatchQueue.main)
            .assign(to: &$totalCameraCount)

        // When the full nationwide seed finishes importing, reload the area the
        // map is showing so freshly imported cameras appear without a relaunch.
        syncManager.$seedReady
            .receive(on: DispatchQueue.main)
            .filter { $0 }
            .sink { [weak self] _ in
                guard let self else { return }
                let center = self.lastRegion?.center ?? self.loadedCenter
                    ?? self.appState?.userLocation?.coordinate ?? self.defaultUSCenter
                Task { await self.loadCameras(around: center) }
            }
            .store(in: &cancellables)
    }

    private func syncAndReload(center: CLLocationCoordinate2D, radiusKm: Double) async {
        // Show local cameras for the new area immediately, then fold in anything
        // fresh from Overpass (a successful sync reloads again via bindSyncState).
        if needsRegionReload(for: center) {
            await loadCameras(around: center)
        }
        await syncManager.syncRegion(center: center, radiusKm: radiusKm)
    }

    /// User-triggered retry after a failed sync (all Overpass mirrors were busy).
    /// Re-runs the fetch for whatever region is on screen, falling back to the
    /// user's location if the map hasn't reported a region yet.
    func retrySync() {
        let center = lastRegion?.center ?? appState?.userLocation?.coordinate
        guard let center else { return }
        let radius = lastRegion.map { min(50, max(5, $0.span.latitudeDelta * 111)) } ?? 10
        Task { await syncAndReload(center: center, radiusKm: radius) }
    }

    private func offset(from coord: CLLocationCoordinate2D, bearing: Double, metres: Double) -> CLLocationCoordinate2D {
        let R = 6371000.0
        let b = bearing.toRadians
        let d = metres / R
        let lat1 = coord.latitude.toRadians
        let lon1 = coord.longitude.toRadians
        let lat2 = asin(sin(lat1) * cos(d) + cos(lat1) * sin(d) * cos(b))
        let lon2 = lon1 + atan2(sin(b) * sin(d) * cos(lat1), cos(d) - sin(lat1) * sin(lat2))
        return CLLocationCoordinate2D(latitude: lat2.toDegrees, longitude: lon2.toDegrees)
    }
}

// MARK: - City Cluster Model

struct CityCluster: Identifiable {
    let id: String
    let city: String
    let state: String
    let coordinate: CLLocationCoordinate2D
    let count: Int
}

// MARK: - Spatial Grid (O(1) region lookups)

final class SpatialGrid {
    private var grid: [GridKey: [Camera]] = [:]
    private let cellSize: Double = 0.1  // ~11km cells

    struct GridKey: Hashable {
        let row: Int, col: Int
    }

    func build(cameras: [Camera]) {
        grid.removeAll()
        for cam in cameras {
            let key = GridKey(
                row: Int(cam.latitude  / cellSize),
                col: Int(cam.longitude / cellSize)
            )
            grid[key, default: []].append(cam)
        }
    }

    func cameras(near coord: CLLocationCoordinate2D, latDelta: Double, lngDelta: Double) -> [Camera] {
        let minRow = Int((coord.latitude  - latDelta) / cellSize)
        let maxRow = Int((coord.latitude  + latDelta) / cellSize)
        let minCol = Int((coord.longitude - lngDelta) / cellSize)
        let maxCol = Int((coord.longitude + lngDelta) / cellSize)

        var result: [Camera] = []
        for row in minRow...maxRow {
            for col in minCol...maxCol {
                if let cells = grid[GridKey(row: row, col: col)] {
                    result.append(contentsOf: cells)
                }
            }
        }
        return result
    }
}

// MARK: - Filter Model
struct CameraFilters: Equatable {
    var ownerTypes: Set<OwnerType> = []
    var minimumConfidence: Double? = nil
    var verifiedOnly: Bool = false
    var isActive: Bool { !ownerTypes.isEmpty || minimumConfidence != nil || verifiedOnly }
}
