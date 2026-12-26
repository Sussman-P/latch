import Foundation
import Supabase

// Both values are safe to ship in the app. Never put the service role or Stripe keys here.
let supabase = SupabaseClient(
    supabaseURL: URL(string: "https://YOUR_PROJECT.supabase.co")!,
    supabaseKey: "YOUR_PUBLISHABLE_KEY"
)
let storeURL = URL(string: "https://yoursite.example")!
