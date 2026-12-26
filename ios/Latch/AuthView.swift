import SwiftUI
import Supabase

// Sign up and log in are the same flow: email, then a code
struct AuthView: View {
    @State private var email = ""
    @State private var code = ""
    @State private var codeSent = false
    @State private var busy = false
    @State private var message = ""

    var body: some View {
        Form {
            Section(codeSent ? "Enter the code we emailed you" : "Sign up or log in") {
                if codeSent {
                    TextField("Code", text: $code)
                        .keyboardType(.numberPad)
                        .textContentType(.oneTimeCode)
                } else {
                    TextField("Email", text: $email)
                        .keyboardType(.emailAddress)
                        .textContentType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
                Button(codeSent ? "Continue" : "Send code") { Task { await submit() } }
                    .disabled(busy || (codeSent ? code.isEmpty : !email.contains("@")))
                if codeSent {
                    Button("Use a different email") { codeSent = false; code = ""; message = "" }
                }
            }
            if !message.isEmpty { Text(message).foregroundStyle(.red) }
        }
    }

    private func submit() async {
        busy = true
        defer { busy = false }
        message = ""
        let address = email.trimmingCharacters(in: .whitespaces)
        do {
            if codeSent {
                try await supabase.auth.verifyOTP(email: address, token: code, type: .email)
            } else {
                try await supabase.auth.signInWithOTP(email: address)
                codeSent = true
            }
        } catch {
            message = error.localizedDescription
        }
    }
}
