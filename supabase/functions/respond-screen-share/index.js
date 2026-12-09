import { z } from "npm:zod@3.23.8";
import { serve, json, parseBody, HttpError } from "../_shared/http.js";
import { requireUser, loadSessionForUser } from "../_shared/auth.js";
import { writeAudit } from "../_shared/db.js";
import { pushToUsers } from "../_shared/push.js";

const Body = z.object({
  session_id: z.string().uuid(),
  action: z.enum(["approve", "decline", "activate"]), // activate = capture and transport are running
}).strict();

const STATUS = { approve: "approved", decline: "declined", activate: "active" }; // action to new state

serve(async (req) => {
  const { session_id, action } = await parseBody(req, Body); // validate first
  const { admin, user } = await requireUser(req); // verify the token
  const { session, role } = await loadSessionForUser(admin, session_id, user); // who is calling?
  if (role !== "child") throw new HttpError(403, "child_only"); // only the child device may respond
  const { data, error } = await admin.rpc("transition_screen_share", { // database enforces the state machine
    p_session_id: session.id,
    p_new_status: STATUS[action],
    p_actor_id: user.id,
  });
  if (error) {
    const known = ["invalid_transition", "not_allowed", "session_expired"].find((m) => error.message.includes(m)); // expected failures
    if (known) throw new HttpError(409, known);
    throw error;
  }
  const updated = Array.isArray(data) ? data[0] : data; // function returns one row
  await writeAudit(admin, user.id, `screen_share_${updated.status}`, `session:${session.id}`); // record the outcome
  if (action !== "activate") { // tell the parent about approve/decline
    await pushToUsers(admin, [session.requested_by],
      { title: "Screen sharing", body: action === "approve" ? "Your request was approved." : "Your request was declined." },
      { type: "screen_share_response", session_id: session.id, status: updated.status });
  }
  return json({ session_id: session.id, status: updated.status });
});