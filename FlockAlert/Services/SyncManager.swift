import Foundation
import SwiftData
import CoreLocation

// Orchestrates fetching camera data from Overpass + local seed file,
// deduplicates against SwiftData store, and exposes sync state.

@MainActor
final class SyncManager: ObservableObject {
    @Published var state: SyncState = .idle
    @Published var totalCameraCount: Int = 0
    /// Flips to true once the bundled seed has finished importing (or was already
    /// present). The map waits on this so it can reload pins the moment the full
    /// nationwide dataset lands, instead of showing an empty map on first launch.
    @Published var seedReady: Bool = false

    private let overpass = OverpassAPIClient.shared
    private var modelContext: ModelContext?

    func configure(with context: ModelContext) {
        self.modelContext = context
        countCameras(context: context)
    }

    // MARK: - Seed Data (bundled JSON)

    /// Imports the bundled nationwide camera seed on a BACKGROUND context so the
    /// main thread (and the UI) never blocks. The seed is ~148k cameras, so doing
    /// this synchronously on the main actor froze the app on first launch ("locked
    /// up on first startup" review reports). A dedicated background ModelContext
    /// writes to the same persistent store; the main context sees the rows on its
    /// next fetch.
    func ensureSeedLoaded(container: ModelContainer, near: CLLocationCoordinate2D?) async {
        // V4: grew the seed from ~7.7k clustered cameras to ~148k nationwide, so
        // every user sees cameras near them without waiting on the Overpass API.
        let key = "seedDataLoadedV4"
        if UserDefaults.standard.bool(forKey: key) {
            seedReady = true
            return
        }

        // Import in two phases inside ONE background context: the user's region
        // first (so the map paints in under a second), then the rest of the country
        // in the background. The caller is resumed after phase one.
        let priorityCenter = near
        await withCheckedContinuation { (cont: CheckedContinuation<Void, Never>) in
            Task.detached(priority: .userInitiated) {
                let ctx = ModelContext(container)

                guard let url = Bundle.main.url(forResource: "SeedCameras", withExtension: "json"),
                      let data = try? Data(contentsOf: url),
                      let seeds = try? JSONDecoder().decode([SeedCamera].self, from: data)
                else { cont.resume(); return }

                // A returning user may already hold the old seed and/or synced
                // cameras. Load their coarse positions (and OSM ids) so the new seed
                // is added WITHOUT creating duplicate pins. Fresh installs get an
                // empty set here (fast path).
                var seenOSM = Set<Int64>()
                var seenCells = Set<Int64>()
                var descriptor = FetchDescriptor<Camera>()
                descriptor.propertiesToFetch = [\.latitude, \.longitude, \.osmNodeID]
                descriptor.fetchLimit = 500_000
                let existing = (try? ctx.fetch(descriptor)) ?? []
                for cam in existing {
                    if let o = cam.osmNodeID, o != 0 { seenOSM.insert(o) }
                    seenCells.insert(Self.cellKey(cam.latitude, cam.longitude))
                }

                @inline(__always)
                func insertIfNew(_ seed: SeedCamera) {
                    if seenOSM.contains(seed.o) { return }
                    let cell = Self.cellKey(seed.la, seed.ln)
                    if seenCells.contains(cell) { return }
                    seenCells.insert(cell)
                    if seed.o != 0 { seenOSM.insert(seed.o) }
                    autoreleasepool { ctx.insert(seed.toCamera()) }
                }

                // ── Phase 1: the user's immediate region, ~1.4° (~155 km). ──
                if let c = priorityCenter {
                    let half = 1.4
                    for seed in seeds
                    where abs(seed.la - c.latitude) <= half && abs(seed.ln - c.longitude) <= half {
                        insertIfNew(seed)
                    }
                    try? ctx.save()
                }
                // Let the map load the user's area now; the rest continues below.
                cont.resume()

                // ── Phase 2: the rest of the country, batched. ──
                var count = 0
                for seed in seeds {
                    insertIfNew(seed)
                    count += 1
                    if count % 2000 == 0 { try? ctx.save() }
                }
                try? ctx.save()
                UserDefaults.standard.set(true, forKey: key)
                await MainActor.run { [weak self] in
                    guard let self else { return }
                    self.seedReady = true
                    if let ctx = self.modelContext { self.countCameras(context: ctx) }
                }
            }
        }
    }

