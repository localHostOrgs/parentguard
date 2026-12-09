// Headers so browsers and test tools can call the functions (mobile apps ignore them).
export const corsHeaders = {
  "Access-Control-Allow-Origin": "*", // auth is by token, not by origin
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type", // headers the Supabase client sends
};

// An error we throw on purpose, carrying the HTTP status to return.
export class HttpError extends Error {
  constructor(status, code, message) {
    super(message ?? code); // the Error message defaults to the short code
    this.status = status; // e.g. 403
    this.code = code; // machine-readable code, e.g. "parents_only"
  }
}

// Builds a JSON response with CORS headers.
export function json(body, status = 200) {
  return new Response(JSON.stringify(body), { // body must be a string
    status, // HTTP status code
    headers: { ...corsHeaders, "Content-Type": "application/json" }, // tell the client it is JSON
  });
}

// Wraps a handler with the boilerplate every function needs.
export function serve(handler) {
  Deno.serve(async (req) => { // Deno.serve starts the HTTP server for this function
    if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders }); // CORS preflight
    try {
      if (req.method !== "POST") throw new HttpError(405, "method_not_allowed"); // all our functions use POST
      return await handler(req); // run the real function
    } catch (err) {
      if (err instanceof HttpError) return json({ error: err.code }, err.status); // expected error
      if (err?.name === "ZodError") return json({ error: "invalid_request", details: err.flatten().fieldErrors }, 400); // bad body
      console.error("Unhandled error:", err); // log unexpected errors server-side only
      return json({ error: "internal_error" }, 500); // never leak internals to the caller
    }
  });
}

// Reads the JSON body and validates it with a Zod schema (required before any other processing).
export async function parseBody(req, schema) {
  let raw; // the unvalidated body
  try {
    raw = await req.json(); // parse the JSON text
  } catch {
    throw new HttpError(400, "invalid_json"); // body was not valid JSON
  }
  return schema.parse(raw); // throws ZodError if it does not match the schema
}