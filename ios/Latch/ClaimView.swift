import SwiftUI
import Supabase

struct ClaimView: View {
    @Environment(Account.self) private var account
    @State private var scanner = TagScanner()
    @State private var message = ""

    var body: some View {
        VStack(spacing: 16) {
            Spacer()
            TagDisc(latched: false, size: 180)
                .padding(.bottom, 28)
            Text("Add your tag")
                .font(.largeTitle.weight(.semibold))
            Text("Hold the top of your iPhone against it. You only do this once.")
                .multilineTextAlignment(.center)
                .opacity(0.75)
            if !message.isEmpty {
                Text(message)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Theme.alert)
            }
            Spacer()
            Button("Scan tag", action: scan)
                .buttonStyle(PrimaryButton())
            Link("I need a tag", destination: storeURL)
                .fontWeight(.semibold)
                .frame(minHeight: 44)
            Button("Sign out") { Task { try? await supabase.auth.signOut() } }
                .frame(minHeight: 44)
        }
        .padding(24)
    }

    private func scan() {
        guard TagScanner.available else {
            message = "This device cannot scan tags."
            return
        }
        scanner.scan { token in Task { await claim(token) } }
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
