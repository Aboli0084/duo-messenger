import type { AdminRole, AuthClaims } from './types';

function base64UrlToUint8Array(input: string): Uint8Array {
  const padded = input.replace(/-/g, '+').replace(/_/g, '/') + '='.repeat((4 - (input.length % 4)) % 4);
  const binary = atob(padded);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) {
    bytes[i] = binary.charCodeAt(i);
  }
  return bytes;
}

function uint8ArrayToBase64Url(bytes: Uint8Array): string {
  let binary = '';
  for (let i = 0; i < bytes.length; i++) {
    binary += String.fromCharCode(bytes[i]);
  }
  return btoa(binary).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

async function importHmacKey(secret: string): Promise<CryptoKey> {
  return crypto.subtle.importKey(
    'raw',
    new TextEncoder().encode(secret),
    { name: 'HMAC', hash: 'SHA-256' },
    false,
    ['sign', 'verify']
  );
}

export async function signJwt(claims: AuthClaims, secret: string): Promise<string> {
  const header = uint8ArrayToBase64Url(new TextEncoder().encode(JSON.stringify({ alg: 'HS256', typ: 'JWT' })));
  const payload = uint8ArrayToBase64Url(new TextEncoder().encode(JSON.stringify(claims)));
  const data = `${header}.${payload}`;
  const key = await importHmacKey(secret);
  const sig = await crypto.subtle.sign('HMAC', key, new TextEncoder().encode(data));
  return `${data}.${uint8ArrayToBase64Url(new Uint8Array(sig))}`;
}

export async function verifyJwt(token: string, secret: string): Promise<AuthClaims | null> {
  if (!secret || !token) return null;
  const parts = token.split('.');
  if (parts.length !== 3) return null;

  const [headerB64, payloadB64, sigB64] = parts;
  const key = await importHmacKey(secret);
  const sigBytes = base64UrlToUint8Array(sigB64);
  const dataBytes = new TextEncoder().encode(`${headerB64}.${payloadB64}`);

  const valid = await crypto.subtle.verify(
    'HMAC',
    key,
    sigBytes.buffer as ArrayBuffer,
    dataBytes.buffer as ArrayBuffer
  );
  if (!valid) return null;

  try {
    const payloadJson = new TextDecoder().decode(base64UrlToUint8Array(payloadB64));
    const claims = JSON.parse(payloadJson) as AuthClaims;
    const nowSec = Math.floor(Date.now() / 1000);
    if (typeof claims.exp !== 'number' || claims.exp < nowSec) return null;
    if (!claims.sub || typeof claims.sub !== 'string') return null;
    return claims;
  } catch {
    return null;
  }
}

export function extractBearer(request: Request): string | null {
  const auth = request.headers.get('Authorization') || '';
  if (!auth.startsWith('Bearer ')) return null;
  return auth.slice(7).trim() || null;
}

export function hasAdminRole(claims: AuthClaims | null, allowed: AdminRole[]): boolean {
  if (!claims || !claims.is_admin || !claims.role) return false;
  if (claims.role === 'owner') return true;
  return allowed.includes(claims.role);
}
