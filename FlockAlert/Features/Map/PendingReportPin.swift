import SwiftUI

/// A pin for a camera the user reported themselves. It lives only on THEIR map
/// (from their local reports) until a reviewer approves it into the shared dataset
/// in a later update, so a report visibly "does something" the moment it's sent,
/// instead of vanishing. Styled distinctly (dashed ring + "pending" clock) so it
/// reads as "yours, awaiting review," not a confirmed camera.
struct PendingReportPin: View {
    var body: some View {
        ZStack {
            Circle()
                .fill(Color.flockCaution.opacity(0.18))
                .frame(width: 34, height: 34)
            Circle()
                .strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [3, 3]))
                .foregroundStyle(Color.flockCaution)
                .frame(width: 34, height: 34)
            Image(systemName: "camera.fill")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Color.flockCaution)

            // Small "pending" clock badge
            Image(systemName: "clock.fill")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(Color.flockBG)
                .padding(2)
                .background(Circle().fill(Color.flockCaution))
                .offset(x: 13, y: -13)
        }
    }
}
