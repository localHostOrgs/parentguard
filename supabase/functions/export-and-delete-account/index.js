import { z } from "npm:zod@3.23.8";
import { serve, json, parseBody, HttpError } from "../_shared/http.js";
import { requireParent, requireFamilyParent } from "../_shared/auth.js";

const Body = z.object({
  family_id: z.string().uuid(),
  action: z.enum(["export", "delete"]),
  confirm: z.boolean().default(false), // must be true to delete
  close_account: z.boolean().default(false), // also delete the caller's own login
}).strict();

serve(async (req) => {
  const body = await parseBody(req, Body); // validate first
  const { admin, user } = await requireParent(req); // parents only
  await requireFamilyParent(admin, user.id, body.family_id); // parent of this family

  if (body.action === "export") {
    const { data, error } = await admin.rpc("export_family_data", { p_family_id: body.family_id }); // SQL builds the JSON
    if (error) throw error;
    return json({ export: data }); // returned to the parent app
  }

  if (!body.confirm) throw new HttpError(400, "confirmation_required"); // deletion must be explicit
  const { data: family, error: famErr } = await admin.from("families").select("created_by").eq("id", body.family_id).maybeSingle();
  if (famErr) throw famErr;
  if (family?.created_by !== user.id) throw new HttpError(403, "creator_only"); // only the family creator may delete
  const { data: devices, error: devErr } = await admin.from("devices").select("child_user_id").eq("family_id", body.family_id);
  if (devErr) throw devErr;
  const childIds = (devices ?? []).map((d) => d.child_user_id).filter(Boolean); // collect before the rows disappear
  const { error } = await admin.rpc("delete_family_data", { p_family_id: body.family_id }); // delete across every table
  if (error) throw error;
  for (const id of childIds) await admin.auth.admin.deleteUser(id); // remove the anonymous child logins
  if (body.close_account) await admin.auth.admin.deleteUser(user.id); // remove the parent's own login
  return json({ deleted: true });
});