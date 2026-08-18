import SwiftUI
import SwiftData
import CoreLocation
import RevenueCat

/// Voluntary "keep it free" support screen. Every feature in Flock Alert is free —
/// this lets people chip in a monthly amount via a Rocket-Money-style slider.
/// The slider snaps to the real donation tiers configured in RevenueCat.
struct DonationView: View {
    @EnvironmentObject var subscriptionManager: SubscriptionManager
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @Query private var cameras: [Camera]

    /// Cameras within this radius (miles) count as "around you" for the support pitch.
    private let nearbyRadiusMiles = 5.0

    /// Active cameras near the user — the concrete "value" behind the ask.
    /// Returns nil when we have no location fix (never fabricate a number).
    private var nearbyCount: Int? {
        guard let loc = appState.userLocation else { return nil }
        let radiusMetres = nearbyRadiusMiles * 1609.34
        return cameras.filter { $0.isActive && loc.distance(from: $0.clLocation) <= radiusMetres }.count
    }

    /// Index into the sorted donation packages (snaps to real tiers).
    @State private var selection: Double = 0
    @State private var isWorking = false
    @State private var showThanks = false
    @State private var errorText: String?

    /// Shown before real RevenueCat tiers load (or if they're not configured yet),
    /// so the slider is always visible instead of a blank loading state.
    private let fallbackAmounts = [1, 3, 5, 10, 15, 25]

    private var packages: [Package] { subscriptionManager.donationPackages }
    private var hasRealTiers: Bool { !packages.isEmpty }
    private var tierCount: Int { hasRealTiers ? packages.count : fallbackAmounts.count }

    private var selectedIndex: Int {
        min(max(Int(selection.rounded()), 0), tierCount - 1)
    }
    private var selectedPackage: Package? {
        hasRealTiers ? packages[selectedIndex] : nil
    }
    private var priceLabel: String {
        if hasRealTiers { return packages[selectedIndex].storeProduct.localizedPriceString }
        return "$\(fallbackAmounts[selectedIndex])"
    }
    private func label(at i: Int) -> String {
        if hasRealTiers { return packages[i].storeProduct.localizedPriceString }
        return "$\(fallbackAmounts[i])"
    }

    /// Which tier index counts as the "Most common" nudge. Anchored to the real
    /// $2.99 tier people actually choose — NOT the middle of the range, which was
    /// falsely flagging the ~$9.99 tier as "most common."
    private var recommendedIndex: Int {
        guard hasRealTiers else { return 1 }  // fallbackAmounts index 1 == $3
        let target = 2.99
        return packages.enumerated().min {
            abs(($0.element.storeProduct.price as NSDecimalNumber).doubleValue - target)
                < abs(($1.element.storeProduct.price as NSDecimalNumber).doubleValue - target)
        }?.offset ?? (packages.count / 2)
    }

