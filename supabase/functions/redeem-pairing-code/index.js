import { z } from "npm:zod@3.23.8";
import { serve, json, parseBody, HttpError } from "../_shared/http.js";
import { requireUser } from "../_shared/auth.js";
import { hashPairingCode } from "../_shared/crypto.js";
import { enforceRateLimit } from "../_shared/db.js";

const Body = z.object({
  code: z.string().regex(/^\d{8}$/), // exactly 8 digits
  platform: z.enum(["android"]), // Android only in version 1.0
  app_version: z.string().min(1).max(32), // sanity limit
  consents: z.array(z.enum(["usage_summaries", "location_sharing", "screen_sharing"])).max(3).default([]), // what the child agreed to
}).strict();

serve(async (req) => {
  const body = await parseBody(req, Body); // validate first
  const { admin, user } = await requireUser(req); // verify the token
  if (!user.is_anonymous) throw new HttpError(403, "child_only"); // only anonymous child sessions may redeem
  const ip = req.headers.get("x-forwarded-for")?.split(",")[0].trim() ?? "unknown"; // caller's network address
  await enforceRateLimit(admin, `redeem-user:${user.id}`, 5, 600); // 5 tries per device per 10 minutes
  await enforceRateLimit(admin, `redeem-ip:${ip}`, 20, 600); // 20 tries per network per 10 minutes
  const { data, error } = await admin.rpc("redeem_pairing_code", { // one database transaction does the real work
    p_code_hash: await hashPairingCode(body.code), // compare hashes, never plain codes
    p_child_user_id: user.id, // identity comes from the token, not the body
    p_platform: body.platform,
    p_app_version: body.app_version,
    p_consents: body.consents,
  });
  if (error) {
    if (error.message.includes("invalid_code")) throw new HttpError(400, "invalid_code"); // wrong, used or expired
    throw error; // anything else is unexpected
  }
  const row = Array.isArray(data) ? data[0] : data; // function returns a one-row table
  return json({ family_id: row.family_id, device_id: row.device_id }); // child app stores these
});