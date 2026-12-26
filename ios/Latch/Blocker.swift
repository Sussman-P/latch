import FamilyControls
import Foundation
import ManagedSettings

@MainActor @Observable
final class Blocker {
    private let store = ManagedSettingsStore()
    private let defaults = UserDefaults.standard

    var selection = FamilyActivitySelection() {
        didSet { defaults.set(try? JSONEncoder().encode(selection), forKey: "selection") }
    }
    private(set) var isBlocking = false
    private(set) var emergencyLeft = 5

    var nothingPicked: Bool {
        selection.applicationTokens.isEmpty && selection.categoryTokens.isEmpty
            && selection.webDomainTokens.isEmpty
    }

    init() {
        if let data = defaults.data(forKey: "selection"),
           let saved = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data) {
            selection = saved
        }
        isBlocking = defaults.bool(forKey: "isBlocking")
        emergencyLeft = defaults.object(forKey: "emergencyLeft") as? Int ?? 5
    }

    func toggle() { set(!isBlocking) }

    func emergencyUnblock() {
        guard emergencyLeft > 0 else { return }
        emergencyLeft -= 1
        defaults.set(emergencyLeft, forKey: "emergencyLeft")
        set(false)
    }

    private func set(_ on: Bool) {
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
}