    /// Coarse ~20m grid key used to dedupe seed cameras against existing rows
    /// without an O(n) fetch per candidate.
    nonisolated private static func cellKey(_ lat: Double, _ lng: Double) -> Int64 {
        let r = 0.0002  // ~22m
        let row = Int64((lat / r).rounded())
        let col = Int64((lng / r).rounded())
        return row &* 1_000_000 &+ col
    }

    // MARK: - Overpass Sync

    func syncRegion(center: CLLocationCoordinate2D, radiusKm: Double = 10) async {
        guard let context = modelContext else { return }
        state = .syncing

        do {
            let cameras = try await overpass.fetchCameras(
                around: center,
                radiusMetres: radiusKm * 1000
            )

            var inserted = 0
            for oc in cameras {
                // Deduplicate by OSM node ID and proximity (within 15m)
                if !isDuplicate(osmID: oc.osmNodeID, lat: oc.latitude, lng: oc.longitude, context: context) {
                    context.insert(oc.toCamera())
                    inserted += 1
                }
            }

            if inserted > 0 { try? context.save() }
            countCameras(context: context)
            state = .done(count: inserted)
        } catch {
            state = .failed(error.localizedDescription)
        }
    }

    // MARK: - Helpers

    private func isDuplicate(osmID: Int64, lat: Double, lng: Double, context: ModelContext) -> Bool {
        let desc = FetchDescriptor<Camera>(
            predicate: #Predicate { $0.osmNodeID == osmID }
        )
        if let count = try? context.fetchCount(desc), count > 0 { return true }

        // Proximity check, consider within 15m a duplicate
        let latDelta = 0.000135   // ~15m in latitude degrees
        let lngDelta = latDelta
        let desc2 = FetchDescriptor<Camera>(
            predicate: #Predicate { cam in
                cam.latitude > lat - latDelta &&
                cam.latitude < lat + latDelta &&
                cam.longitude > lng - lngDelta &&
                cam.longitude < lng + lngDelta
            }
        )
        return (try? context.fetchCount(desc2)) ?? 0 > 0
    }

    private func countCameras(context: ModelContext) {
        let desc = FetchDescriptor<Camera>(predicate: #Predicate { $0.isActive })
        totalCameraCount = (try? context.fetchCount(desc)) ?? 0
    }
}

// MARK: - Seed JSON model (compact nationwide seed)

/// Compact on-disk record. Short keys keep the ~148k-row bundle small:
/// la = latitude, ln = longitude, d = facing degrees, o = OSM node id,
/// on = operator/owner name (only when known).
struct SeedCamera: Decodable {
    let la: Double
    let ln: Double
    let d: Double?
    let o: Int64
    let on: String?

    func toCamera() -> Camera {
        Camera(
            latitude: la,
            longitude: ln,
            facingDirection: d,
            fieldOfViewDegrees: 75,
            ownerType: SeedCamera.ownerType(for: on),
            ownerName: on,
            confidenceScore: 0.7,
            cameraModel: nil,
            mountType: .unknown,
            dataRetentionDays: nil,
            sourceType: .osmData,
            osmNodeID: o
        )
    }

    /// Best-effort owner classification from the operator name so pins are
    /// colour-coded and the owner filter works.
    static func ownerType(for name: String?) -> OwnerType {
        guard let n = name?.lowercased() else { return .unknown }
        if n.contains("state police") || n.contains("highway patrol")
            || n.contains("state patrol") || n.contains("dps")
            || n.contains("department of public safety") { return .statePolice }
        if n.contains("sheriff") { return .sheriffDept }
        if n.contains("police") || n.contains(" pd") || n.hasSuffix("pd")
            || n.contains("constable") { return .municipalPolice }
        if n.contains("fbi") || n.contains("dhs") || n.contains("cbp")
            || n.contains("ice") || n.contains("federal") { return .federalAgency }
        if n.contains("university") || n.contains("college")
            || n.contains("school") { return .school }
        let retail = ["lowe", "home depot", "walmart", "target", "costco",
                      "kroger", "meijer", "mall", "hoa", "homeowners",
                      "apartment", "property", "casino", "resort", "store"]
        if retail.contains(where: { n.contains($0) }) { return .privateBusiness }
        return .unknown
    }
}
