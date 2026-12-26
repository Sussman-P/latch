import SwiftUI
import Supabase

struct ClaimView: View {
    @Environment(Account.self) private var account
    @State private var scanner = TagScanner()
    @State private var message = ""

    var body: some View {
        VStack(spacing: 20) {
            Text("Add your tag").font(.title.bold())
            Button("Scan tag") {
                scanner.scan { token in Task { await claim(token) } }
            }
            .buttonStyle(.borderedProminent)
            Link("I need a tag", destination: storeURL)
            Text(message).foregroundStyle(.red)
            Button("Sign out") { Task { try? await supabase.auth.signOut() } }
        }
        .padding()
    }

    private func claim(_ token: String) async {
        do {
            switch try await account.claim(token: token) {
            case "claimed": message = ""
            case "taken": message = "That tag belongs to another account."
            case "disabled": message = "That tag has been turned off."
            default: message = "That is not a Latch tag."
            }
        } catch {
            message = "Could not reach the server. Try again."
        }
    }
}
