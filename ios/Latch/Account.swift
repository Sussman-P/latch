import CryptoKit
import Foundation
import Supabase

@MainActor @Observable
final class Account {
    let isSandbox = Sandbox.isOn
    var signedIn = Sandbox.isOn
    // Cached so unblocking works with no internet
    var tagHashes: Set<String> = Sandbox.isOn
        ? [Account.hash(Sandbox.token)]
        : Set(UserDefaults.standard.stringArray(forKey: "tagHashes") ?? []) {
        didSet {
            guard !isSandbox else { return }
            UserDefaults.standard.set(Array(tagHashes), forKey: "tagHashes")
        }
    }

    func watch() async {
        guard !isSandbox else { return }
        for await (_, session) in supabase.auth.authStateChanges {
            signedIn = session != nil
            // Never clear the cache here: losing it while blocked would stop the tag from unblocking.
            // The next sign in replaces it.
            if signedIn { await refreshTags() }
        }
    }

    func refreshTags() async {
        struct Row: Decodable { let token_hash: String }
        // On a network error keep what we already have
        guard let rows: [Row] = try? await supabase.from("tags")
            .select("token_hash").execute().value else { return }
        tagHashes = Set(rows.map(\.token_hash))
    }

    func claim(token: String) async throws -> String {
        if isSandbox {
            guard token == Sandbox.token else { return "unknown" }
            tagHashes = [Self.hash(token)]
            return "claimed"
        }
        let result: String = try await supabase
            .rpc("claim_tag", params: ["p_token": token]).execute().value
        if result == "claimed" { await refreshTags() }
        return result
    }

    func owns(token: String) -> Bool {
        tagHashes.contains(Self.hash(token))
    }

    private nonisolated static func hash(_ token: String) -> String {
        SHA256.hash(data: Data(token.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    func signOut() async {
        if isSandbox {
            signedIn = false
            tagHashes = []
        } else {
            try? await supabase.auth.signOut()
        }
    }

    func deleteAccount() async throws {
        if isSandbox { return await signOut() }
        try await supabase.functions.invoke("delete_account")
        try? await supabase.auth.signOut(scope: .local)
    }

    #if DEBUG
    func showSandbox(signedIn: Bool, hasTag: Bool) {
        guard isSandbox else { return }
        self.signedIn = signedIn
        tagHashes = hasTag ? [Self.hash(Sandbox.token)] : []
    }
    #endif
}
