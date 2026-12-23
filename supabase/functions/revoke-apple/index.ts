// Cancels "Sign in with Apple" when someone deletes their Hanora account. Apple asks for this.
// The app sends a fresh Apple code; this function trades it for a token and revokes the token.
// Secrets needed: APPLE_TEAM_ID, APPLE_KEY_ID, APPLE_BUNDLE_ID, APPLE_PRIVATE_KEY (the whole .p8 file)

const env = (name: string) => {
  const v = Deno.env.get(name);
  if (!v) throw new Error(`secret ${name} is missing`);
  return v;
};
const b64url = (b: Uint8Array) =>
  btoa(String.fromCharCode(...b)).replaceAll("+", "-").replaceAll("/", "_").replaceAll("=", "");
const json = (o: unknown) => b64url(new TextEncoder().encode(JSON.stringify(o)));
const reply = (status: number, body: unknown) =>
  new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json" } });

/// The short-lived password Apple wants: a note signed with your private key.
async function clientSecret(): Promise<string> {
  const pem = env("APPLE_PRIVATE_KEY").replace(/-----[^-]+-----/g, "").replace(/\\n|\s/g, "");
  const key = await crypto.subtle.importKey(
    "pkcs8", Uint8Array.from(atob(pem), (c) => c.charCodeAt(0)),
    { name: "ECDSA", namedCurve: "P-256" }, false, ["sign"]);
  const now = Math.floor(Date.now() / 1000);
  const note = json({ alg: "ES256", kid: env("APPLE_KEY_ID") }) + "." + json({
    iss: env("APPLE_TEAM_ID"), iat: now, exp: now + 300,
    aud: "https://appleid.apple.com", sub: env("APPLE_BUNDLE_ID"),
  });
  const sign = await crypto.subtle.sign({ name: "ECDSA", hash: "SHA-256" }, key, new TextEncoder().encode(note));
  return `${note}.${b64url(new Uint8Array(sign))}`;
}

const apple = (path: string, form: Record<string, string>) =>
  fetch(`https://appleid.apple.com/auth/${path}`, {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams(form),
  });

Deno.serve(async (req: Request) => {
  try {
    if (req.method !== "POST") return reply(405, { error: "POST only" });
    // Only someone who is signed in to Hanora may use this.
    const who = await fetch(`${env("SUPABASE_URL")}/auth/v1/user`, {
      headers: { Authorization: req.headers.get("Authorization") ?? "", apikey: req.headers.get("apikey") ?? "" },
    });
    if (!who.ok) return reply(401, { error: "not signed in" });

    const { code } = await req.json().catch(() => ({}));
    if (typeof code !== "string" || !code || code.length > 2000) return reply(400, { error: "no code" });

    const login = { client_id: env("APPLE_BUNDLE_ID"), client_secret: await clientSecret() };
    const got = await apple("token", { ...login, code, grant_type: "authorization_code" });
    const tokens = await got.json().catch(() => ({}));
    if (!got.ok || !tokens.refresh_token) {
      console.error("Apple token:", got.status, tokens.error);
      return reply(502, { error: "apple refused the code" });
    }
    const gone = await apple("revoke", { ...login, token: tokens.refresh_token, token_type_hint: "refresh_token" });
    if (!gone.ok) {
      console.error("Apple revoke:", gone.status);
      return reply(502, { error: "apple did not revoke" });
    }
    return reply(200, { ok: true });
  } catch (e) {
    console.error(e);
    return reply(500, { error: "not set up" });
  }
});
