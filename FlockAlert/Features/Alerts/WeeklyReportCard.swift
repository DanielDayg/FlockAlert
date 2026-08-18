import SwiftUI

/// A branded, shareable "your week in surveillance" card. The weekly notification
/// pulls people back in; this turns that moment into a share — "63 cameras logged
/// me this week" is exactly what people screenshot and post. Rendered to an image.
struct WeeklyReportCardView: View {
    let count: Int
    let cities: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                Image(systemName: "dot.radiowaves.left.and.right")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(Color.flockPrimary)
                Text("FLOCK ALERT")
                    .font(.system(size: 16, weight: .black, design: .rounded))
                    .tracking(3)
                    .foregroundStyle(Color.flockText)
                Spacer()
                Text("THIS WEEK")
                    .font(.system(size: 12, weight: .black, design: .monospaced))
                    .tracking(2)
                    .foregroundStyle(Color.flockTextSub)
            }

            Spacer()

            Text("\(count)")
                .font(.system(size: 118, weight: .black, design: .rounded))
                .foregroundStyle(Color.flockPrimary)
            Text(count == 1 ? "Flock camera logged my plate" : "Flock cameras logged my plate")
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(Color.flockText)
            Text(cities <= 1 ? "in the last 7 days" : "across \(cities) cities in the last 7 days")
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(Color.flockTextSub)

            Spacer()

            Text("See who's tracking you.")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.flockText)
            Text("Download Flock Alert — free on the App Store")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color.flockPrimary)
        }
        .padding(36)
        .frame(width: 440, height: 440, alignment: .leading)
        .background(Color.flockBG)
    }
}

/// Renders the weekly card to a high-res image for sharing. Main-actor only.
@MainActor
func renderWeeklyReportCard(count: Int, cities: Int) -> UIImage? {
    let renderer = ImageRenderer(content: WeeklyReportCardView(count: count, cities: cities))
    renderer.scale = 3
    return renderer.uiImage
}

/// The in-app entry point: a tappable bar that renders the weekly card and opens
/// the share sheet. Shown on the Alerts tab whenever there's a week to report.
struct WeeklyReportShareBar: View {
    let count: Int
    let cities: Int
    @State private var shareImage: UIImage?
    @State private var showShare = false

    private var shareCaption: String {
        "\(count) Flock camera\(count == 1 ? "" : "s") logged my plate this week 👁️ See who's tracking you — https://flockalertapp.com"
    }

    var body: some View {
        Button {
            shareImage = renderWeeklyReportCard(count: count, cities: cities)
            showShare = shareImage != nil
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "square.and.arrow.up.circle.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(Color.flockPrimary)
                    .frame(width: 32)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Your week in surveillance")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Color.flockText)
                    Text("\(count) camera\(count == 1 ? "" : "s") logged you\(cities > 1 ? " across \(cities) cities" : ""). Share it.")
                        .font(.system(size: 11))
                        .foregroundStyle(Color.flockTextSub)
                }
                Spacer()
                Image(systemName: "arrow.right")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.flockPrimary)
            }
            .padding(14)
            .background(Color.flockPrimary.opacity(0.1))
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $showShare) {
            if let img = shareImage {
                ShareSheet(items: [img, shareCaption])
            }
        }
    }
}
