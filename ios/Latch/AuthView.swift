import SwiftUI
import Supabase

// Sign up and log in are the same flow: email, then a code
struct AuthView: View {
    @Environment(Account.self) private var account
    @State private var email = ""
    @State private var code = ""
    @State private var codeSent = false
    @State private var busy = false
    @State private var message = ""
    @FocusState private var focused: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                TagDisc(latched: codeSent, size: 72)
                    .padding(.leading, 10)
                    .padding(.top, 48)
                    .padding(.bottom, 20)

                Text(codeSent ? "Check your email" : "Welcome to Latch")
                    .font(.largeTitle.weight(.semibold))
                Text(codeSent ? "We sent a code to \(address)." : "Enter your email to sign up or log in. No password needed.")
                    .opacity(0.75)

                Group {
                    if codeSent {
                        TextField("Code", text: $code, prompt: prompt("Code"))
                            .keyboardType(.numberPad)
                            .textContentType(.oneTimeCode)
                    } else {
                        TextField("Email", text: $email, prompt: prompt("Email"))
                            .keyboardType(.emailAddress)
                            .textContentType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }
                }
                .focused($focused)
                .font(.title3)
                .padding(.horizontal, 20)
                .frame(minHeight: 56)
                .background(.white, in: RoundedRectangle(cornerRadius: 18))

                if !message.isEmpty {
                    Text(message).foregroundStyle(Theme.alert)
                }

                Button(codeSent ? "Continue" : "Send code") { Task { await submit() } }
                    .buttonStyle(PrimaryButton())
                    .disabled(busy || (codeSent ? code.isEmpty : !email.contains("@")))

                if codeSent {
                    Button("Use a different email") {
                        withAnimation { codeSent = false }
                        code = ""
                        message = ""
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                }

                #if DEBUG
                SandboxButton()
                #endif
            }
            .padding(.horizontal, 24)
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private var address: String { email.trimmingCharacters(in: .whitespaces) }

    private func prompt(_ text: String) -> Text {
        Text(text).foregroundStyle(Theme.ink.opacity(0.6))
    }

    private func submit() async {
        busy = true
        defer { busy = false }
        message = ""
        if account.isSandbox {
            // Any email and any code will do
            if codeSent { account.signedIn = true } else { withAnimation { codeSent = true } }
            return
        }
        do {
            if codeSent {
                try await supabase.auth.verifyOTP(
                    email: address, token: code.trimmingCharacters(in: .whitespaces), type: .email)
            } else {
                try await supabase.auth.signInWithOTP(email: address)
                withAnimation { codeSent = true }
                focused = true
            }
        } catch {
            message = error.localizedDescription
        }
    }
}
