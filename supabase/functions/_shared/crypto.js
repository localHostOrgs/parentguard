const encoder = new TextEncoder(); // turns strings into bytes

// HMAC helper: signs `message` with `keyText` using the given hash algorithm.
async function hmac(algorithm, keyText, message) {
  const key = await crypto.subtle.importKey(
    "raw", encoder.encode(keyText), // the secret as bytes
    { name: "HMAC", hash: algorithm }, // e.g. SHA-256
    false, ["sign"], // key can only sign
  );
  return new Uint8Array(await crypto.subtle.sign("HMAC", key, encoder.encode(message))); // returns raw bytes
}

// Generates a random 8-digit code without modulo bias.
export function generatePairingCode() {
  const range = 100_000_000; // 8 digits
  const limit = Math.floor(0x100000000 / range) * range; // largest unbiased multiple
  const buf = new Uint32Array(1); // one random 32-bit number
  do {
    crypto.getRandomValues(buf); // fill with secure random bytes
  } while (buf[0] >= limit); // retry if it falls in the biased tail
  return String(buf[0] % range).padStart(8, "0"); // keep leading zeros
}

// Hashes a code with a secret pepper. Only this hash is ever stored.
export async function hashPairingCode(code) {
  const pepper = Deno.env.get("PAIRING_CODE_PEPPER"); // secret kept in function secrets
  if (!pepper) throw new Error("PAIRING_CODE_PEPPER is not set"); // fail loudly if missing
  const bytes = await hmac("SHA-256", pepper, code); // keyed hash, so a leaked table cannot be brute-forced
  return Array.from(bytes, (b) => b.toString(16).padStart(2, "0")).join(""); // bytes to hex string
}

// TURN REST-style password: base64(HMAC-SHA1(secret, username)).
export async function turnPassword(secret, username) {
  const bytes = await hmac("SHA-1", secret, username); // TURN servers expect SHA-1 here
  return btoa(String.fromCharCode(...bytes)); // bytes to base64
}

// Constant-time string comparison, used for the internal send-push check.
export function safeEqual(a, b) {
  if (a.length !== b.length) return false; // different lengths never match
  let diff = 0; // accumulates any difference
  for (let i = 0; i < a.length; i++) diff |= a.charCodeAt(i) ^ b.charCodeAt(i); // compare every character
  return diff === 0; // true only if all matched
}