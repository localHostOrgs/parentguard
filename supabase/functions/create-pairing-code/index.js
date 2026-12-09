import { z } from "npm:zod@3.23.8"; // request validation
import { serve, json, parseBody, HttpError } from "../_shared/http.js";
import { requireParent, requireFamilyParent } from "../_shared/auth.js";
import { generatePairingCode, hashPairingCode } from "../_shared/crypto.js";
import { enforceRateLimit, writeAudit } from "../_shared/db.js";

const Body = z.object({ family_id: z.string().uuid() }).strict(); // only a family id, no extra fields

serve(async (req) => {
  const { family_id } = await parseBody(req, Body); // validate first
  const { admin, user } = await requireParent(req); // must be a signed-in, non-anonymous parent
  await requireFamilyParent(admin, user.id, family_id); // and a parent of this family
  await enforceRateLimit(admin, `create-code:${user.id}`, 5, 600); // max 5 codes per 10 minutes
  const expiresAt = new Date(Date.now() + 10 * 60 * 1000).toISOString(); // valid for 10 minutes
  for (let attempt = 0; attempt < 3; attempt++) { // retry if a random code collides
    const code = generatePairingCode(); // new 8-digit code
    const { error } = await admin.from("pairing_codes").insert({
      family_id,
      code_hash: await hashPairingCode(code), // store only the hash
      expires_at: expiresAt,
      created_by: user.id,
    });
    if (!error) {
      await writeAudit(admin, user.id, "pairing_code_created", `family:${family_id}`); // record the action
      return json({ code, expires_at: expiresAt }, 201); // plain code leaves the server only here
    }
    if (error.code !== "23505") throw error; // 23505 = duplicate hash; anything else is a real error
  }
  throw new HttpError(503, "could_not_generate_code"); // gave up after 3 collisions
});