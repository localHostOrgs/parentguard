import { z } from "npm:zod@3.23.8";
import { serve, json, parseBody, HttpError } from "../_shared/http.js";
import { requireUser, loadSessionForUser } from "../_shared/auth.js";
import { writeAudit } from "../_shared/db.js";
import { pushToUsers } from "../_shared/push.js";

const Body = z.object({ session_id: z.string().uuid() }).strict();

serve(async (req) => {
  const { session_id } = await parseBody(req, Body); // validate first
  const { admin, user } = await requireUser(req); // verify the token
  const { session, device, role } = await loadSessionForUser(admin, session_id, user); // must be a participant
  const { data, error } = await admin.rpc("transition_screen_share", {
    p_session_id: session.id,
    p_new_status: "ended", // the state machine decides if this is allowed right now
    p_actor_id: user.id,
  });
  if (error) {
    if (error.message.includes("invalid_transition")) throw new HttpError(409, "invalid_transition"); // e.g. already ended
    throw error;
  }
  const updated = Array.isArray(data) ? data[0] : data;
  await writeAudit(admin, user.id, "screen_share_ended", `session:${session.id}`);
  const otherSide = role === "child" ? session.requested_by : device.child_user_id; // notify whoever did not end it
  await pushToUsers(admin, [otherSide],
    { title: "Screen sharing ended", body: "The screen-sharing session has ended." },
    { type: "screen_share_ended", session_id: session.id });
  return json({ session_id: session.id, status: updated.status });
});