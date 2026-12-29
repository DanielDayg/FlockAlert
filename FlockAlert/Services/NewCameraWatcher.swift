import Foundation
import UserNotifications

/// Fires a re-engagement notification when new ALPR cameras show up within 5 miles
/// of the user: "3 new cameras were mapped near you this week."
///
/// With no backend we can't perfectly tell a newly-*installed* camera from one that
/// was simply newly-*downloaded* from OpenStreetMap, so we're careful:
///   1. The first time we ever see the user's area, we seed a baseline silently.
///   2. For a settling window after that, we keep absorbing whatever the map sync
///      discovers into the baseline WITHOUT notifying, this soaks up the bulk of
///      the initial Overpass backfill so it isn't mistaken for new installs.
///   3. Only once the baseline has settled do genuinely-new camera IDs trigger a
///      notification, and then at most once a week.
/// The copy says "mapped," not "installed," because that's the honest claim.
final class NewCameraWatcher {
    static let shared = NewCameraWatcher()
    private init() {}

    private let idsKey = "newcam_baseline_ids"
    private let establishedKey = "newcam_baseline_established"   // Date baseline first set
    private let lastNotifiedKey = "newcam_last_notified"         // Date last alert fired

    private let settlePeriod: TimeInterval = 3 * 24 * 3600       // 3 days to absorb sync backfill
    private let notifyCooldown: TimeInterval = 7 * 24 * 3600     // at most weekly

    private let defaults = UserDefaults.standard

    /// Call with the IDs of active cameras currently within ~5 miles of the user.
    func evaluate(nearbyCameraIDs current: Set<UUID>) {
        guard !current.isEmpty else { return }
        let currentStrings = Set(current.map { $0.uuidString })
        let now = Date()

        // First run, seed the baseline silently.
        guard let establishedTS = defaults.object(forKey: establishedKey) as? Double else {
            saveBaseline(currentStrings, established: now)
            return
        }
        let established = Date(timeIntervalSince1970: establishedTS)
        let baseline = Set(defaults.stringArray(forKey: idsKey) ?? [])

        // Still settling, absorb everything, don't notify.
        if now.timeIntervalSince(established) < settlePeriod {
            saveIDs(baseline.union(currentStrings))
            return
        }

        let newIDs = currentStrings.subtracting(baseline)

        // Nothing new (or we just alerted recently) → keep the baseline current.
        let lastNotified = (defaults.object(forKey: lastNotifiedKey) as? Double).map { Date(timeIntervalSince1970: $0) }
        let cooldownOK = lastNotified.map { now.timeIntervalSince($0) >= notifyCooldown } ?? true

        if !newIDs.isEmpty && cooldownOK {
            notify(count: newIDs.count)
            defaults.set(now.timeIntervalSince1970, forKey: lastNotifiedKey)
        }

        // Always fold the current set in so removed/renamed nodes don't linger and
        // today's cameras become tomorrow's baseline.
        saveIDs(baseline.union(currentStrings))
    }

    // MARK: - Notification

    private func notify(count: Int) {
        let content = UNMutableNotificationContent()
        content.sound = UNNotificationSound(named: UNNotificationSoundName("tweet.caf"))
        content.interruptionLevel = .active
        if count == 1 {
            content.title = "📍 New camera near you"
            content.body  = "A Flock ALPR camera was just mapped within 5 miles of you. Tap to see where."
        } else {
            content.title = "📍 \(count) new cameras near you"
            content.body  = "\(count) Flock ALPR cameras were just mapped within 5 miles of you. Tap to see where."
        }
        content.userInfo = ["type": "newCamerasNearby"]

        let req = UNNotificationRequest(
            identifier: "newcam-\(Int(Date().timeIntervalSince1970))",
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        )
        UNUserNotificationCenter.current().add(req)
    }

    // MARK: - Persistence

    private func saveBaseline(_ ids: Set<String>, established: Date) {
        defaults.set(Array(ids), forKey: idsKey)
        defaults.set(established.timeIntervalSince1970, forKey: establishedKey)
    }

    private func saveIDs(_ ids: Set<String>) {
        // Cap the stored set so it can't grow unbounded for heavy travelers.
        let capped = ids.count > 5000 ? Set(ids.prefix(5000)) : ids
        defaults.set(Array(capped), forKey: idsKey)
    }
}
