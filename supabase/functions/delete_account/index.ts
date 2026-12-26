import { createClient } from "npm:@supabase/supabase-js@2";

const db = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
);

Deno.serve(async (req) => {
  if (req.method !== "POST") return new Response("Method not allowed", { status: 405 });

  const jwt = req.headers.get("Authorization")?.replace("Bearer ", "") ?? "";
  const { data: { user } } = await db.auth.getUser(jwt);
  if (!user) return new Response("Not signed in", { status: 401 });

  const { error } = await db.auth.admin.deleteUser(user.id);
  if (error) return new Response("Could not delete", { status: 500 });
  return new Response("ok");
});
