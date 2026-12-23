// node supabase/tests/revoke-apple.test.mjs   Runs the function against a pretend Apple.
import assert from 'node:assert';
import { generateKeyPairSync, verify } from 'node:crypto';
const { privateKey, publicKey } = generateKeyPairSync('ec', { namedCurve: 'P-256' });
const env = { APPLE_TEAM_ID: 'TEAM', APPLE_KEY_ID: 'KEY', APPLE_BUNDLE_ID: 'com.x', SUPABASE_URL: 'https://db', APPLE_PRIVATE_KEY: privateKey.export({ type: 'pkcs8', format: 'pem' }) };
let run, calls, signedIn = true, appleOk = true;
globalThis.Deno = { env: { get: (k) => env[k] }, serve: (f) => { run = f; } };
globalThis.fetch = async (url, o) => {
  calls.push([url, o.body && Object.fromEntries(o.body)]);
  if (url.startsWith('https://db')) return new Response('{}', { status: signedIn ? 200 : 401 });
  if (url.endsWith('/token')) return appleOk ? Response.json({ refresh_token: 'R' }) : Response.json({ error: 'invalid_grant' }, { status: 400 });
  return new Response('', { status: 200 });
};
await import('../functions/revoke-apple/index.ts');
const go = (body) => { calls = []; return run(new Request('https://f', { method: 'POST', headers: { Authorization: 'Bearer t', apikey: 'k' }, body: JSON.stringify(body) })); };
assert.equal((await go({ code: 'C' })).status, 200);
assert.deepEqual(calls.map((c) => c[0]), ['https://db/auth/v1/user', 'https://appleid.apple.com/auth/token', 'https://appleid.apple.com/auth/revoke']);
assert.equal(calls[1][1].code, 'C'); assert.equal(calls[2][1].token, 'R');
const [h, p, s] = calls[1][1].client_secret.split('.');
assert(verify('sha256', Buffer.from(`${h}.${p}`), { key: publicKey, dsaEncoding: 'ieee-p1363' }, Buffer.from(s, 'base64url')), 'signature');
const claims = JSON.parse(Buffer.from(p, 'base64url')); assert.equal(claims.iss, 'TEAM'); assert.equal(claims.sub, 'com.x'); assert.equal(claims.aud, 'https://appleid.apple.com');
assert.equal((await go({})).status, 400);
appleOk = false; assert.equal((await go({ code: 'C' })).status, 502); appleOk = true;
signedIn = false; assert.equal((await go({ code: 'C' })).status, 401); assert.equal(calls.length, 1); signedIn = true;
env.APPLE_PRIVATE_KEY = env.APPLE_PRIVATE_KEY.replaceAll('\n', '\\n'); assert.equal((await go({ code: 'C' })).status, 200, 'key pasted on one line');
delete env.APPLE_KEY_ID; assert.equal((await go({ code: 'C' })).status, 500);
console.log('revoke-apple: all checks passed');
