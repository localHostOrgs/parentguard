import { z } from "npm:zod@3.23.8";
import { serve, json, parseBody, HttpError } from "../_shared/http.js";
import { requireParent, requireFamilyParent } from "../_shared/auth.js";
import { writeAudit } from "../_shared/db.js";
import { pushToUsers } from "../_shared/push.js";

const Body = z.object({ device_id: z.string().uuid() }).strict();

serve(async (req) => {
  const { device_id } = await parseBody(req, Body); // validate first
  const { admin, user } = await requireParent(req); // parents only
  const { data: device, error: devErr } = await admin
    .from("devices").select("id, family_id, child_user_id").eq("id", device_id).maybeSingle();
  if (devErr) throw devErr;
  if (!device) throw new HttpError(404, "device_not_found");
  await requireFamilyParent(admin, user.id, device.family_id); // parent of this device's family
  const { data: consent, error: consentErr } = await admin
    .from("consent_records").select("id")
    .eq("device_id", device.id).eq("feature", "screen_sharing").is("revoked_at", null) // active consent only
    .limit(1);
  if (consentErr) throw consentErr;
  if (!consent?.length) throw new HttpError(409, "consent_missing"); // child never agreed to this feature
  const { data: session, error } = await admin
    .from("screen_share_sessions")
    .insert({ device_id: device.id, requested_by: user.id, status: "requested", requested_at: new Date().toISOString() })
    .select("id, requested_at").single();
  if (error) {
    if (error.code === "23505") throw new HttpError(409, "session_in_progress"); // partial unique index: one open session per device
    throw error;
  }
  await writeAudit(admin, user.id, "screen_share_requested", `device:${device.id}`); // required audit entry
  await pushToUsers(admin, [device.child_user_id], // notify the child device
    { title: "Screen sharing request", body: "A parent has asked to view your screen. Open the app to respond." }, // no private details
    { type: "screen_share_request", session_id: session.id }); // the app uses this to open the right screen
  return json({ session_id: session.id, expires_at: new Date(Date.parse(session.requested_at) + 2 * 60 * 1000).toISOString() }, 201); // 2-minute answer window
});