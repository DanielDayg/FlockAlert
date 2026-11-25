import SwiftUI

/// A branded, shareable "your week in surveillance" card. The weekly notification
/// pulls people back in; this turns that moment into a share, "63 cameras logged
/// me this week" is exactly what people screenshot and post. Rendered to an image.
struct WeeklyReportCardView: View {
    let count: Int
    let cities: Int
    /// Month-over-month change in weekly scans, if we have a prior month to compare.
    var trendPercent: Int? = nil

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

            if let trend = trendPercent {
                TrendChip(percent: trend)
                    .padding(.top, 12)
            }

            Spacer()

            Text("See who's tracking you.")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.flockText)
            Text("Download Flock Alert, free on the App Store")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color.flockPrimary)
        }
        .padding(36)
        .frame(width: 440, height: 440, alignment: .leading)
        .background(Color.flockBG)
    }
}

/// A red/green "▲ 18% vs last month" pill. Rising surveillance is the alarming
/// story, so an up-arrow is styled as the alert color, the point people screenshot.
struct TrendChip: View {
    let percent: Int

    private var rising: Bool { percent >= 0 }

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: rising ? "arrow.up.right" : "arrow.down.right")
                .font(.system(size: 13, weight: .black))
            Text("\(abs(percent))% vs last month")
                .font(.system(size: 14, weight: .bold, design: .rounded))
        }
        .foregroundStyle(rising ? Color.flockAlert : Color.flockSafe)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background((rising ? Color.flockAlert : Color.flockSafe).opacity(0.15))
        .clipShape(Capsule())
    }
}

/// Renders the weekly card to a high-res image for sharing. Main-actor only.
@MainActor
func renderWeeklyReportCard(count: Int, cities: Int, trendPercent: Int? = nil) -> UIImage? {
    let renderer = ImageRenderer(content: WeeklyReportCardView(count: count, cities: cities, trendPercent: trendPercent))
    renderer.scale = 3
    return renderer.uiImage
}

/// The in-app entry point: a tappable bar that renders the weekly card and opens
/// the share sheet. Shown on the Alerts tab whenever there's a week to report.
struct WeeklyReportShareBar: View {
    let count: Int
    let cities: Int
    var trendPercent: Int? = nil
    @State private var shareImage: UIImage?
    @State private var showShare = false

    private var shareCaption: String {
        let trendBit = trendPercent.map { $0 >= 0 ? ", up \($0)% from last month" : ", down \(abs($0))% from last month" } ?? ""
        return "\(count) Flock camera\(count == 1 ? "" : "s") logged my plate this week\(trendBit) 👁️ See who's tracking you, https://flockalertapp.com"
    }

    var body: some View {
        Button {
            shareImage = renderWeeklyReportCard(count: count, cities: cities, trendPercent: trendPercent)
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
                    Text("\(count) camera\(count == 1 ? "" : "s") logged you\(cities > 1 ? " across \(cities) cities" : "")\(trendPercent.map { $0 >= 0 ? " · ▲\($0)%" : " · ▼\(abs($0))%" } ?? ""). Share it.")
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
