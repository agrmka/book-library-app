// Supabase Edge Function: lets the super-admin add or remove team members.
// Creating sign-in accounts needs the service key, which only exists here.
import { createClient } from "npm:@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, "Content-Type": "application/json" } });

function tempPassword() {
  const chars = "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnpqrstuvwxyz23456789";
  const b = crypto.getRandomValues(new Uint8Array(14));
  return Array.from(b, (x) => chars[x % chars.length]).join("");
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  // The service key is provided to every Edge Function by Supabase itself.
  const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const jwt = (req.headers.get("Authorization") ?? "").replace(/^Bearer\s+/i, "");
  const { data: { user } } = await db.auth.getUser(jwt);
  if (!user) return json({ error: "Not signed in" }, 401);
  const { data: me } = await db.from("admin_members").select("role").eq("user_id", user.id).maybeSingle();
  if (me?.role !== "super_admin") return json({ error: "Only a super-admin can manage the team" }, 403);

  const admin = db;
  const body = await req.json().catch(() => ({}));

  if (body.action === "add") {
    const email = String(body.email ?? "").trim().toLowerCase();
    const name = String(body.name ?? "").trim() || email;
    const role = body.role === "super_admin" ? "super_admin" : "editor";
    if (!email.includes("@")) return json({ error: "Enter a valid email" }, 400);
    const password = tempPassword();
    const { data, error } = await admin.auth.admin.createUser({ email, password, email_confirm: true });
    if (error) return json({ error: error.message }, 400);
    const { error: e2 } = await admin.from("admin_members").insert({ user_id: data.user.id, email, name, role });
    if (e2) return json({ error: e2.message }, 400);
    return json({ ok: true, tempPassword: password });
  }

  if (body.action === "remove") {
    if (body.user_id === user.id) return json({ error: "You can't remove yourself" }, 400);
    const { error } = await admin.auth.admin.deleteUser(String(body.user_id));
    if (error) return json({ error: error.message }, 400);
    return json({ ok: true });
  }

  return json({ error: "Unknown action" }, 400);
});
