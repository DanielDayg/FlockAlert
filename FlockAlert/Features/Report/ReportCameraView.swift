import SwiftUI
import CoreLocation
import PhotosUI
import MapKit
import SwiftData

// MARK: - Main Report View

struct ReportCameraView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.modelContext) private var modelContext

    // Location
    @State private var pinnedCoord: CLLocationCoordinate2D?
    @State private var mapRegion = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194),
        span: MKCoordinateSpan(latitudeDelta: 0.005, longitudeDelta: 0.005)
    )
    @State private var locationSnapped = false
    @State private var showMapPicker = false
    @State private var locationError: String?
    @State private var isGettingLocation = false

    // Details
    @State private var selectedOwner: OwnerType = .unknown
    @State private var notes = ""

    // Photo
    @State private var selectedPhotos: [PhotosPickerItem] = []
    @State private var photoImages: [UIImage] = []
    @State private var showCamera = false

    // Submit
    @State private var isSubmitting = false
    @State private var showSuccess = false

    /// Running tally of how many cameras this user has contributed, powers the
    /// "you're helping" moment that turns reporters into repeat contributors.
    @AppStorage("cameraReportsSubmitted") private var reportsSubmitted: Int = 0

    var body: some View {
        NavigationStack {
            ZStack {
                Color.flockBG.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 20) {

                        // ── Hero: photograph the camera ──────────────────
                        Button {
                            HapticManager.impact(.medium)
                            showCamera = true
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "camera.viewfinder")
                                    .font(.system(size: 20, weight: .bold))
                                    .foregroundStyle(Color.flockBG)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(photoImages.isEmpty ? "Photograph the camera" : "Photo added ✓, take another")
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundStyle(Color.flockBG)
                                    Text(photoImages.isEmpty
                                         ? "A quick photo is required, it's how we verify it's real"
                                         : "Tap Submit below to send your report")
                                        .font(.system(size: 11, weight: .medium))
                                        .foregroundStyle(Color.flockBG.opacity(0.85))
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                Spacer()
                            }
                            .padding(14)
                            .background(Color.flockPrimary)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                        .buttonStyle(.plain)
                        .disabled(isSubmitting)

                        // ── Section 1: Location ──────────────────────────
                        ReportSectionCard(
                            number: "1",
                            title: "Where is the camera?",
                            icon: "mappin.circle.fill",
                            isComplete: pinnedCoord != nil
                        ) {
                            VStack(spacing: 12) {
                                // Use current location button
                                Button {
                                    snapToCurrentLocation()
                                } label: {
                                    HStack(spacing: 10) {
                                        if isGettingLocation {
                                            ProgressView()
                                                .progressViewStyle(.circular)
                                                .tint(Color.flockPrimary)
                                                .scaleEffect(0.8)
                                        } else {
                                            Image(systemName: locationSnapped ? "checkmark.circle.fill" : "location.fill")
                                                .font(.system(size: 18))
                                                .foregroundStyle(locationSnapped ? Color.flockSafe : Color.flockPrimary)
                                        }
                                        Text(isGettingLocation ? "Getting your location..." :
                                             locationSnapped ? "Using your current location" : "Use My Current Location")
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundStyle(locationSnapped ? Color.flockSafe : Color.flockPrimary)
                                        Spacer()
                                    }
                                    .padding(14)
                                    .background(
                                        locationSnapped
                                            ? Color.flockSafe.opacity(0.12)
                                            : Color.flockPrimary.opacity(0.12)
                                    )
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                }
                                .disabled(isGettingLocation || locationSnapped)

                                if let err = locationError {
                                    HStack(spacing: 6) {
                                        Image(systemName: "exclamationmark.triangle.fill")
                                            .foregroundStyle(Color.flockCaution)
                                            .font(.system(size: 12))
                                        Text(err)
                                            .font(.system(size: 12))
                                            .foregroundStyle(Color.flockCaution)
                                        Spacer()
                                        Button("Open Settings") {
                                            appState.locationManager.openSettings()
                                        }
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(Color.flockPrimary)
                                    }
                                    .padding(.horizontal, 4)
                                }

                                // Divider with OR
                                HStack(spacing: 10) {
                                    Rectangle().fill(Color.flockSurface2).frame(height: 1)
                                    Text("OR")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(Color.flockTextSub)
                                    Rectangle().fill(Color.flockSurface2).frame(height: 1)
                                }

                                // Pin on map button
                                Button {
                                    showMapPicker = true
                                } label: {
                                    HStack(spacing: 10) {
                                        Image(systemName: "map.fill")
                                            .font(.system(size: 18))
                                            .foregroundStyle(Color.flockTextSub)
                                        Text(pinnedCoord != nil && !locationSnapped
                                             ? "Location pinned on map ✓"
                                             : "Drop a Pin on the Map")
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundStyle(
                                                pinnedCoord != nil && !locationSnapped
                                                    ? Color.flockSafe
                                                    : Color.flockTextSub
                                            )
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 13))
                                            .foregroundStyle(Color.flockTextSub)
                                    }
                                    .padding(14)
                                    .background(Color.flockSurface2)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                }

                                // Mini map preview when location is set
                                if let coord = pinnedCoord {
                                    MiniMapPreview(coordinate: coord)
                                        .frame(height: 130)
                                        .clipShape(RoundedRectangle(cornerRadius: 12))
                                        .onTapGesture { showMapPicker = true }
                                }
                            }
                        }

                        // ── Section 2: Quick Details ─────────────────────
                        ReportSectionCard(
                            number: "2",
                            title: "Who owns it?",
                            icon: "building.2.fill",
                            isComplete: false,
                            isOptional: true
                        ) {
                            OwnerTypeGrid(selected: $selectedOwner)
                        }

                        // ── Section 3: Photo (REQUIRED) ──────────────────
                        ReportSectionCard(
                            number: "3",
                            title: "Photo proof",
                            icon: "camera.fill",
                            isComplete: !photoImages.isEmpty
                        ) {
                            VStack(spacing: 10) {
                                // Primary: take a photo on the spot
                                Button {
                                    HapticManager.impact(.light)
                                    showCamera = true
                                } label: {
                                    HStack(spacing: 10) {
                                        Image(systemName: "camera.fill")
                                            .font(.system(size: 20))
                                        Text(photoImages.isEmpty ? "Take Photo" : "Take Another")
                                            .font(.system(size: 15, weight: .semibold))
                                        Spacer()
                                        if !photoImages.isEmpty {
                                            Image(systemName: "checkmark.circle.fill")
                                                .foregroundStyle(Color.flockSafe)
                                        }
                                    }
                                    .foregroundStyle(photoImages.isEmpty ? Color.flockPrimary : Color.flockSafe)
                                    .padding(14)
                                    .background(
                                        photoImages.isEmpty
                                            ? Color.flockPrimary.opacity(0.10)
                                            : Color.flockSafe.opacity(0.10)
                                    )
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                }

                                // Secondary: choose from library
                                PhotosPicker(
                                    selection: $selectedPhotos,
                                    maxSelectionCount: 3,
                                    matching: .images
                                ) {
                                    HStack(spacing: 8) {
                                        Image(systemName: "photo.on.rectangle")
                                            .font(.system(size: 14))
                                        Text("Choose from Library")
                                            .font(.system(size: 13, weight: .medium))
                                        Spacer()
                                    }
                                    .foregroundStyle(Color.flockTextSub)
                                    .padding(.horizontal, 4)
                                }
                                .onChange(of: selectedPhotos) { _, items in loadPhotos(items) }

                                if !photoImages.isEmpty {
                                    ScrollView(.horizontal, showsIndicators: false) {
                                        HStack(spacing: 8) {
                                            ForEach(photoImages.indices, id: \.self) { i in
                                                ZStack(alignment: .topTrailing) {
                                                    Image(uiImage: photoImages[i])
                                                        .resizable()
                                                        .scaledToFill()
                                                        .frame(width: 90, height: 90)
                                                        .clipShape(RoundedRectangle(cornerRadius: 10))
                                                    Button {
                                                        photoImages.remove(at: i)
                                                        selectedPhotos.remove(at: i)
                                                    } label: {
                                                        Image(systemName: "xmark.circle.fill")
                                                            .foregroundStyle(.white)
                                                            .background(Circle().fill(Color.black.opacity(0.5)))
                                                    }
                                                    .padding(4)
                                                }
                                            }
                                        }
                                    }
                                }

                                Text("Required, the photo is how we confirm the camera is real before it goes live for everyone.")
                                    .font(.system(size: 11))
                                    .foregroundStyle(Color.flockTextSub)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }

                        // ── Notes (optional, inline) ─────────────────────
                        GlassCard {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack(spacing: 6) {
                                    Image(systemName: "text.bubble")
                                        .font(.system(size: 13))
                                        .foregroundStyle(Color.flockTextSub)
                                    Text("NOTES (OPTIONAL)")
                                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                                        .foregroundStyle(Color.flockTextSub)
                                        .tracking(1.5)
                                }
                                TextField("Anything else to add? e.g. \"faces traffic, active at night\"", text: $notes, axis: .vertical)
                                    .lineLimit(3...5)
                                    .font(.system(size: 14))
                                    .foregroundStyle(Color.flockText)
                            }
                            .padding(14)
                        }

                        // ── Submit ──────────────────────────────────────
                        Button(action: submit) {
                            HStack(spacing: 10) {
                                if isSubmitting {
                                    ProgressView().progressViewStyle(.circular).tint(.white)
                                } else {
                                    Image(systemName: "arrow.up.circle.fill")
                                        .font(.system(size: 20))
                                }
                                Text(isSubmitting ? "Submitting..." : "Submit Report")
                                    .font(.system(size: 16, weight: .bold))
                            }
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(16)
                            .background(
                                canSubmit
                                    ? Color.flockPrimary
                                    : Color.flockSurface2
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                        .disabled(!canSubmit || isSubmitting)
                        .animation(.spring(duration: 0.3), value: canSubmit)

                        if !canSubmit {
                            Text(pinnedCoord == nil
                                 ? "Add a location to submit"
                                 : "Take a photo of the camera to submit")
                                .font(.system(size: 12))
                                .foregroundStyle(Color.flockTextSub)
                        }

                        Spacer(minLength: 100)
                    }
                    .padding(16)
                }
            }
            .navigationTitle("Report Camera")
            .navigationBarTitleDisplayMode(.large)
            .sheet(isPresented: $showMapPicker) {
                MapPinPickerView(coordinate: $pinnedCoord, initialRegion: mapRegion)
                    .onDisappear {
                        if pinnedCoord != nil { locationSnapped = false }
                    }
            }
            .fullScreenCover(isPresented: $showCamera) {
                CameraCapture { image in
                    if let image { photoImages.append(image) }
                }
                .ignoresSafeArea()
            }
        }
        .preferredColorScheme(.dark)
        .overlay {
            if showSuccess {
                ReportSuccessOverlay(
                    totalReports: reportsSubmitted,
                    onReportAnother: { resetForm(); showSuccess = false; autoSnapLocation() },
                    onDone: { resetForm(); showSuccess = false }
                )
                .transition(.opacity)
                .zIndex(50)
            }
        }
        .animation(.spring(response: 0.35), value: showSuccess)
        .onAppear {
            // Pre-warm the map to user's location
            if let loc = appState.userLocation {
                mapRegion.center = loc.coordinate
            }
            // Ensure location is actively updating
            appState.locationManager.startUpdating()
            // Pre-fill the location so reporting is genuinely one tap.
            autoSnapLocation()
        }
    }

    /// Silently snaps the pin to the user's current location on open (no error UI) so
    /// both the one-tap and full report are ready to send immediately.
    private func autoSnapLocation() {
        guard pinnedCoord == nil, let loc = appState.userLocation else { return }
        pinnedCoord = loc.coordinate
        locationSnapped = true
        mapRegion.center = loc.coordinate
    }

    // MARK: - Actions

    private func snapToCurrentLocation() {
        locationError = nil

        // If we already have a fresh location, use it immediately
        if let loc = appState.userLocation, loc.timestamp.timeIntervalSinceNow > -30 {
            pinnedCoord = loc.coordinate
            locationSnapped = true
            mapRegion.center = loc.coordinate
            HapticManager.impact(.medium)
            return
        }

        // Check authorization first
        let status = appState.locationManager.authorizationStatus
        if status == .denied || status == .restricted {
            locationError = "Location access is blocked. Enable it in Settings to use this feature."
            return
        }
        if status == .notDetermined {
            appState.locationManager.requestAlwaysAuthorization()
            locationError = "Please allow location access when prompted, then try again."
            return
        }

        // Location authorized but not yet received, wait up to 5s
        isGettingLocation = true
        appState.locationManager.startUpdating()

        Task {
            for _ in 0..<25 {  // poll up to 5 seconds
                try? await Task.sleep(nanoseconds: 200_000_000)  // 0.2s
                if let loc = appState.userLocation {
                    await MainActor.run {
                        pinnedCoord = loc.coordinate
                        locationSnapped = true
                        mapRegion.center = loc.coordinate
                        isGettingLocation = false
                        HapticManager.impact(.medium)
                    }
                    return
                }
            }
            await MainActor.run {
                isGettingLocation = false
                locationError = "Couldn't get your location. Try \"Drop a Pin\" instead."
            }
        }
    }

    /// Photo is required, it's the proof that makes reports trustworthy enough to
    /// approve into a future update.
    private var canSubmit: Bool { pinnedCoord != nil && !photoImages.isEmpty }

    private func submit() {
        guard let coord = pinnedCoord, !photoImages.isEmpty else { return }
        isSubmitting = true
        HapticManager.impact(.medium)

        let photos = photoImages
        let photoData = photos.compactMap { $0.jpegData(compressionQuality: 0.8) }
        persistReport(coord: coord, ownerType: selectedOwner,
                      notes: notes.isEmpty ? nil : notes,
                      photoData: photoData, photos: photos)
        reportsSubmitted += 1

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            isSubmitting = false
            HapticManager.notification(.success)
            showSuccess = true
        }
    }

    /// Saves the report locally (so it appears on the reporter's OWN map right away),
    /// uploads the proof photo for the reviewer, pings the review feed, and contributes
    /// an OSM Note so OpenStreetMap mappers can verify and add the camera upstream.
    private func persistReport(coord: CLLocationCoordinate2D, ownerType: OwnerType,
                               notes: String?, photoData: [Data], photos: [UIImage]) {
        let report = CameraReport(
            latitude: coord.latitude,
            longitude: coord.longitude,
            reportType: .newCamera,
            ownerType: ownerType,
            mountType: .unknown,
            notes: notes,
            photoData: photoData
        )
        modelContext.insert(report)
        try? modelContext.save()

        // Upload the proof photo for a durable review link, THEN ping the review
        // feed with it. Runs off the main path so the UI stays instant.
        Task {
            var photoURL: String? = nil
            if let first = photos.first {
                photoURL = await ImageUploadService.shared.upload(first)
            }
            ReportNotificationService.shared.notifyCameraReport(
                latitude: coord.latitude,
                longitude: coord.longitude,
                ownerType: ownerType.rawValue,
                notes: notes,
                photoCount: photoData.count,
                photoURL: photoURL
            )
        }

        // Contribute back to OpenStreetMap as a Note (best-effort, non-blocking).
        Task {
            await OSMNotesService.shared.submitCameraNote(
                latitude: coord.latitude,
                longitude: coord.longitude,
                ownerType: ownerType == .unknown ? nil : ownerType.rawValue,
                notes: notes
            )
        }
    }

    private func resetForm() {
        pinnedCoord = nil
        locationSnapped = false
        selectedOwner = .unknown
        notes = ""
        selectedPhotos = []
        photoImages = []
    }

    private func loadPhotos(_ items: [PhotosPickerItem]) {
        // Append (don't clear) so photos taken with the camera aren't wiped when the
        // user also grabs one from their library.
        for item in items {
            item.loadTransferable(type: Data.self) { result in
                if case .success(let data) = result, let d = data,
                   let img = UIImage(data: d) {
                    DispatchQueue.main.async { self.photoImages.append(img) }
                }
            }
        }
        selectedPhotos = []
    }
}

