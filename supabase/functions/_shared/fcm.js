const encoder = new TextEncoder(); // string to bytes

// Base64url encoding, required by JWTs.
const b64url = (input) => {
  const bytes = typeof input === "string" ? encoder.encode(input) : input; // accept text or bytes
  return btoa(String.fromCharCode(...bytes)).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, ""); // base64 to base64url
};

let cached = { token: null, expiresAt: 0 }; // reuse the Google access token between calls

// Exchanges the Firebase service account for a short-lived Google access token.
async function getAccessToken(sa) {
  if (cached.token && Date.now() < cached.expiresAt - 60_000) return cached.token; // still valid for over a minute
  const now = Math.floor(Date.now() / 1000); // current time in seconds
  const header = b64url(JSON.stringify({ alg: "RS256", typ: "JWT" })); // JWT header
  const claims = b64url(JSON.stringify({
    iss: sa.client_email, // the service account
    scope: "https://www.googleapis.com/auth/firebase.messaging", // permission to send FCM messages
    aud: "https://oauth2.googleapis.com/token", // who the JWT is for
    iat: now, // issued at
    exp: now + 3600, // expires in one hour
  }));
  const pem = sa.private_key.replace(/-----(BEGIN|END) PRIVATE KEY-----/g, "").replace(/\s/g, ""); // strip PEM wrapper
  const der = Uint8Array.from(atob(pem), (c) => c.charCodeAt(0)); // base64 to bytes
  const key = await crypto.subtle.importKey(
    "pkcs8", der, { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" }, false, ["sign"], // RS256 signing key
  );
  const sig = new Uint8Array(await crypto.subtle.sign("RSASSA-PKCS1-v1_5", key, encoder.encode(`${header}.${claims}`))); // sign the JWT
  const res = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer", // JWT exchange flow
      assertion: `${header}.${claims}.${b64url(sig)}`, // the signed JWT
    }),
  });
  if (!res.ok) throw new Error(`FCM auth failed: ${res.status}`); // could not get a token
  const body = await res.json(); // contains access_token and expires_in
  cached = { token: body.access_token, expiresAt: Date.now() + body.expires_in * 1000 }; // remember it
  return cached.token;
}

// Sends one message to one device token. Returns { ok, invalid }.
export async function sendFcm(token, notification, data = {}) {
  const sa = JSON.parse(Deno.env.get("FCM_SERVICE_ACCOUNT_JSON")); // service account stored as a secret
  const accessToken = await getAccessToken(sa); // authorise with Google
  const res = await fetch(`https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`, {
    method: "POST",
    headers: { Authorization: `Bearer ${accessToken}`, "Content-Type": "application/json" },
    body: JSON.stringify({
      message: {
        token, // the target device
        notification, // { title, body }
        data, // extra key/value strings for the app
        android: { priority: "HIGH" }, // deliver promptly
      },
    }),
  });
  if (res.ok) return { ok: true, invalid: false }; // delivered to FCM
  const err = await res.json().catch(() => ({})); // read the error, if any
  const status = err?.error?.status; // e.g. "UNREGISTERED"
  return { ok: false, invalid: status === "UNREGISTERED" || status === "INVALID_ARGUMENT" }; // invalid means the token is dead
}