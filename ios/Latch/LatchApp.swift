import SwiftUI

@main
struct LatchApp: App {
    @State private var account = Account()
    @State private var blocker = Blocker()
    #if DEBUG
    @AppStorage(Sandbox.key) private var sandbox = false
    #endif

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
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .foregroundStyle(blocker.isBlocking ? Theme.mist : Theme.ink)
            .tint(blocker.isBlocking ? Theme.mist : Theme.ink)
            .background((blocker.isBlocking ? Theme.ink : Theme.mist).ignoresSafeArea())
            .preferredColorScheme(blocker.isBlocking ? .dark : .light)
            #if DEBUG
            .overlay(alignment: .top) {
                if account.isSandbox { SandboxBar() }
            }
            .onChange(of: sandbox) {
                account = Account()
                blocker = Blocker()
            }
            #endif
            .environment(account)
            .environment(blocker)
            .task(id: account.isSandbox) { await account.watch() }
        }
    }
}