// MARK: - Camera Capture (UIImagePickerController)

/// A thin wrapper over the system camera so reporters can photograph a camera on
/// the spot. Returns the captured image (or nil if they cancel).
struct CameraCapture: UIViewControllerRepresentable {
    let onCapture: (UIImage?) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = UIImagePickerController.isSourceTypeAvailable(.camera) ? .camera : .photoLibrary
        picker.cameraCaptureMode = .photo
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraCapture
        init(_ parent: CameraCapture) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            let image = info[.originalImage] as? UIImage
            parent.onCapture(image)
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.onCapture(nil)
            parent.dismiss()
        }
    }
}

// MARK: - Section Card

struct ReportSectionCard<Content: View>: View {
    let number: String
    let title: String
    let icon: String
    let isComplete: Bool
    var isOptional: Bool = false
    @ViewBuilder let content: Content

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    ZStack {
                        Circle()
                            .fill(isComplete ? Color.flockSafe : Color.flockPrimary)
                            .frame(width: 28, height: 28)
                        if isComplete {
                            Image(systemName: "checkmark")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(.white)
                        } else {
                            Text(number)
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(.white)
                        }
                    }
                    .animation(.spring(duration: 0.3), value: isComplete)

                    Text(title)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Color.flockText)

                    Spacer()

                    if isOptional {
                        Text("optional")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(Color.flockTextSub)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(Color.flockSurface2)
                            .clipShape(Capsule())
                    }
                }

                content
            }
            .padding(16)
        }
    }
}

