import { HttpError } from "./http.js"; // our error type

// Asks the database whether this key is within its limit. Throws 429 if not.
export async function enforceRateLimit(admin, key, max, windowSeconds) {
  const { data, error } = await admin.rpc("check_rate_limit", { // SQL function written by the SQL dev
    p_key: key, // what is being limited, e.g. "redeem-ip:1.2.3.4"
    p_max: max, // allowed hits per window
    p_window_seconds: windowSeconds, // window length
  });
  if (error) throw error; // database failure
  if (data !== true) throw new HttpError(429, "rate_limited"); // over the limit
}

// Appends a row to audit_logs (append-only table).
export async function writeAudit(admin, actorId, action, target) {
  const { error } = await admin.from("audit_logs").insert({
    actor_id: actorId, // who did it
    action, // what they did, e.g. "screen_share_requested"
    target, // what it was done to, e.g. "device:<id>"
  });
  if (error) throw error; // an action without an audit entry must not succeed silently
}