    var body: some View {
        ZStack {
            Color.flockBG.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 0) {
                    header
                    founderCard
                    valueBanner
                    amountBlock
                    slider
                    impactBlock
                    ctaBlock
                    footer
                    legalFooter
                }
                .padding(.horizontal, 22)
                .padding(.top, 8)
                .padding(.bottom, 40)
            }
        }
        .preferredColorScheme(.dark)
        .overlay {
            if showThanks { thanksFromKyra }
        }
        .onAppear {
            selection = Double(recommendedIndex)
            Task { await subscriptionManager.fetchDonationOffering() }
        }
        .onChange(of: subscriptionManager.donationPackages.count) { _, _ in
            selection = Double(recommendedIndex)
        }
    }

    // MARK: - Sections

    private var header: some View {
        VStack(spacing: 14) {
            RadarBirdMark()
                .frame(width: 56, height: 56)
                .padding(.top, 20)

            Text("Keep Flock Alert free")
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(Color.flockText)

            Text("Every feature is free, forever.\nIf it's worth it to you, chip in what you want — cancel anytime.")
                .font(.system(size: 14))
                .foregroundStyle(Color.flockTextSub)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
                .padding(.horizontal, 8)
        }
        .padding(.bottom, 26)
    }

    /// Founder's note — a real face + honest story converts far better than button
    /// copy. Uses the "founderKyra" image asset once it's added to the asset catalog;
    /// shows a tasteful placeholder until then, so this ships now.
    private var founderCard: some View {
        VStack(spacing: 12) {
            Group {
                if let ui = UIImage(named: "founderKyra") {
                    Image(uiImage: ui).resizable().scaledToFill()
                } else {
                    ZStack {
                        Color.flockPrimary.opacity(0.15)
                        Image(systemName: "person.fill")
                            .font(.system(size: 32))
                            .foregroundStyle(Color.flockPrimary.opacity(0.55))
                    }
                }
            }
            .frame(width: 84, height: 84)
            .clipShape(Circle())
            .overlay(Circle().strokeBorder(Color.flockPrimary.opacity(0.35), lineWidth: 2))

            Text("KYRA · FOUNDER")
                .font(.system(size: 10, weight: .heavy, design: .monospaced))
                .tracking(1.2)
                .foregroundStyle(Color.flockPrimary)

            Text(founderNote)
                .font(.system(size: 13.5))
                .foregroundStyle(Color.flockTextSub)
                .multilineTextAlignment(.center)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .background(Color.flockPrimary.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(Color.flockPrimary.opacity(0.15), lineWidth: 1)
        )
        .padding(.bottom, 20)
    }

    private var founderNote: String {
        """
        Hi, I'm Kyra, and I own Flock Alert.

        I was born in the US but grew up in Australia, and spent some time studying in England. What shocked me over there wasn't the cameras themselves. It was that nobody seemed to notice them anymore. Everyone had just gotten used to being watched.

        Now I'm back in the US, and I don't want to watch the same thing happen here. These cameras log everywhere, without a warrant and without your consent. That's not just invasive; it's unconstitutional.

        So we built Flock Alert to make them impossible to ignore, and it's free for everyone. If it's earned a spot on your phone, a few dollars keeps it free for the next person. Thank you 💙
        """
    }

    /// The concrete "value" hook — how many cameras Flock Alert is showing the
    /// user near them right now. Only appears when we have a real location fix.
    @ViewBuilder
    private var valueBanner: some View {
        if let n = nearbyCount, n > 0 {
            HStack(spacing: 12) {
                Image(systemName: "eye.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(Color.flockPrimary)
                VStack(alignment: .leading, spacing: 3) {
                    Text("\(n) camera\(n == 1 ? "" : "s") watching your area")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.flockText)
                    Text("You can see them because Flock Alert is free.\nHelp keep it that way.")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.flockTextSub)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .padding(14)
            .background(Color.flockPrimary.opacity(0.10))
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(Color.flockPrimary.opacity(0.25), lineWidth: 1)
            )
            .padding(.bottom, 20)
        }
    }

    private var amountBlock: some View {
        VStack(spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(priceLabel)
                    .font(.system(size: 46, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.flockPrimary)
                Text("/mo")
                    .font(.system(size: 18))
                    .foregroundStyle(Color.flockTextSub)
            }
            .contentTransition(.numericText())
            .animation(.snappy, value: selectedIndex)

            if selectedIndex == recommendedIndex {
                Text("Most common")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.flockPrimary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 3)
                    .background(Color.flockPrimary.opacity(0.12))
                    .clipShape(Capsule())
            } else {
                Color.clear.frame(height: 22)
            }
        }
        .padding(.bottom, 16)
    }

    private var slider: some View {
        VStack(spacing: 6) {
            Slider(
                value: $selection,
                in: 0...Double(max(tierCount - 1, 1)),
                step: 1
            ) { editing in
                if !editing { HapticManager.selection() }
            }
            .tint(Color.flockPrimary)
            .onChange(of: selectedIndex) { _, _ in HapticManager.selection() }

            HStack {
                Text(label(at: 0))
                Spacer()
                Text(label(at: tierCount - 1))
            }
            .font(.system(size: 11))
            .foregroundStyle(Color.flockTextSub.opacity(0.7))
        }
        .padding(.bottom, 18)
    }

    private var impactBlock: some View {
        VStack(spacing: 8) {
            Text(hearts)
                .font(.system(size: 16))
            Text(impactText)
                .font(.system(size: 14))
                .foregroundStyle(Color.flockText)
                .multilineTextAlignment(.center)
                .frame(minHeight: 42)
                .padding(.horizontal, 6)
        }
        .padding(.bottom, 20)
    }

    private var ctaBlock: some View {
        VStack(spacing: 12) {
            Button {
                Task { await support() }
            } label: {
                HStack(spacing: 8) {
                    if isWorking {
                        ProgressView().tint(Color.flockBG)
                    } else {
                        Text("Support with \(priceLabel)/mo")
                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                    }
                }
                .foregroundStyle(Color.flockBG)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(Color.flockPrimary)
                .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .disabled(isWorking)

            if let errorText {
                Text(errorText)
                    .font(.system(size: 12))
                    .foregroundStyle(Color.flockAlert)
                    .multilineTextAlignment(.center)
            }

            // One-time option — no subscription, no commitment. Opens Buy Me a Coffee.
            if let webURL = URL(string: AppConfiguration.webDonationURL), !AppConfiguration.webDonationURL.isEmpty {
                VStack(spacing: 6) {
                    Button {
                        UIApplication.shared.open(webURL)
                    } label: {
                        HStack(spacing: 8) {
                            Text("☕️").font(.system(size: 17))
                            Text("Buy me a coffee — one time")
                                .font(.system(size: 15, weight: .semibold, design: .rounded))
                        }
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
                    Text("No subscription — just a one-time thank-you 💙")
                        .font(.system(size: 11))
                        .foregroundStyle(Color.flockTextSub.opacity(0.7))
                }
                .padding(.top, 2)
            }

            Button("Maybe later") { dismiss() }
                .font(.system(size: 13))
                .foregroundStyle(Color.flockTextSub.opacity(0.7))
        }
    }

    private var footer: some View {
        VStack(spacing: 8) {
            perkRow("checkmark.seal.fill", "A Supporter badge on your profile")
            perkRow("bubble.left.and.bubble.right.fill",
                    "A direct line to the team — ideas, questions, or partnerships")
            Text("The app stays 100% free either way.")
                .font(.system(size: 12))
                .foregroundStyle(Color.flockTextSub.opacity(0.7))
                .padding(.top, 2)
        }
        .padding(.top, 20)
    }

    /// Required subscription disclosure + functional legal links (App Store Guideline 3.1.2).
    /// Auto-renewable subscriptions must surface renewal terms and links to the
    /// Privacy Policy and Terms of Use (EULA) inside the purchase flow.
    private var legalFooter: some View {
        VStack(spacing: 10) {
            Text("Support is a monthly auto-renewing subscription at the price you select. Payment is charged to your Apple ID at confirmation. It renews automatically unless canceled at least 24 hours before the end of the current period. Manage or cancel anytime in your App Store account settings.")
                .font(.system(size: 10))
                .foregroundStyle(Color.flockTextSub.opacity(0.6))
                .multilineTextAlignment(.center)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 18) {
                if let terms = URL(string: AppConfiguration.termsOfUseURL) {
                    Link("Terms of Use", destination: terms)
                }
                if let privacy = URL(string: AppConfiguration.privacyPolicyURL) {
                    Link("Privacy Policy", destination: privacy)
                }
            }
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(Color.flockPrimary)
        }
        .padding(.top, 18)
        .padding(.horizontal, 6)
    }

    private func perkRow(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(Color.flockPrimary)
                .frame(width: 18)
            Text(text)
                .foregroundStyle(Color.flockTextSub)
                .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
        }
        .font(.system(size: 12))
        .padding(.horizontal, 20)
    }

    /// The reward for donating: a personal thank-you from Kyra, with her face,
    /// plus confirmation the Supporter badge is now theirs. Stays up until "Done".
    private var thanksFromKyra: some View {
        ZStack {
            Color.black.opacity(0.78).ignoresSafeArea()

            VStack(spacing: 16) {
                Group {
                    if let ui = UIImage(named: "founderKyra") {
                        Image(uiImage: ui).resizable().scaledToFill()
                    } else {
                        ZStack {
                            Color.flockPrimary.opacity(0.15)
                            Image(systemName: "person.fill")
                                .font(.system(size: 28))
                                .foregroundStyle(Color.flockPrimary.opacity(0.55))
                        }
                    }
                }
                .frame(width: 78, height: 78)
                .clipShape(Circle())
                .overlay(Circle().strokeBorder(Color.flockPrimary.opacity(0.5), lineWidth: 2))

                HStack(spacing: 6) {
                    Image(systemName: "checkmark.seal.fill")
                    Text("You're a Supporter now")
                }
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(Color.flockPrimary)
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .background(Color.flockPrimary.opacity(0.12))
                .clipShape(Capsule())

                Text("Thank you, truly.")
                    .font(.system(size: 21, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.flockText)

                Text("You just kept Flock Alert free for the next person who needs it, and that's the whole reason we built it. It genuinely means the world to us.\n\n— Kyra 💙")
                    .font(.system(size: 14))
                    .foregroundStyle(Color.flockTextSub)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)

                Button {
                    withAnimation { showThanks = false }
                    dismiss()
                } label: {
                    Text("Done")
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.flockBG)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(Color.flockPrimary)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .padding(.top, 4)
            }
            .padding(24)
            .background(Color.flockSurface)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .strokeBorder(Color.flockPrimary.opacity(0.25), lineWidth: 1)
            )
            .padding(.horizontal, 32)
        }
        .transition(.opacity)
    }

    // MARK: - Copy

    private var tierFraction: Double {
        guard tierCount > 1 else { return 0.4 }
        return Double(selectedIndex) / Double(tierCount - 1)
    }

    private var hearts: String {
        let filled = max(1, Int((tierFraction * 5).rounded(.up)))
        return String(repeating: "💙", count: min(filled, 5))
            + String(repeating: "🤍", count: max(0, 5 - filled))
    }

    private var impactText: String {
        switch tierFraction {
        case ..<0.2:  return "Every bit keeps the servers running 🙏"
        case ..<0.45: return "That covers a real chunk of our monthly hosting."
        case ..<0.7:  return "You're funding a whole new city's camera map 🗺️"
        case ..<0.95: return "You're a Guardian of the flock 🛡️ Thank you."
        default:      return "Legend. You're keeping this free for thousands 💙"
        }
    }

    // MARK: - Actions

    private func support() async {
        guard let pkg = selectedPackage else {
            // Real tiers aren't configured in RevenueCat yet — be honest, don't fake a charge.
            errorText = "Supporter tiers go live with the next update. Thanks for the love 💙"
            return
        }
        errorText = nil
        isWorking = true
        defer { isWorking = false }
        do {
            try await subscriptionManager.donate(package: pkg)
            HapticManager.notification(.success)
            withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) { showThanks = true }
            // The personal thank-you from Kyra stays up until the supporter taps
            // "Done" — this moment is the reward, so we don't rush it away.
        } catch let e as PurchaseError {
            if case .purchaseCancelled = e { return }
            errorText = e.errorDescription
        } catch {
            errorText = error.localizedDescription
        }
    }
}