// MARK: - Owner Type Grid

struct OwnerTypeGrid: View {
    @Binding var selected: OwnerType

    private let options: [(OwnerType, String, String)] = [
        (.municipalPolice,  "🚔", "Police"),
        (.federalAgency,    "🏛️", "Federal"),
        (.privateBusiness,  "🏪", "Business"),
        (.school,           "🎓", "School"),
        (.hoa,              "🏘️", "HOA"),
        (.unknown,          "❓", "Unknown"),
    ]

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
            ForEach(options, id: \.0) { option in
                Button {
                    selected = option.0
                    HapticManager.impact(.light)
                } label: {
                    VStack(spacing: 6) {
                        Text(option.1)
                            .font(.system(size: 26))
                        Text(option.2)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(selected == option.0 ? Color.flockPrimary : Color.flockTextSub)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(
                        selected == option.0
                            ? Color.flockPrimary.opacity(0.18)
                            : Color.flockSurface2
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(selected == option.0 ? Color.flockPrimary : Color.clear, lineWidth: 1.5)
                    )
                }
                .animation(.spring(duration: 0.2), value: selected)
            }
        }
    }
}

// MARK: - Mini Map Preview

struct MiniMapPreview: View {
    let coordinate: CLLocationCoordinate2D

    var body: some View {
        Map(initialPosition: .region(MKCoordinateRegion(
            center: coordinate,
            span: MKCoordinateSpan(latitudeDelta: 0.003, longitudeDelta: 0.003)
        ))) {
            Annotation("Camera", coordinate: coordinate) {
                ZStack {
                    Circle().fill(Color.flockPrimary).frame(width: 24, height: 24)
                    Image(systemName: "camera.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(.white)
                }
            }
        }
        .disabled(true)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.flockPrimary.opacity(0.3), lineWidth: 1)
        )
    }
}

