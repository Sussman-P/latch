import Foundation
import Supabase

// Both values are safe to ship in the app. Never put the service role or Stripe keys here.
let supabase = SupabaseClient(
    supabaseURL: URL(string: "https://pdwyumpgvbuhjvckksxb.supabase.co")!,
    supabaseKey: "sb_publishable_yc-b51tRPxk4FNvm8dEA5Q_SPZ38tWY",
    // Keep people signed in when the app opens with no internet
    options: SupabaseClientOptions(auth: .init(emitLocalSessionAsInitialSession: true))
)
let storeURL = URL(string: "https://latchtag.pages.dev")!
