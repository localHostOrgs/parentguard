import { z } from "npm:zod@3.23.8";
import { serve, json, parseBody, HttpError } from "../_shared/http.js";
import { requireUser, loadSessionForUser } from "../_shared/auth.js";
import { turnPassword } from "../_shared/crypto.js";

const Body = z.object({ session_id: z.string().uuid() }).strict();
const TTL_SECONDS = 600; // credentials live 10 minutes

serve(async (req) => {
  const { session_id } = await parseBody(req, Body); // validate first
  const { admin, user } = await requireUser(req); // verify the token
  const { session } = await loadSessionForUser(admin, session_id, user); // must be a participant
  if (!["approved", "active"].includes(session.status)) throw new HttpError(409, "session_not_approved"); // approved sessions only
  const secret = Deno.env.get("TURN_SHARED_SECRET"); // shared with the TURN server
  const urls = (Deno.env.get("TURN_URLS") ?? "").split(",").filter(Boolean); // comma-separated server URLs
  if (!secret || urls.length === 0) throw new HttpError(503, "turn_not_configured"); // feature disabled until configured
  const expiry = Math.floor(Date.now() / 1000) + TTL_SECONDS; // unix expiry time
  const username = `${expiry}:${session.id}`; // TURN servers read the expiry from the username
  return json({ urls, username, credential: await turnPassword(secret, username), ttl: TTL_SECONDS }); // WebRTC iceServers values
});