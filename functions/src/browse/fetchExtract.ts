import { JSDOM } from 'jsdom';
import { Readability } from '@mozilla/readability';
import { normalizeValidateAndResolveUrl } from './security';
import { PageExtract } from './types';

const CACHE_TTL_MS = 10 * 60_000;

type CacheItem = { at: number; value: PageExtract };
const pageCache = new Map<string, CacheItem>();

function cacheGet(key: string): PageExtract | null {
  const v = pageCache.get(key);
  if (!v) return null;
  if (Date.now() - v.at > CACHE_TTL_MS) {
    pageCache.delete(key);
    return null;
  }
  return v.value;
}

function cacheSet(key: string, value: PageExtract): void {
  pageCache.set(key, { at: Date.now(), value });
}

function stripWhitespace(text: string): string {
  return text
    .replace(/\r/g, '')
    .replace(/[\t\f\v]+/g, ' ')
    .replace(/\n{3,}/g, '\n\n')
    .replace(/[ ]{2,}/g, ' ')
    .trim();
}

export async function fetchAndExtract(urlRaw: string, maxChars: number): Promise<PageExtract> {
  const url = await normalizeValidateAndResolveUrl(urlRaw);
  const cacheKey = `${url.toString()}::${maxChars}`;
  const cached = cacheGet(cacheKey);
  if (cached) return cached;

  const controller = new AbortController();
  const t = setTimeout(() => controller.abort(), 12_000);

  try {
    const res = await fetch(url.toString(), {
      method: 'GET',
      redirect: 'follow',
      signal: controller.signal,
      headers: {
        'User-Agent': 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/123 Safari/537.36',
        'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
        'Accept-Language': 'en-US,en;q=0.9',
      },
    });

    if (!res.ok) {
      const txt = await res.text();
      throw new Error(`Fetch failed: ${res.status} ${txt.slice(0, 200)}`);
    }

    const contentType = res.headers.get('content-type') || '';
    if (!contentType.includes('text/html') && !contentType.includes('application/xhtml+xml')) {
      // Some pages may return text/plain but still useful.
    }

    const html = await res.text();
    const dom = new JSDOM(html, { url: url.toString() });

    // Readability tries to extract main article.
    const reader = new Readability(dom.window.document);
    const article = reader.parse();

    const title = article?.title || dom.window.document.title || undefined;

    const fallbackText = stripWhitespace(dom.window.document.body?.textContent || '');
    const extractedText = stripWhitespace(article?.textContent || '') || fallbackText;

    const text = extractedText.slice(0, Math.max(0, maxChars));
    const excerpt = text.slice(0, Math.min(280, text.length));

    const out: PageExtract = {
      url: url.toString(),
      title,
      text,
      excerpt,
      fetchedAt: new Date().toISOString(),
    };

    cacheSet(cacheKey, out);
    return out;
  } finally {
    clearTimeout(t);
  }
}
