import { sendFcm } from "./fcm.js"; // low-level sender

// Sends a notification to every registered device of the given users.
export async function pushToUsers(admin, userIds, notification, data = {}) {
  if (userIds.length === 0) return { sent: 0 }; // nothing to do
  const { data: rows, error } = await admin
    .from("push_tokens")
    .select("id, token") // the id lets us delete dead tokens
    .in("user_id", userIds); // all tokens for these users
  if (error) throw error; // database failure
  let sent = 0; // counts successful sends
  for (const row of rows ?? []) {
    const result = await sendFcm(row.token, notification, data); // try this token
    if (result.ok) sent++; // delivered
    else if (result.invalid) await admin.from("push_tokens").delete().eq("id", row.id); // clean up dead tokens
  }
  return { sent };
}