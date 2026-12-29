import SwiftUI

// MARK: - The Movement
//
// A curated, bundled record of communities that have voted to end, pause, or
// reject Flock Safety. No backend: the hero number is the sourced nationwide
// aggregate (200+ and climbing per public trackers), and the list below is a
// set of real, individually reported examples people can point to when they
// ask their own town to act. All copy is em-dash free by house rule.

enum ResistanceStatus: String, CaseIterable {
    case terminated  = "Terminated"
    case deactivated = "Cameras Off"
    case rejected    = "Rejected"

    var color: Color {
        switch self {
        case .terminated:  return Color.flockSafe
        case .deactivated: return Color(hex: "22D3EE")
        case .rejected:    return Color(hex: "FFB800")
        }
    }

    var icon: String {
        switch self {
        case .terminated:  return "xmark.seal.fill"
        case .deactivated: return "powersleep"
        case .rejected:    return "hand.raised.fill"
        }
    }
}

struct ResistanceEntry: Identifiable {
    let id = UUID()
    let place: String
    let state: String
    let status: ResistanceStatus
    let when: String
    let note: String

    var searchKey: String { "\(place) \(state)".lowercased() }
}

enum MovementData {
    /// Sourced nationwide aggregate, shown as the celebration hero number.
    /// Public trackers in late 2026 range from 200+ to 340+; we lead with 200+.
    static let communitiesCount = 200

    /// Real, individually reported examples. This is a sample, not the full
    /// list, the full count is the hero number above.
    static let entries: [ResistanceEntry] = [
        ResistanceEntry(place: "Los Angeles", state: "CA", status: .terminated, when: "2026",
                        note: "LAPD moved to cut Flock off after an audit found about 1 in 3 alerts were wrong."),
        ResistanceEntry(place: "Jackson", state: "MS", status: .terminated, when: "Oct 2026",
                        note: "Police chief: we are not renewing Flock, citing privacy concerns."),
        ResistanceEntry(place: "Henrico County", state: "VA", status: .terminated, when: "Oct 2026",
                        note: "County moved to end its contract as the Virginia backlash spread."),
        ResistanceEntry(place: "Richmond", state: "VA", status: .terminated, when: "Oct 2026",
                        note: "Mayor said the city would cancel its Flock contract."),
        ResistanceEntry(place: "Wausau", state: "WI", status: .terminated, when: "Oct 2026",
                        note: "Committee voted to cut off Flock payment and explore ending the deal."),
        ResistanceEntry(place: "Scottsdale", state: "AZ", status: .rejected, when: "Oct 2026",
                        note: "Council moved to cut ties while writing tighter ALPR rules."),
        ResistanceEntry(place: "Tempe", state: "AZ", status: .deactivated, when: "2026",
                        note: "City said it would turn off all of its Flock cameras."),
        ResistanceEntry(place: "Manvel", state: "TX", status: .terminated, when: "Sep 2026",
                        note: "Council voted unanimously to end its use of Flock cameras."),
        ResistanceEntry(place: "Leander", state: "TX", status: .terminated, when: "Sep 2026",
                        note: "City discontinued funding its Flock contract."),
        ResistanceEntry(place: "Robinson", state: "TX", status: .terminated, when: "Sep 2026",
                        note: "Council voted unanimously not to renew after a one-year trial."),
        ResistanceEntry(place: "Hopkinton", state: "MA", status: .terminated, when: "Aug 2026",
                        note: "Town formally terminated the contract, citing state law problems."),
        ResistanceEntry(place: "Excelsior Springs", state: "MO", status: .terminated, when: "2026",
                        note: "Council voted unanimously to terminate the city's Flock contract."),
        ResistanceEntry(place: "Oshkosh", state: "WI", status: .rejected, when: "2026",
                        note: "Officials pushed back after learning Flock's claims did not hold up."),
        ResistanceEntry(place: "Evanston", state: "IL", status: .terminated, when: "2026",
                        note: "City canceled, then caught Flock trying to reinstall cameras."),
        ResistanceEntry(place: "Austin", state: "TX", status: .terminated, when: "2025",
                        note: "Organizers got the city to end its ALPR contract, an early domino."),
    ]

    static var terminatedCount: Int { entries.filter { $0.status == .terminated }.count }

    /// Shareable text for the celebration and list screens.
    static let shareText = """
    200+ communities have now voted to end, shut off, or reject Flock surveillance cameras. The tide is turning.

    See where the cameras are near you, free:
    https://flockalertapp.com
    """
}
