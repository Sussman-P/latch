import FamilyControls
import SwiftUI
import Supabase

struct HomeView: View {
    @Environment(Account.self) private var account
    @Environment(Blocker.self) private var blocker
    @State private var scanner = TagScanner()
    @State private var picking = false
    @State private var confirmDelete = false
    @State private var confirmEmergency = false
    @State private var message = ""

    var body: some View {
        @Bindable var blocker = blocker
        VStack(spacing: 20) {
            Text(blocker.isBlocking ? "Apps are blocked" : "Apps are open").font(.title.bold())
            Button(blocker.isBlocking ? "Tap tag to unblock" : "Tap tag to block") {
                scanner.scan { token in
                    guard account.owns(token: token) else { message = "That is not your tag."; return }
                    message = ""
                    blocker.toggle()
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(!blocker.isBlocking && blocker.nothingPicked)

            if blocker.isBlocking {
                // Safety net for a lost or broken tag
                Button("Emergency unblock (\(blocker.emergencyLeft) left)") { confirmEmergency = true }
                    .disabled(blocker.emergencyLeft == 0)
            } else {
                Button("Choose apps to block") { Task { await choose() } }
                Button("Sign out") { Task { try? await supabase.auth.signOut() } }
                Button("Delete account", role: .destructive) { confirmDelete = true }
            }
            Text(message).foregroundStyle(.red)
        }
        .padding()
        .familyActivityPicker(isPresented: $picking, selection: $blocker.selection)
        .confirmationDialog("Delete your account?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                Task {
                    do { try await account.deleteAccount() }
                    catch { message = "Could not delete. Try again." }
                }
            }
        }
        .confirmationDialog("Use an emergency unblock?", isPresented: $confirmEmergency, titleVisibility: .visible) {
            Button("Unblock") { blocker.emergencyUnblock() }
        }
    }

    private func choose() async {
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            picking = true
        } catch {
            message = "Allow Screen Time access to choose apps."
        }
    }
}
