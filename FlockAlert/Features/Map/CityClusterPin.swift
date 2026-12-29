import SwiftUI

/// Zoomed-out city bubble. Instead of a generic orange camera icon, it now shows
/// the actual NUMBER of documented cameras in that city, the number is the story.
struct CityClusterPin: View {
    let cluster: CityCluster
    @State private var pulse = false

    /// Full count with thousands separators (e.g. "3,843"), the shock is the size.
    private var countText: String { cluster.count.formatted() }

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 5) {
                Image(systemName: "camera.fill")
                    .font(.system(size: 11, weight: .black))
                Text(countText)
                    .font(.system(size: 15, weight: .black, design: .rounded))
                    .monospacedDigit()
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 11)
            .padding(.vertical, 6)
            .background(
                ZStack {
                    // ── Pulsing threat glow ───────────────────────────
                    Capsule()
                        .fill(Color(hex: "FF3B30").opacity(0.28))
                        .scaleEffect(pulse ? 1.6 : 1.0)
                        .opacity(pulse ? 0 : 1)
                        .animation(
                            .easeOut(duration: 1.8).repeatForever(autoreverses: false),
                            value: pulse
                        )
                    // ── Solid orange→red badge ────────────────────────
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: "FF9F0A"), Color(hex: "FF3B30")],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    // ── Border ────────────────────────────────────────
                    Capsule()
                        .strokeBorder(Color.white.opacity(0.35), lineWidth: 1.5)
                }
            )
            .shadow(color: Color(hex: "FF3B30").opacity(0.5), radius: 6, y: 2)
            .onAppear  { pulse = true  }
            .onDisappear { pulse = false }

            // ── City name (only when we actually know it) ─────────────
            if !cluster.city.isEmpty {
                Text(cluster.city.uppercased())
                    .font(.system(size: 9, weight: .heavy, design: .monospaced))
                    .foregroundStyle(.white)
                    .tracking(0.5)
                    .shadow(color: .black.opacity(0.9), radius: 3, y: 1)
                    .lineLimit(1)
            }
        }
    }
}
