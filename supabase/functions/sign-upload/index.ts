// Supabase Edge Function: gives a signed-in admin a short-lived link to upload
// one file (book PDF or cover image) straight to Cloudflare R2.
// The R2 keys stay here, in Supabase secrets; they never reach the app.
import { createClient } from "npm:@supabase/supabase-js@2";
import { AwsClient } from "npm:aws4fetch@1.0.20";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, "Content-Type": "application/json" } });

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "Use POST" }, 405);

  // 1. Who is asking? Must be signed in AND on the admin team.
  // The service key is provided to every Edge Function by Supabase itself.
  const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const jwt = (req.headers.get("Authorization") ?? "").replace(/^Bearer\s+/i, "");
  const { data: { user } } = await db.auth.getUser(jwt);
  if (!user) return json({ error: "Not signed in" }, 401);
  const { data: member } = await db.from("admin_members").select("role").eq("user_id", user.id).maybeSingle();
  if (!member) return json({ error: "Not an admin" }, 403);

  // 2. What is being uploaded?
  const { kind, contentType } = await req.json().catch(() => ({}));
  const types: Record<string, { folder: string; ext: string; mime: string }> = {
    book: { folder: "books", ext: "pdf", mime: "application/pdf" },
    cover: { folder: "covers", ext: "png", mime: "image/png" },
  };
  const t = types[kind as string];
  if (!t) return json({ error: "kind must be 'book' or 'cover'" }, 400);
  if (contentType && contentType !== t.mime) return json({ error: `Expected ${t.mime}` }, 400);

  // 3. Sign a PUT link that works for 15 minutes.
  const endpoint = Deno.env.get("R2_ENDPOINT")!.replace(/\/+$/, "");
  const bucket = Deno.env.get("R2_BUCKET") ?? "granthalay-books";
  const publicBase = (Deno.env.get("R2_PUBLIC_URL") ?? "https://pub-579525e2b3a345e1b1084d2c298627aa.r2.dev").replace(/\/+$/, "");
  const key = `${t.folder}/${crypto.randomUUID()}.${t.ext}`;
  const r2 = new AwsClient({
    accessKeyId: Deno.env.get("R2_ACCESS_KEY_ID")!,
    secretAccessKey: Deno.env.get("R2_SECRET_ACCESS_KEY")!,
    service: "s3",
    region: "auto",
  });
  const url = new URL(`${endpoint}/${bucket}/${key}`);
  url.searchParams.set("X-Amz-Expires", "900");
  const signed = await r2.sign(new Request(url, { method: "PUT", headers: { "Content-Type": t.mime } }), {
    aws: { signQuery: true },
  });

  return json({ uploadUrl: signed.url, contentType: t.mime, publicUrl: `${publicBase}/${key}`, key });
});
