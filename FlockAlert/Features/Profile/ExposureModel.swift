import SwiftUI
import CoreLocation

/// Shared, honest ALPR exposure scoring.
///
/// Used by both "Have I Been Flocked?" (your current GPS) and "Check a place"
/// (any searched location) so they always score the same way. A plate number
/// can't change your exposure, WHERE you are does, so this is driven purely by
/// the real, documented cameras around a coordinate.
struct AreaExposure {
    static let areaRadiusMiles = 5.0
    static let commuteRadiusMiles = 1.0

    let areaCount: Int          // cameras within 5 miles
    let commuteCount: Int       // cameras within 1 mile
    let nearestMiles: Double?   // distance to the single closest camera
    let score: Int              // 0–100

    init(center: CLLocationCoordinate2D, activeCameras: [Camera]) {
        let origin = CLLocation(latitude: center.latitude, longitude: center.longitude)
        let dists = activeCameras.map { origin.distance(from: $0.clLocation) }
        let areaMetres = Self.areaRadiusMiles * 1609.34
        let commuteMetres = Self.commuteRadiusMiles * 1609.34

        areaCount = dists.filter { $0 <= areaMetres }.count
        commuteCount = dists.filter { $0 <= commuteMetres }.count
        nearestMiles = dists.min().map { $0 / 1609.34 }

        if areaCount == 0 {
            score = 0
        } else {
            let nearest = (nearestMiles ?? Self.areaRadiusMiles)
            let proximity = max(0.0, 40.0 * (1.0 - nearest / 3.0))   // 0–40, closest camera weighs most
            let commute   = min(35.0, Double(commuteCount) * 5.0)    // 0–35, density within a mile
            let area      = min(25.0, Double(areaCount))             // 0–25, density within 5 miles
            score = Int((proximity + commute + area).rounded())
        }
    }

    var level: ExposureLevel { ExposureLevel(score: score) }

    /// Meter fill uses the raw score so it moves smoothly, not in coarse steps.
    var fraction: Double { min(1.0, max(0.04, Double(score) / 100.0)) }

    /// Rough weekly-reads model: a typical weekday round-trip passes roughly half
    /// the cameras in your immediate 1-mile corridor, ~2 passes/day, 5 days.
    var weeklyEstimate: Int { Int((Double(commuteCount) * 0.5 * 2.0 * 5.0).rounded()) }

    /// A short "0.3mi" / "<0.1mi" label for the nearest camera.
    var nearestLabel: String {
        guard let m = nearestMiles else { return ", " }
        if m < 0.1 { return "<0.1mi" }
        if m < 10 { return String(format: "%.1fmi", m) }
        return "\(Int(m.rounded()))mi"
    }
}

enum ExposureLevel {
    case none, low, moderate, high, severe

    init(score: Int?) {
        switch score {
        case .none:           self = .none
        case .some(0):        self = .none
        case .some(1...25):   self = .low
        case .some(26...50):  self = .moderate
        case .some(51...75):  self = .high
        default:              self = .severe
        }
    }

    var label: String {
        switch self {
        case .none:     return "Minimal"
        case .low:      return "Low"
        case .moderate: return "Moderate"
        case .high:     return "High"
        case .severe:   return "Severe"
        }
    }

    var headline: String {
        switch self {
        case .none:     return "MINIMAL EXPOSURE"
        case .low:      return "LOW EXPOSURE"
        case .moderate: return "MODERATE EXPOSURE"
        case .high:     return "HIGH EXPOSURE"
        case .severe:   return "SEVERE EXPOSURE"
        }
    }

    var color: Color {
        switch self {
        case .none:     return .flockSafe
        case .low:      return .flockSafe
        case .moderate: return .flockCaution
        case .high:     return .flockAlert
        case .severe:   return .flockAlert
        }
    }
}
