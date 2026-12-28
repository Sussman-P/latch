import FamilyControls
import Foundation
import ManagedSettings

@MainActor @Observable
final class Blocker {
    private let store = ManagedSettingsStore()
    private let defaults = UserDefaults.standard

    // The sandbox never blocks real apps or saves anything
    static let sandboxApps: Set<String> = ["Games", "News", "Photos", "Shop", "Social", "Video"]
    let isSandbox = Sandbox.isOn
    var pretendApps = Blocker.sandboxApps

    var selection = FamilyActivitySelection() {
        didSet { defaults.set(try? JSONEncoder().encode(selection), forKey: "selection") }
    }
    private(set) var isBlocking = false
    private var lastEmergency: Date?

    /// One emergency unblock a month. When it is used up, this is the date it comes back.
    var emergencyReturns: Date? {
        guard let lastEmergency,
              let next = Calendar.current.date(byAdding: .month, value: 1, to: lastEmergency),
              next > .now else { return nil }
        return next
    }

    var nothingPicked: Bool {
        if isSandbox { return pretendApps.isEmpty }
        return selection.applicationTokens.isEmpty && selection.categoryTokens.isEmpty
            && selection.webDomainTokens.isEmpty
    }

    init() {
        guard !isSandbox else { return }
        if let data = defaults.data(forKey: "selection"),
           let saved = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data) {
            selection = saved
        }
        isBlocking = defaults.bool(forKey: "isBlocking")
        lastEmergency = defaults.object(forKey: "lastEmergency") as? Date
    }

    func toggle() { set(!isBlocking) }

    func emergencyUnblock() {
        guard emergencyReturns == nil else { return }
        lastEmergency = .now
        if !isSandbox { defaults.set(lastEmergency, forKey: "lastEmergency") }
        set(false)
    }

    private func set(_ on: Bool) {
        guard !isSandbox else {
            isBlocking = on
            return
        }
        if on {
            store.shield.applications = selection.applicationTokens
            store.shield.applicationCategories = .specific(selection.categoryTokens)
            store.shield.webDomains = selection.webDomainTokens
        } else {
            store.clearAllSettings()
        }
        isBlocking = on
        defaults.set(on, forKey: "isBlocking")
    }

    #if DEBUG
    func showSandbox(apps: Set<String>, blocking: Bool, emergencyUsed: Bool) {
        guard isSandbox else { return }
        pretendApps = apps
        lastEmergency = emergencyUsed ? .now : nil
        isBlocking = blocking
    }
    #endif
}
