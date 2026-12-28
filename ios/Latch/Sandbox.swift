import SwiftUI

// A pretend account and tag, for looking at the real screens without signing up.
// Turning it on is only possible in debug builds, so it never works in the App Store version.
enum Sandbox {
    static let token = "sandbox"

    #if DEBUG
    static let key = "sandbox"
    static var isOn: Bool { UserDefaults.standard.bool(forKey: key) }
    #else
    static let isOn = false
    #endif
}

#if DEBUG
/// Turns the sandbox on. Shows nothing once it is on.
struct SandboxButton: View {
    @AppStorage(Sandbox.key) private var isOn = false

    var body: some View {
        if !isOn {
            Button("Open sandbox") { isOn = true }
                .frame(maxWidth: .infinity, minHeight: 44)
        }
    }
}

/// The label at the top of the screen, which also jumps to any screen
struct SandboxBar: View {
    @Environment(Account.self) private var account
    @Environment(Blocker.self) private var blocker
    @AppStorage(Sandbox.key) private var isOn = false

    var body: some View {
        Menu {
            Button("Sign up") { show(signedIn: false, hasTag: false) }
            Button("Add your tag") { show(signedIn: true, hasTag: false) }
            Button("No apps picked") { show(apps: []) }
            Button("Apps are open") { show() }
            Button("Apps are blocked") { show(blocking: true) }
            Button("Emergency unblock used") { show(blocking: true, emergencyUsed: true) }
            Divider()
            Button("Leave sandbox", role: .destructive) { isOn = false }
        } label: {
            Text("Sandbox")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.ink)
                .padding(.horizontal, 14)
                .frame(minHeight: 30)
                .background(Theme.sun, in: Capsule())
                .frame(minHeight: 44)
        }
        .padding(.top, 24)
    }

    private func show(signedIn: Bool = true, hasTag: Bool = true, apps: Set<String> = Blocker.sandboxApps,
                      blocking: Bool = false, emergencyUsed: Bool = false) {
        account.showSandbox(signedIn: signedIn, hasTag: hasTag)
        blocker.showSandbox(apps: apps, blocking: blocking, emergencyUsed: emergencyUsed)
    }
}

/// Stands in for the iPhone's tag reader
struct SandboxScan: View {
    @Environment(\.dismiss) private var dismiss
    let onToken: @MainActor (String) -> Void

    var body: some View {
        VStack(spacing: 16) {
            Text("Ready to scan").font(.title2.weight(.semibold))
            Button { finish(Sandbox.token) } label: {
                VStack(spacing: 16) {
                    TagDisc(latched: true, size: 110)
                    Text("Tap your pretend tag").fontWeight(.semibold)
                }
            }
            .buttonStyle(.plain)
            Button("Try a wrong tag") { finish("wrong") }
                .frame(minHeight: 44)
        }
        .padding(24)
        .foregroundStyle(Theme.ink)
        .tint(Theme.ink)
        .presentationDetents([.height(320)])
        .presentationBackground(.white)
    }

    private func finish(_ token: String) {
        dismiss()
        onToken(token)
    }
}

/// Stands in for Apple's app picker
struct SandboxPicker: View {
    @Environment(Blocker.self) private var blocker
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List(Blocker.sandboxApps.sorted(), id: \.self) { app in
                Toggle(app, isOn: Binding(
                    get: { blocker.pretendApps.contains(app) },
                    set: { on in
                        if on { blocker.pretendApps.insert(app) } else { blocker.pretendApps.remove(app) }
                    }
                ))
            }
            .navigationTitle("Pretend apps")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Done") { dismiss() } }
        }
    }
}
#endif
