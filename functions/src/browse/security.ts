import * as admin from 'firebase-admin';
import { promises as dns } from 'node:dns';

export function isPrivateIp(hostname: string): boolean {
  // Block obvious localhost names.
  const lowered = hostname.toLowerCase();
  if (lowered === 'localhost' || lowered.endsWith('.localhost')) return true;
  if (lowered === '0.0.0.0') return true;
  if (lowered === '::1') return true;
  if (lowered.endsWith('.local')) return true;

  // Very small IPv6 handling: block loopback + unique local + link-local.
  if (lowered.includes(':')) {
    if (lowered === '::1') return true;
    if (lowered.startsWith('fc') || lowered.startsWith('fd')) return true; // unique local
    if (lowered.startsWith('fe80')) return true; // link-local
    return false;
  }

  // Basic IPv4 checks.
  const m = hostname.match(/^\d{1,3}(?:\.\d{1,3}){3}$/);
  if (!m) return false;

  const parts = hostname.split('.').map((p) => Number(p));
  if (parts.some((p) => Number.isNaN(p) || p < 0 || p > 255)) return true;

  const [a, b] = parts;

  // 10.0.0.0/8
  if (a === 10) return true;
  // 127.0.0.0/8
  if (a === 127) return true;
  // 169.254.0.0/16
  if (a === 169 && b === 254) return true;
  // 172.16.0.0/12
  if (a === 172 && b >= 16 && b <= 31) return true;
  // 192.168.0.0/16
  if (a === 192 && b === 168) return true;

  return false;
}

export function normalizeAndValidateUrl(rawUrl: string): URL {
  let url: URL;
  try {
    url = new URL(rawUrl);
  } catch {
    throw new Error('Invalid URL');
  }

  if (url.protocol !== 'http:' && url.protocol !== 'https:') {
    throw new Error('Only http/https URLs are allowed');
  }

  if (isPrivateIp(url.hostname)) {
    throw new Error('Blocked host');
  }

  // Avoid credentials in URL.
  if (url.username || url.password) {
    throw new Error('Blocked URL credentials');
  }

  return url;
}

function isProbablyIpLiteral(hostname: string): boolean {
  const lowered = hostname.toLowerCase();
  if (lowered.includes(':')) return true; // IPv6 literal (very rough)
  return /^\d{1,3}(?:\.\d{1,3}){3}$/.test(lowered);
}

async function resolvesToPrivateIp(hostname: string): Promise<boolean> {
  // If it's already an IP literal, our existing checks are enough.
  if (isProbablyIpLiteral(hostname)) return isPrivateIp(hostname);

  try {
    // Resolve BOTH A and AAAA records.
    const [v4, v6] = await Promise.all([
      dns.resolve4(hostname).catch(() => [] as string[]),
      dns.resolve6(hostname).catch(() => [] as string[]),
    ]);

    const all = [...v4, ...v6];
    if (all.length === 0) {
      // DNS couldn't resolve; treat as invalid (safer than allowing).
      return true;
    }

    return all.some((ip) => isPrivateIp(ip));
  } catch {
    return true;
  }
}

export async function normalizeValidateAndResolveUrl(rawUrl: string): Promise<URL> {
  const url = normalizeAndValidateUrl(rawUrl);
  if (await resolvesToPrivateIp(url.hostname)) {
    throw new Error('Blocked host');
  }
  return url;
}

export async function verifyFirebaseIdToken(authHeader?: string): Promise<string | null> {
  if (!authHeader) return null;

  const match = authHeader.match(/^Bearer\s+(.+)$/i);
  if (!match) return null;

  const token = match[1];
  try {
    const decoded = await admin.auth().verifyIdToken(token);
    return decoded.uid;
  } catch {
    return null;
  }
}