/// The radar-ring bird mark, reused from the app icon, as an inline vector.
struct RadarBirdMark: View {
    var body: some View {
        GeometryReader { geo in
            let s = min(geo.size.width, geo.size.height)
            ZStack {
                Circle().stroke(Color.flockPrimary.opacity(0.30), lineWidth: s * 0.024)
                    .frame(width: s * 0.68, height: s * 0.68)
                Circle().stroke(Color.flockPrimary.opacity(0.55), lineWidth: s * 0.028)
                    .frame(width: s * 0.42, height: s * 0.42)
                BirdShape()
                    .fill(Color.flockText)
                    .frame(width: s * 0.52, height: s * 0.24)
            }
            .frame(width: s, height: s)
        }
    }
}

/// The two-wing flyer silhouette used in the app icon.
struct BirdShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x * w, y: rect.minY + y * h)
        }
        var path = Path()
        path.move(to: p(0.50, 1.0))
        path.addCurve(to: p(0.0, 0.0),  control1: p(0.40, 0.56), control2: p(0.19, 0.19))
        path.addCurve(to: p(0.50, 0.63), control1: p(0.36, 0.13), control2: p(0.43, 0.31))
        path.addCurve(to: p(1.0, 0.0),  control1: p(0.57, 0.31), control2: p(0.64, 0.13))
        path.addCurve(to: p(0.50, 1.0), control1: p(0.81, 0.19), control2: p(0.60, 0.56))
        path.closeSubpath()
        return path
    }
}
