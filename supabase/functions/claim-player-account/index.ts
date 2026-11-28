import { createClient } from "https://esm.sh/@supabase/supabase-js@2.57.0";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json",
};

function respond(status: number, body: Record<string, unknown>) {
  return new Response(JSON.stringify(body), { status, headers: corsHeaders });
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return respond(405, { error: "Method not allowed." });

  const authorization = req.headers.get("Authorization") || "";
  const jwt = authorization.match(/^Bearer\s+(.+)$/i)?.[1];
  if (!jwt) return respond(401, { error: "Sign in before creating an account." });

  let body: { username?: unknown; password?: unknown };
  try {
    body = await req.json();
  } catch {
    return respond(400, { error: "Invalid request." });
  }

  const username = typeof body.username === "string" ? body.username.trim() : "";
  const password = typeof body.password === "string" ? body.password : "";
  if (!/^[A-Za-z0-9_-]{3,15}$/.test(username)) {
    return respond(400, { error: "Username must be 3–15 characters using letters, numbers, _ or -." });
  }
  if (!/^\d{5,15}$/.test(password)) {
    return respond(400, { error: "Passcode must contain 5–15 digits." });
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!supabaseUrl || !serviceRoleKey) {
    return respond(500, { error: "Account service is not configured." });
  }

  const admin = createClient(supabaseUrl, serviceRoleKey, {
    auth: { autoRefreshToken: false, persistSession: false },
  });

  const { data: userData, error: userError } = await admin.auth.getUser(jwt);
  const user = userData?.user;
  if (userError || !user) return respond(401, { error: "Your session expired. Please sign in again." });
  if (!user.is_anonymous) {
    return respond(409, { error: user.user_metadata?.player_username ? "This account already has a username." : "This account cannot be converted to a player account." });
  }

  const normalizedUsername = username.toLowerCase();
  const syntheticEmail = normalizedUsername + "@players.school-game-website.example.com";
  const authPassword = "DevHub:" + password;

  const { data: updated, error: updateError } = await admin.auth.admin.updateUserById(user.id, {
    email: syntheticEmail,
    email_confirm: true,
    password: authPassword,
    user_metadata: { ...(user.user_metadata || {}), player_username: username },
  });

  if (updateError) {
    const message = updateError.message || "Account could not be created.";
    if (/already|exists|duplicate|unique/i.test(message)) {
      return respond(409, { error: "That username is already taken. Choose another one." });
    }
    return respond(400, { error: "Account could not be created. Please check your details and try again." });
  }

  return respond(200, { ok: true, username: updated.user?.user_metadata?.player_username || username });
});
