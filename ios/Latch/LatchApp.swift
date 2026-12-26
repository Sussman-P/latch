import SwiftUI

@main
struct LatchApp: App {
    @State private var account = Account()
    @State private var blocker = Blocker()

    var body: some Scene {
        WindowGroup {
            Group {
                // Blocked always shows the home screen, so you can unblock while offline
                if blocker.isBlocking || (account.signedIn && !account.tagHashes.isEmpty) {
                    HomeView()
                } else if account.signedIn {
                    ClaimView()
                } else {
                    AuthView()
                }
            }
            .environment(account)
            .environment(blocker)
            .task { await account.watch() }
        }
    }
}
