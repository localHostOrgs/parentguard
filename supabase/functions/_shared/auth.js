import { createClient } from "npm:@supabase/supabase-js@2"; // Supabase client library
import { HttpError } from "./http.js"; // our error type

// Creates a client with the service role key. Only ever used inside Edge Functions.
export function adminClient() {
  return createClient(
    Deno.env.get("SUPABASE_URL"), // project URL, provided automatically
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY"), // elevated key, provided automatically
    { auth: { persistSession: false, autoRefreshToken: false } }, // no sessions needed server-side
  );
}

// Verifies the caller's token and returns the admin client and the user.
export async function requireUser(req) {
  const header = req.headers.get("Authorization") ?? ""; // "Bearer <jwt>"
  const token = header.startsWith("Bearer ") ? header.slice(7) : ""; // strip the prefix
  if (!token) throw new HttpError(401, "missing_token"); // no token sent
  const admin = adminClient(); // client used for all queries
  const { data, error } = await admin.auth.getUser(token); // asks Supabase Auth to validate the token
  if (error || !data?.user) throw new HttpError(401, "invalid_token"); // expired or forged token
  return { admin, user: data.user }; // user.is_anonymous is true for child devices
}

// Same as requireUser, but rejects anonymous (child) sessions.
export async function requireParent(req) {
  const ctx = await requireUser(req); // verify the token first
  if (ctx.user.is_anonymous) throw new HttpError(403, "parents_only"); // children can never act as parents
  return ctx;
}

// Confirms the user is a parent in the given family, using the database as the source of truth.
export async function requireFamilyParent(admin, userId, familyId) {
  const { data, error } = await admin
    .from("family_members") // membership table
    .select("user_id") // we only need to know a row exists
    .eq("family_id", familyId) // this family
    .eq("user_id", userId) // this user
    .eq("member_role", "parent") // as a parent
    .maybeSingle(); // zero or one row
  if (error) throw error; // database failure
  if (!data) throw new HttpError(403, "not_family_parent"); // not a parent here
}

// Loads a screen-share session and works out whether the caller is its parent or its child.
export async function loadSessionForUser(admin, sessionId, user) {
  const { data: session, error } = await admin
    .from("screen_share_sessions") // sessions table
    .select("*, devices(id, family_id, child_user_id)") // include the device through its foreign key
    .eq("id", sessionId) // the requested session
    .maybeSingle(); // zero or one row
  if (error) throw error; // database failure
  if (!session) throw new HttpError(404, "session_not_found"); // no such session
  const device = session.devices; // the embedded device row
  if (device.child_user_id === user.id) return { session, device, role: "child" }; // caller is the child device
  if (!user.is_anonymous) { // only real accounts can be parents
    const { data: member } = await admin
      .from("family_members")
      .select("user_id")
      .eq("family_id", device.family_id) // the device's family
      .eq("user_id", user.id)
      .eq("member_role", "parent")
      .maybeSingle();
    if (member) return { session, device, role: "parent" }; // caller is a parent in that family
  }
  throw new HttpError(403, "not_a_participant"); // everyone else is refused
}