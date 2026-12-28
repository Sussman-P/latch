import FamilyControls
import SwiftUI
import Supabase

struct HomeView: View {
    @Environment(Account.self) private var account
    @Environment(Blocker.self) private var blocker
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var scanner = TagScanner()
    @State private var picking = false
    @State private var confirmDelete = false
    @State private var confirmEmergency = false
    @State private var message = ""
    #if DEBUG
    @State private var pretendScan = false
    @State private var pretendPick = false
    #endif

    var body: some View {
        @Bindable var blocker = blocker
        VStack(spacing: 14) {
            HStack {
                Text("Latch").font(.title3.weight(.semibold))
                Spacer()
                if !blocker.isBlocking { accountMenu }
            }
            .frame(minHeight: 44)

            Spacer()
            Button(action: scan) {
                TagDisc(latched: blocker.isBlocking)
            }
            .buttonStyle(.plain)
            .disabled(needsApps)
            .opacity(needsApps ? 0.35 : 1)
            .accessibilityLabel(blocker.isBlocking ? "Scan tag to unblock" : "Scan tag to block")
            .padding(.bottom, 32)

            Text(blocker.isBlocking ? "Apps are blocked" : "Apps are open")
                .font(.largeTitle.weight(.semibold))
            Text(hint)
                .multilineTextAlignment(.center)
                .opacity(0.75)
            if !message.isEmpty {
                Text(message)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(blocker.isBlocking ? Theme.sun : Theme.alert)
            }
            Spacer()

            if blocker.isBlocking {
                // Safety net for a lost or broken tag
                if let date = blocker.emergencyReturns {
                    Text("Next emergency unblock: \(date.formatted(date: .abbreviated, time: .shortened))")
                        .multilineTextAlignment(.center)
                        .opacity(0.75)
                        .frame(minHeight: 56)
                } else {
                    Button("Emergency unblock") { confirmEmergency = true }
                        .frame(minHeight: 56)
                }
            } else {
                Button(needsApps ? "Choose apps to block" : "Change apps") { Task { await choose() } }
                    .buttonStyle(PrimaryButton())
            }
        }
        .padding(24)
        .sensoryFeedback(.success, trigger: blocker.isBlocking)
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
            Button("Unblock") { animate { blocker.emergencyUnblock() } }
        } message: {
            Text("You get one a month.")
        }
        #if DEBUG
        .sheet(isPresented: $pretendScan) { SandboxScan(onToken: use) }
        .sheet(isPresented: $pretendPick) { SandboxPicker() }
        #endif
    }

    private var accountMenu: some View {
        Menu {
            Button("Sign out") { Task { await account.signOut() } }
            Button("Delete account", role: .destructive) { confirmDelete = true }
            #if DEBUG
            SandboxButton()
            #endif
        } label: {
            Image(systemName: "person.crop.circle")
                .font(.title2)
                .frame(width: 44, height: 44, alignment: .trailing)
        }
        .accessibilityLabel("Account")
    }

    private var needsApps: Bool { !blocker.isBlocking && blocker.nothingPicked }

    private var hint: String {
        if blocker.isBlocking { return "Press the circle, then hold your iPhone to your tag to open them." }
        if needsApps { return "Pick the apps that pull you in." }
        return "Press the circle, then hold your iPhone to your tag to block them."
    }

    private func animate(_ change: () -> Void) {
        withAnimation(reduceMotion ? nil : .spring(duration: 0.5, bounce: 0.2), change)
    }

    private func scan() {
        #if DEBUG
        if account.isSandbox {
            pretendScan = true
            return
        }
        #endif
        guard TagScanner.available else {
            message = "This device cannot scan tags."
            return
        }
        scanner.scan { use($0) }
    }

    private func use(_ token: String) {
        guard account.owns(token: token) else {
            message = "That is not your tag."
            return
        }
        message = ""
        animate { blocker.toggle() }
    }

    private func choose() async {
        #if DEBUG
        if account.isSandbox {
            pretendPick = true
            return
        }
        #endif
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            message = ""
            picking = true
        } catch {
            message = "Allow Screen Time access to choose apps."
        }
    }
}

#Preview {
    HomeView()
        .environment(Account())
        .environment(Blocker())
        .foregroundStyle(Theme.ink)
        .background(Theme.mist)
}
