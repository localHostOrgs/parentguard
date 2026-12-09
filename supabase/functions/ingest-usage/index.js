import { z } from "npm:zod@3.23.8";
import { serve, json, parseBody, HttpError } from "../_shared/http.js";
import { requireUser } from "../_shared/auth.js";
import { enforceRateLimit } from "../_shared/db.js";

const Body = z.object({
  device_id: z.string().uuid(),
  summary_date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/), // YYYY-MM-DD
  category_totals: z
    .record(z.string().min(1).max(64), z.number().int().min(0).max(1440)) // minutes per category, max one day
    .refine((o) => Object.keys(o).length <= 50, "too many categories"), // cap the payload
}).strict();

serve(async (req) => {
  const body = await parseBody(req, Body); // validate first
  const { admin, user } = await requireUser(req); // verify the token
  const latest = new Date(Date.now() + 24 * 3600 * 1000).toISOString().slice(0, 10); // tomorrow, for clock differences
  if (body.summary_date > latest) throw new HttpError(400, "date_in_future"); // reject future dates
  const { data: device, error: devErr } = await admin
    .from("devices")
    .select("id")
    .eq("id", body.device_id)
    .eq("child_user_id", user.id) // the caller must own this device
    .maybeSingle();
  if (devErr) throw devErr;
  if (!device) throw new HttpError(403, "not_your_device"); // never trust a device id from the body alone
  await enforceRateLimit(admin, `usage:${device.id}`, 60, 3600); // 60 uploads per hour per device
  const { error } = await admin.from("usage_summaries").upsert(
    { device_id: device.id, summary_date: body.summary_date, category_totals: body.category_totals },
    { onConflict: "device_id,summary_date" }, // one row per device per day
  );
  if (error) throw error;
  await admin.from("devices").update({ last_seen_at: new Date().toISOString() }).eq("id", device.id); // heartbeat
  return json({ ok: true });
});