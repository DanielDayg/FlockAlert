import SwiftUI

/// The sign-in / launch celebration: a big, positive reveal of how many
/// communities have pushed Flock out. Shown once per app version.
struct MovementCelebrationView: View {
    var onSeeList: () -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var displayCount: Int = 0
    @State private var showContent = false
    @State private var burst = false
    @State private var showShare = false

    private let target = MovementData.communitiesCount

    var body: some View {
        ZStack {
            Color.flockBG.ignoresSafeArea()

            // Celebratory glow
            RadialGradient(
                colors: [Color.flockSafe.opacity(0.22), Color.clear],
                center: .center, startRadius: 10, endRadius: 320
            )
            .ignoresSafeArea()

            // Light confetti burst behind the number
            ConfettiBurst(active: burst)
                .allowsHitTesting(false)

            VStack(spacing: 0) {
                Spacer(minLength: 24)

                Text("THE TIDE IS TURNING")
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundStyle(Color.flockSafe)
                    .tracking(2.5)
                    .opacity(showContent ? 1 : 0)

                // Hero number
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text("\(displayCount)")
                        .font(.system(size: 92, weight: .black, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [Color.flockSafe, Color(hex: "22D3EE")],
                                startPoint: .topLeading, endPoint: .bottomTrailing
                            )
                        )
                        .contentTransition(.numericText())
                    Text("+")
                        .font(.system(size: 60, weight: .black, design: .rounded))
                        .foregroundStyle(Color.flockSafe)
                        .opacity(displayCount >= target ? 1 : 0)
                }
                .padding(.top, 8)
                .shadow(color: Color.flockSafe.opacity(0.35), radius: 24)

                Text("communities have kicked Flock out")
                    .font(.system(size: 21, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.flockText)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                    .opacity(showContent ? 1 : 0)

                Text("Cities and counties across the country have voted to end, shut off, or reject Flock surveillance cameras. And the list keeps growing.")
                    .font(.system(size: 14))
                    .foregroundStyle(Color.flockTextSub)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
                    .padding(.horizontal, 36)
                    .padding(.top, 10)
                    .opacity(showContent ? 1 : 0)

                // Mini status legend
                HStack(spacing: 10) {
                    legendChip(.terminated)
                    legendChip(.deactivated)
                    legendChip(.rejected)
                }
                .padding(.top, 20)
                .opacity(showContent ? 1 : 0)

                Spacer(minLength: 24)

                // Actions
                VStack(spacing: 10) {
                    Button {
                        HapticManager.impact(.medium)
                        dismiss()
                        onSeeList()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "list.bullet.rectangle.fill")
                            Text("See Who's Fighting Back")
                                .fontWeight(.semibold)
                        }
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Color.flockBG)
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                        .background(
                            LinearGradient(
                                colors: [Color.flockSafe, Color(hex: "22D3EE")],
                                startPoint: .leading, endPoint: .trailing
                            )
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    }

                    Button {
                        showShare = true
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "square.and.arrow.up")
                            Text("Share the Win")
                                .fontWeight(.semibold)
                        }
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Color.flockText)
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                        .background(Color.flockSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .strokeBorder(Color.white.opacity(0.1), lineWidth: 1)
                        )
                    }

                    Button {
                        dismiss()
                    } label: {
                        Text("Continue to the app")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(Color.flockTextSub)
                            .padding(.vertical, 8)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 20)
                .opacity(showContent ? 1 : 0)
            }
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showShare) {
            ShareSheet(items: [MovementData.shareText])
        }
        .onAppear { runReveal() }
    }

    private func legendChip(_ status: ResistanceStatus) -> some View {
        let count: String = {
            switch status {
            case .terminated:  return "Ended"
            case .deactivated: return "Shut off"
            case .rejected:    return "Rejected"
            }
        }()
        return HStack(spacing: 5) {
            Image(systemName: status.icon)
                .font(.system(size: 10, weight: .bold))
            Text(count)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
        }
        .foregroundStyle(status.color)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(status.color.opacity(0.12))
        .clipShape(Capsule())
    }

    private func runReveal() {
        withAnimation(.easeOut(duration: 0.5)) { showContent = true }

        // Count-up animation
        let steps = 28
        let stepDelay = 0.045
        for i in 1...steps {
            DispatchQueue.main.asyncAfter(deadline: .now() + stepDelay * Double(i)) {
                withAnimation(.easeOut(duration: 0.2)) {
                    displayCount = Int((Double(target) * Double(i) / Double(steps)).rounded())
                }
                if i == steps {
                    HapticManager.impact(.heavy)
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) { burst = true }
                } else if i % 7 == 0 {
                    HapticManager.impact(.light)
                }
            }
        }
    }
}

// MARK: - Confetti

private struct ConfettiBurst: View {
    let active: Bool
    private let pieces = 36
    private let colors: [Color] = [.flockSafe, Color(hex: "22D3EE"), Color(hex: "FFB800"), .flockPrimary]

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(0..<pieces, id: \.self) { i in
                    let angle = Double(i) / Double(pieces) * 2 * .pi
                    let radius: Double = active ? Double.random(in: 120...260) : 0
                    let dx = cos(angle) * radius
                    let dy = sin(angle) * radius
                    RoundedRectangle(cornerRadius: 2)
                        .fill(colors[i % colors.count])
                        .frame(width: 7, height: 11)
                        .rotationEffect(.degrees(active ? Double.random(in: 0...360) : 0))
                        .position(x: geo.size.width / 2 + dx,
                                  y: geo.size.height * 0.42 + dy)
                        .opacity(active ? 0 : 0.9)
                        .animation(.easeOut(duration: 1.1).delay(Double(i) * 0.004), value: active)
                }
            }
        }
    }
}
