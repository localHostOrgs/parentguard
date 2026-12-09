import { z } from "npm:zod@3.23.8";
import { serve, json, parseBody, HttpError } from "../_shared/http.js";
import { adminClient } from "../_shared/auth.js";
import { safeEqual } from "../_shared/crypto.js";
import { pushToUsers } from "../_shared/push.js";

const Body = z.object({
  user_ids: z.array(z.string().uuid()).min(1).max(20), // limit fan-out
  title: z.string().min(1).max(100),
  body: z.string().min(1).max(300),
  data: z.record(z.string(), z.string()).default({}), // FCM data values must be strings
}).strict();

serve(async (req) => {
  const input = await parseBody(req, Body); // validate first
  const given = req.headers.get("Authorization") ?? ""; // caller's bearer token
  const expected = `Bearer ${Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")}`; // only the service role may call
  if (!safeEqual(given, expected)) throw new HttpError(403, "internal_only"); // apps are refused
  const result = await pushToUsers(adminClient(), input.user_ids, { title: input.title, body: input.body }, input.data); // send
  return json(result);
});