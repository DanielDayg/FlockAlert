import SwiftUI
import SwiftData
import CoreLocation

/// "Have I Been Flocked?", an honest exposure estimator.
///
/// Flock's actual plate-scan records are private (there is no public dataset to
/// query), so we do NOT fabricate a scan history and we do NOT claim a specific
/// plate "has been flocked." Instead we compute a genuine, clearly-labeled
/// EXPOSURE SCORE for the area you're standing in, using the REAL documented
/// ALPR cameras around you (see `AreaExposure`).
///
/// The plate a user enters is purely a personal identifier for their result /
/// share card, a plate number cannot change how exposed you are, and it is
/// stored on-device only (@AppStorage) and never sent anywhere.
struct HaveIBeenFlockedView: View {
    @EnvironmentObject var appState: AppState
    @Query private var cameras: [Camera]

    @AppStorage("hibf_plate") private var plate: String = ""
    @State private var checked = false
    @State private var shareImage: UIImage?
    @State private var showShare = false
    @FocusState private var plateFocused: Bool

    private var activeCameras: [Camera] { cameras.filter { $0.isActive } }

    /// Real exposure for the user's current location, nil when we have no fix.
    private var exposure: AreaExposure? {
        guard let loc = appState.userLocation else { return nil }
        return AreaExposure(center: loc.coordinate, activeCameras: activeCameras)
    }

    private var canCheck: Bool { plate.trimmingCharacters(in: .whitespaces).count >= 2 }

    var body: some View {
        ZStack {
            Color.flockBG.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 20) {
                    header
                    plateField
                    checkButton

                    if checked {
                        if appState.userLocation == nil {
                            noLocationCard
                        } else if let exposure {
                            resultSection(exposure)
                        }
                    }

                    disclaimer
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 60)
            }
        }
        .navigationTitle("Have I Been Flocked?")
        .navigationBarTitleDisplayMode(.inline)
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showShare) {
            if let img = shareImage {
                ShareSheet(items: [img, shareCaption])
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
                Image(systemName: "eye.trianglebadge.exclamationmark.fill")
                    .font(.system(size: 34, weight: .semibold))
                    .foregroundStyle(Color.flockPrimary)
            }
            .padding(.top, 8)

            Text("Have I Been Flocked?")
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundStyle(Color.flockText)

            Text("Enter your plate and we'll score how exposed your area is to the ALPR camera network around you, using real, documented camera locations.")
                .font(.system(size: 14))
                .foregroundStyle(Color.flockTextSub)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
                .padding(.horizontal, 10)
        }
    }

    private var plateField: some View {
        VStack(spacing: 8) {
            TextField("", text: $plate, prompt:
                Text("YOUR PLATE")
                    .foregroundColor(.black.opacity(0.35))
            )
            .font(.system(size: 30, weight: .heavy, design: .monospaced))
            .foregroundStyle(.black)
            .multilineTextAlignment(.center)
            .tracking(4)
            .textInputAutocapitalization(.characters)
            .autocorrectionDisabled()
            .focused($plateFocused)
            .onChange(of: plate) { _, new in
                plate = String(new.uppercased().prefix(8))
                checked = false
            }
            .padding(.vertical, 18)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color(white: 0.96))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(Color.flockPrimary.opacity(0.6), lineWidth: 3)
            )

            HStack(spacing: 5) {
                Image(systemName: "lock.fill").font(.system(size: 10))
                Text("Stored only on your device. Never uploaded, never shared.")
            }
            .font(.system(size: 11))
            .foregroundStyle(Color.flockTextSub.opacity(0.8))
        }
    }

    private var checkButton: some View {
        Button {
            plateFocused = false
            withAnimation(.spring(response: 0.4)) { checked = true }
            HapticManager.notification(.warning)
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                Text("Check my exposure")
            }
            .font(.system(size: 16, weight: .semibold, design: .rounded))
            .foregroundStyle(Color.flockBG)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(canCheck ? Color.flockPrimary : Color.flockTextSub.opacity(0.3))
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .disabled(!canCheck)
    }

    @ViewBuilder
    private func resultSection(_ exposure: AreaExposure) -> some View {
        let level = exposure.level

        // ── Exposure score ─────────────────────────────────────────
        GlassCard(cornerRadius: 18) {
            VStack(spacing: 12) {
                Text(level.headline)
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .foregroundStyle(level.color)
                    .multilineTextAlignment(.center)

                // Big score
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

                Text(verdictSubtitle(exposure))
                    .font(.system(size: 14))
                    .foregroundStyle(Color.flockTextSub)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)

                // Exposure meter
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

        // ── Real stats ─────────────────────────────────────────────
        HStack(spacing: 10) {
            statPill("\(exposure.areaCount)", "within 5 miles", "dot.radiowaves.left.and.right", .flockPrimary)
            statPill("\(exposure.commuteCount)", "within 1 mile", "location.fill", .flockCaution)
            statPill(exposure.nearestLabel, "nearest camera", "camera.fill", .flockAlert)
        }

        Text("~\(exposure.weeklyEstimate) reads/week is a rough model, it assumes you pass about half the cameras within a mile of you on a typical weekday round-trip. Your real number depends on your routes.")
            .font(.system(size: 11))
            .foregroundStyle(Color.flockTextSub.opacity(0.7))
            .multilineTextAlignment(.center)
            .padding(.horizontal, 4)

        // ── Share ──────────────────────────────────────────────────
        Button {
            share(exposure)
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "square.and.arrow.up")
                Text("Share my result")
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

    private var noLocationCard: some View {
        GlassCard(cornerRadius: 16) {
            VStack(spacing: 10) {
                Image(systemName: "location.slash.fill")
                    .font(.system(size: 26))
                    .foregroundStyle(Color.flockCaution)
                Text("Turn on location to calculate your exposure")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.flockText)
                    .multilineTextAlignment(.center)
                Text("We use the documented cameras near you to score your exposure. Your location stays on your device.")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.flockTextSub)
                    .multilineTextAlignment(.center)
            }
            .padding(20)
        }
    }

    private var disclaimer: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "info.circle.fill")
                .font(.system(size: 12))
                .foregroundStyle(Color.flockTextSub)
            Text("Flock's real scan records are private, so no app can look up a specific plate. This is an honest exposure score for your area, built from documented ALPR camera locations, not a record of your actual scans.")
                .font(.system(size: 11))
                .foregroundStyle(Color.flockTextSub.opacity(0.8))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .background(Color.flockSurface.opacity(0.5))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Helpers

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

    private func verdictSubtitle(_ exposure: AreaExposure) -> String {
        let n = exposure.areaCount
        if n == 0 {
            return "No documented ALPR cameras within 5 miles of you yet. That can change fast, new cameras go up constantly."
        }
        let nearestBit = (exposure.nearestMiles ?? 1) < 0.5 ? " The closest is basically on top of you." : ""
        return "\(n) documented ALPR camera\(n == 1 ? "" : "s") within 5 miles of you.\(nearestBit) If you drive here, your plate is almost certainly being logged."
    }

    private var shareCaption: String {
        let n = exposure?.areaCount ?? 0
        let s = exposure?.score ?? 0
        return "My area scored \(s)/100 on the surveillance meter. 👁️ \(n) ALPR cameras within 5 miles of me. Check your own exposure → Flock Alert (free on the App Store)."
    }

    private func share(_ exposure: AreaExposure) {
        shareImage = renderSurveillanceCard(count: exposure.areaCount, radiusMiles: Int(AreaExposure.areaRadiusMiles))
        showShare = true
    }
}
