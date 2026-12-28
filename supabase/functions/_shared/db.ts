import { createClient } from "npm:@supabase/supabase-js@2";

// Supabase fills these in. Newer projects use SUPABASE_SECRET_KEYS, older ones the service role key.
const keys = JSON.parse(Deno.env.get("SUPABASE_SECRET_KEYS") ?? "{}");

export const db = createClient(
  Deno.env.get("SUPABASE_URL")!,
  keys.default ?? Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
);