// MARK: - Map Pin Picker

struct MapPinPickerView: View {
    @Binding var coordinate: CLLocationCoordinate2D?
    let initialRegion: MKCoordinateRegion
    @Environment(\.dismiss) private var dismiss

    @State private var position: MapCameraPosition
    @State private var pinCoord: CLLocationCoordinate2D

    init(coordinate: Binding<CLLocationCoordinate2D?>, initialRegion: MKCoordinateRegion) {
        self._coordinate = coordinate
        self.initialRegion = initialRegion
        let center = coordinate.wrappedValue ?? initialRegion.center
        self._pinCoord = State(initialValue: center)
        self._position = State(initialValue: .region(MKCoordinateRegion(
            center: center,
            span: MKCoordinateSpan(latitudeDelta: 0.005, longitudeDelta: 0.005)
        )))
    }

    var body: some View {
        NavigationStack {
            ZStack {
                // Map fills screen
                MapReader { proxy in
                    Map(position: $position) {
                        Annotation("", coordinate: pinCoord) {
                            VStack(spacing: 0) {
                                ZStack {
                                    Circle()
                                        .fill(Color.flockPrimary)
                                        .frame(width: 36, height: 36)
                                        .shadow(color: Color.flockPrimary.opacity(0.5), radius: 8)
                                    Image(systemName: "camera.fill")
                                        .font(.system(size: 16))
                                        .foregroundStyle(.white)
                                }
                                // Pin tail
                                Triangle()
                                    .fill(Color.flockPrimary)
                                    .frame(width: 14, height: 8)
                            }
                        }
                    }
                    .onTapGesture { point in
                        if let coord = proxy.convert(point, from: .local) {
                            pinCoord = coord
                            HapticManager.impact(.light)
                        }
                    }
                }

                // Instruction pill
                VStack {
                    HStack(spacing: 8) {
                        Image(systemName: "hand.tap.fill")
                            .foregroundStyle(Color.flockPrimary)
                        Text("Tap the map to place the camera pin")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(Color.flockText)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(.ultraThinMaterial)
                    .clipShape(Capsule())
                    .padding(.top, 12)

                    Spacer()

                    // Confirm button
                    Button {
                        coordinate = pinCoord
                        HapticManager.impact(.medium)
                        dismiss()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.circle.fill")
                            Text("Confirm Location")
                                .font(.system(size: 16, weight: .bold))
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(16)
                        .background(Color.flockPrimary)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .padding(.horizontal, 20)
                        .padding(.bottom, 30)
                    }
                }
            }
            .ignoresSafeArea(edges: .bottom)
            .navigationTitle("Pin Camera Location")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Color.flockPrimary)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

// MARK: - Report Success Overlay

/// The reward moment after a report lands. Honest about impact (the report is
/// flagged for OpenStreetMap mappers; it warns drivers who pass) and celebrates
/// the user's real running contribution total to pull them back for the next one.
struct ReportSuccessOverlay: View {
    let totalReports: Int
    let onReportAnother: () -> Void
    let onDone: () -> Void

    @State private var pop = false

    private var contributionLine: String {
        switch totalReports {
        case 0, 1: return "That's your first camera on the map. 🎉"
        case 2...4: return "That's \(totalReports) cameras you've put on the map."
        case 5...9: return "\(totalReports) reported. You're becoming a regular. 🙌"
        default:    return "\(totalReports) reported. You're a top contributor. 🏆"
        }
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.72).ignoresSafeArea()

            VStack(spacing: 18) {
                ZStack {
                    Circle()
                        .fill(Color.flockSafe.opacity(0.15))
                        .frame(width: 96, height: 96)
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 62, weight: .bold))
                        .foregroundStyle(Color.flockSafe)
                        .scaleEffect(pop ? 1 : 0.5)
                        .opacity(pop ? 1 : 0)
                }

                VStack(spacing: 8) {
                    Text("On your map, pending review")
                        .font(.system(size: 22, weight: .black, design: .rounded))
                        .foregroundStyle(Color.flockText)
                        .multilineTextAlignment(.center)

                    Text("It's pinned on your map right now. We review the photo, and once it checks out it goes live for everyone in the next update.")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.flockTextSub)
                        .multilineTextAlignment(.center)
                        .lineSpacing(2)
                        .padding(.horizontal, 8)
                }

                Text(contributionLine)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.flockPrimary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.flockPrimary.opacity(0.12))
                    .clipShape(Capsule())

                VStack(spacing: 10) {
                    Button(action: onReportAnother) {
                        HStack(spacing: 8) {
                            Image(systemName: "plus.circle.fill")
                            Text("Report another")
                        }
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.flockBG)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.flockPrimary)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }

                    Button(action: onDone) {
                        Text("Done")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Color.flockTextSub)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                    }
                }
                .padding(.top, 4)
            }
            .padding(28)
            .background(Color.flockSurface)
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .overlay(
                RoundedRectangle(cornerRadius: 24)
                    .strokeBorder(Color.flockPrimary.opacity(0.25), lineWidth: 1)
            )
            .padding(.horizontal, 32)
            .shadow(color: .black.opacity(0.4), radius: 20, y: 8)
        }
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.55).delay(0.05)) { pop = true }
        }
    }
}

// MARK: - Triangle Shape

struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: rect.midX, y: rect.maxY))
            p.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            p.closeSubpath()
        }
    }
}

// MARK: - FormSection (kept for other uses)

struct FormSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(Color.flockTextSub)
                .tracking(1.5)
            content
        }
    }
}
