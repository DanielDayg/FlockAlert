import SwiftUI
import SwiftData
import MapKit
import CoreLocation

/// "Check a place", run the same honest exposure score against ANY location, not
/// just where you're standing: your kid's school, your gym, a road-trip stop.
/// Search → we pull the documented cameras around that spot from OpenStreetMap →
/// score it. Extremely shareable ("look how many are around my daughter's school").
struct PlaceExposureView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var cameras: [Camera]

    @State private var query = ""
    @State private var results: [MKMapItem] = []
    @State private var isSearching = false
    @State private var isLoadingCameras = false
    @State private var selected: SelectedPlace?
    @State private var shareImage: UIImage?
    @State private var showShare = false
    @FocusState private var searchFocused: Bool

    @StateObject private var syncManager = SyncManager()
    @State private var configured = false

    private var activeCameras: [Camera] { cameras.filter { $0.isActive } }

    private var exposure: AreaExposure? {
        guard let selected else { return nil }
        return AreaExposure(center: selected.coordinate, activeCameras: activeCameras)
    }

    var body: some View {
        ZStack {
            Color.flockBG.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 18) {
                    header
                    searchField

                    if isSearching {
                        ProgressView().tint(Color.flockPrimary).padding(.top, 8)
                    } else if !results.isEmpty && selected == nil {
                        resultsList
                    }

                    if let selected {
                        selectedCard(selected)
                        if isLoadingCameras {
                            HStack(spacing: 8) {
                                ProgressView().tint(Color.flockPrimary)
                                Text("Pulling cameras around \(selected.shortName)…")
                                    .font(.system(size: 13))
                                    .foregroundStyle(Color.flockTextSub)
                            }
                            .padding(.top, 4)
                        } else if let exposure {
                            resultSection(exposure, place: selected)
                        }
                    }

                    disclaimer
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 60)
            }
        }
        .navigationTitle("Check a Place")
        .navigationBarTitleDisplayMode(.inline)
        .preferredColorScheme(.dark)
        .onAppear {
            if !configured { syncManager.configure(with: modelContext); configured = true }
        }
        .sheet(isPresented: $showShare) {
            if let img = shareImage, let selected {
                ShareSheet(items: [img, shareCaption(for: selected)])
            }
        }
    }

    // MARK: - Sections

    private var header: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.flockPrimary.opacity(0.12))
                    .frame(width: 76, height: 76)
                Image(systemName: "mappin.and.ellipse")
                    .font(.system(size: 32, weight: .semibold))
                    .foregroundStyle(Color.flockPrimary)
            }
            .padding(.top, 8)

            Text("Check any place")
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundStyle(Color.flockText)

            Text("A school, your gym, a friend's neighborhood, a road-trip stop, see how many surveillance cameras are watching it.")
                .font(.system(size: 14))
                .foregroundStyle(Color.flockTextSub)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
                .padding(.horizontal, 10)
        }
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Color.flockTextSub)
            TextField("", text: $query, prompt:
                Text("Search an address or place")
                    .foregroundColor(Color.flockTextSub))
                .foregroundStyle(Color.flockText)
                .focused($searchFocused)
                .submitLabel(.search)
                .autocorrectionDisabled()
                .onSubmit(runSearch)
                .onChange(of: query) { _, _ in
                    // Editing after a result means the user wants a new place.
                    if selected != nil { selected = nil }
                }
            if !query.isEmpty {
                Button {
                    query = ""; results = []; selected = nil
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Color.flockTextSub)
                }
            }
        }
        .padding(14)
        .background(Color.flockSurface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(Color.flockPrimary.opacity(0.4), lineWidth: 1)
        )
    }

    private var resultsList: some View {
        VStack(spacing: 8) {
            ForEach(results.indices, id: \.self) { i in
                let item = results[i]
                Button {
                    select(item)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "mappin.circle.fill")
                            .font(.system(size: 20))
                            .foregroundStyle(Color.flockPrimary)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.name ?? "Unknown")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(Color.flockText)
                                .lineLimit(1)
                            Text(addressLine(item))
                                .font(.system(size: 12))
                                .foregroundStyle(Color.flockTextSub)
                                .lineLimit(1)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12))
                            .foregroundStyle(Color.flockTextSub)
                    }
                    .padding(14)
                    .background(Color.flockSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func selectedCard(_ place: SelectedPlace) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "mappin.circle.fill")
                .font(.system(size: 22))
                .foregroundStyle(Color.flockPrimary)
            VStack(alignment: .leading, spacing: 2) {
                Text(place.name)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Color.flockText)
                    .lineLimit(1)
                if !place.subtitle.isEmpty {
                    Text(place.subtitle)
                        .font(.system(size: 12))
                        .foregroundStyle(Color.flockTextSub)
                        .lineLimit(1)
                }
            }
            Spacer()
        }
        .padding(14)
        .frame(maxWidth: .infinity)
        .background(Color.flockPrimary.opacity(0.10))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    @ViewBuilder
    private func resultSection(_ exposure: AreaExposure, place: SelectedPlace) -> some View {
        let level = exposure.level

        GlassCard(cornerRadius: 18) {
            VStack(spacing: 12) {
                Text(level.headline)
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .foregroundStyle(level.color)
                    .multilineTextAlignment(.center)

                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text("\(exposure.score)")
                        .font(.system(size: 54, weight: .black, design: .rounded))
                        .foregroundStyle(level.color)
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                    Text("/ 100")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.flockTextSub)
                }

                Text(subtitle(exposure, place: place))
                    .font(.system(size: 14))
                    .foregroundStyle(Color.flockTextSub)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)

                VStack(spacing: 6) {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.white.opacity(0.08)).frame(height: 10)
                            Capsule().fill(level.color)
                                .frame(width: geo.size.width * exposure.fraction, height: 10)
                        }
                    }
                    .frame(height: 10)

                    HStack {
                        Text("EXPOSURE")
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .foregroundStyle(Color.flockTextSub)
                        Spacer()
                        Text(level.label.uppercased())
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .foregroundStyle(level.color)
                    }
                }
                .padding(.top, 4)
            }
            .padding(20)
        }

        HStack(spacing: 10) {
            statPill("\(exposure.areaCount)", "within 5 miles", "dot.radiowaves.left.and.right", .flockPrimary)
            statPill("\(exposure.commuteCount)", "within 1 mile", "location.fill", .flockCaution)
            statPill(exposure.nearestLabel, "nearest camera", "camera.fill", .flockAlert)
        }

        Button {
            share(exposure, place: place)
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "square.and.arrow.up")
                Text("Share this")
            }
            .font(.system(size: 15, weight: .semibold, design: .rounded))
            .foregroundStyle(Color.flockPrimary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .background(Color.flockPrimary.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(Color.flockPrimary.opacity(0.35), lineWidth: 1)
            )
        }
    }

    private var disclaimer: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "info.circle.fill")
                .font(.system(size: 12))
                .foregroundStyle(Color.flockTextSub)
            Text("Counts come from documented ALPR camera locations on OpenStreetMap around the place you searched. New areas are pulled live, so a spot may show more cameras as the map fills in.")
                .font(.system(size: 11))
                .foregroundStyle(Color.flockTextSub.opacity(0.8))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .background(Color.flockSurface.opacity(0.5))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func statPill(_ value: String, _ label: String, _ icon: String, _ color: Color) -> some View {
        GlassCard(cornerRadius: 14) {
            VStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(color)
                Text(value)
                    .font(.system(size: 20, weight: .black, design: .rounded))
                    .foregroundStyle(Color.flockText)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                Text(label.uppercased())
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .foregroundStyle(Color.flockTextSub)
                    .tracking(0.3)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .padding(.horizontal, 4)
        }
    }

    // MARK: - Copy

    private func subtitle(_ exposure: AreaExposure, place: SelectedPlace) -> String {
        let n = exposure.areaCount
        if n == 0 {
            return "No documented ALPR cameras within 5 miles of \(place.shortName) yet. That can change, new cameras go up constantly."
        }
        return "\(n) documented ALPR camera\(n == 1 ? "" : "s") within 5 miles of \(place.shortName). Anyone driving here is almost certainly being logged."
    }

    private func shareCaption(for place: SelectedPlace) -> String {
        let n = exposure?.areaCount ?? 0
        return "\(n) surveillance cameras within 5 miles of \(place.shortName). 👁️ Check any place → Flock Alert (free on the App Store)."
    }

    // MARK: - Actions

    private func runSearch() {
        let text = query.trimmingCharacters(in: .whitespaces)
        guard text.count >= 2 else { return }
        searchFocused = false
        isSearching = true
        results = []
        selected = nil

        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = text
        MKLocalSearch(request: request).start { response, _ in
            DispatchQueue.main.async {
                self.isSearching = false
                self.results = Array((response?.mapItems ?? []).prefix(6))
            }
        }
    }

    private func select(_ item: MKMapItem) {
        let coord = item.placemark.coordinate
        let place = SelectedPlace(
            name: item.name ?? "Selected place",
            subtitle: addressLine(item),
            coordinate: coord
        )
        selected = place
        results = []
        searchFocused = false
        HapticManager.impact(.light)

        // Pull the documented cameras around this spot so the count is accurate
        // even for a place the user has never viewed on the map.
        isLoadingCameras = true
        Task {
            await syncManager.syncRegion(center: coord, radiusKm: 8)
            await MainActor.run { isLoadingCameras = false }
        }
    }

    private func share(_ exposure: AreaExposure, place: SelectedPlace) {
        shareImage = renderSurveillanceCard(count: exposure.areaCount, radiusMiles: Int(AreaExposure.areaRadiusMiles))
        showShare = shareImage != nil
    }

    private func addressLine(_ item: MKMapItem) -> String {
        let p = item.placemark
        return [p.locality, p.administrativeArea].compactMap { $0 }.joined(separator: ", ")
    }
}

// MARK: - Selected place model

struct SelectedPlace {
    let name: String
    let subtitle: String
    let coordinate: CLLocationCoordinate2D

    /// A short, share-friendly name, first component before any comma.
    var shortName: String {
        name.components(separatedBy: ",").first ?? name
    }
}
