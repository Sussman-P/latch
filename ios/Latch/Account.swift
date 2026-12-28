import CryptoKit
import Foundation
import Supabase

@MainActor @Observable
final class Account {
    var signedIn = false
    // Cached so unblocking works with no internet
    var tagHashes: Set<String> = Set(UserDefaults.standard.stringArray(forKey: "tagHashes") ?? []) {
        didSet { UserDefaults.standard.set(Array(tagHashes), forKey: "tagHashes") }
    }

    func watch() async {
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
        let result: String = try await supabase
            .rpc("claim_tag", params: ["p_token": token]).execute().value
        if result == "claimed" { await refreshTags() }
        return result
    }

    func owns(token: String) -> Bool {
        let hash = SHA256.hash(data: Data(token.utf8))
            .map { String(format: "%02x", $0) }.joined()
        return tagHashes.contains(hash)
    }

    func deleteAccount() async throws {
        try await supabase.functions.invoke("delete_account")
        try? await supabase.auth.signOut(scope: .local)
    }
}
