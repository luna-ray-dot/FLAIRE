import * as express from 'express';
import { OpenAI } from 'openai';

import { braveSearch } from './search';
import { fetchAndExtract } from './fetchExtract';
import { verifyFirebaseIdToken } from './security';
import { checkRateLimit } from './rateLimit';
import { AnswerRequest, AnswerResponse, SearchResult } from './types';

type SourceOut = NonNullable<AnswerResponse['sources']>[number];

// OpenAI model used for synthesizing the final answer from fetched sources.
// Keep this centralized so it's easy to update consistently.
const BROWSE_SYNTHESIS_MODEL = 'gpt-5-mini';

function normalizeUrlForDedupe(raw: string): string {
  try {
    const u = new URL(raw);
    // Dedupe across common variant forms.
    u.hash = '';
    u.hostname = u.hostname.toLowerCase();
    if (u.protocol === 'http:') u.protocol = 'https:';
    return u.toString();
  } catch {
    return raw;
  }
}

function sanitizeInlineCitations(answer: string, allowedIds: Set<number>): string {
  if (!answer) return answer;
  // Match [1], [2], [1,2], [1, 2, 3]
  const pattern = /\[(\s*\d+(?:\s*,\s*\d+)*)\s*\]/g;
  return answer.replace(pattern, (full, inner: string) => {
    const nums = String(inner)
      .split(',')
      .map((s) => Number(String(s).trim()))
      .filter((n) => Number.isFinite(n) && n > 0);

    const kept = Array.from(new Set(nums)).filter((n) => allowedIds.has(n));
    if (kept.length === 0) return '';
    return `[${kept.join(',')}]`;
  });
}

function hasAnyValidCitation(answer: string, allowedIds: Set<number>): boolean {
  if (!answer) return false;
  const pattern = /\[(\s*\d+(?:\s*,\s*\d+)*)\s*\]/g;
  for (const m of answer.matchAll(pattern)) {
    const inner = m[1];
    const nums = String(inner)
      .split(',')
      .map((s) => Number(String(s).trim()))
      .filter((n) => Number.isFinite(n) && n > 0);
    if (nums.some((n) => allowedIds.has(n))) return true;
  }
  return false;
}

export function createBrowseRouter(openai: OpenAI): express.Router {
  const router = express.Router();

  async function handleFetch(req: express.Request, res: express.Response) {
    try {
      const uid = await verifyFirebaseIdToken(req.header('authorization'));
      if (!uid) return res.status(401).json({ error: 'unauthenticated' });

      const rate = await checkRateLimit(uid, 'fetch', { maxRequests: 20, windowMs: 60_000 });
      if (!rate.allowed) return res.status(429).json({ error: 'rate_limited', resetAt: rate.resetAt });

      const url = String((req.body?.url ?? req.query.url) || '').trim().slice(0, 2000);
      const maxCharsRaw = (req.body?.maxChars ?? req.query.maxChars) as any;
      const maxChars = Number(maxCharsRaw || 12_000);
      if (!url) return res.status(400).json({ error: 'url is required' });

      const page = await fetchAndExtract(url, Math.max(1000, Math.min(maxChars, 20_000)));
      return res.json({ page, rateLimitRemaining: rate.remaining });
    } catch (e: any) {
      const msg = typeof e?.message === 'string' ? e.message : 'internal';
      if (msg.includes('Blocked')) return res.status(400).json({ error: 'blocked_url' });
      if (msg.includes('Invalid URL')) return res.status(400).json({ error: 'invalid_url' });
      console.error('browse/fetch error', e);
      return res.status(500).json({ error: 'internal' });
    }
  }

  router.get('/health', (_req, res) => {
    res.status(200).json({ ok: true, service: 'browse', ts: new Date().toISOString() });
  });

  router.get('/search', async (req, res) => {
    try {
      const uid = await verifyFirebaseIdToken(req.header('authorization'));
      if (!uid) return res.status(401).json({ error: 'unauthenticated' });

      const rate = await checkRateLimit(uid, 'search', { maxRequests: 30, windowMs: 60_000 });
      if (!rate.allowed) return res.status(429).json({ error: 'rate_limited', resetAt: rate.resetAt });

  const q = String(req.query.q || '').trim().slice(0, 500);
      const count = Number(req.query.count || 5);
      if (!q) return res.status(400).json({ error: 'q is required' });

      const results = await braveSearch(q, Math.max(1, Math.min(count, 8)));
      return res.json({ results, rateLimitRemaining: rate.remaining });
    } catch (e) {
      const msg = typeof (e as any)?.message === 'string' ? (e as any).message : 'internal';
      if (msg.includes('Brave API key not configured')) {
        return res.status(503).json({ error: 'search_unavailable' });
      }
      console.error('browse/search error', e);
      return res.status(500).json({ error: 'internal' });
    }
  });

  // Support both GET (query string) and POST (JSON body) for client compatibility.
  router.get('/fetch', handleFetch);
  router.post('/fetch', handleFetch);

  router.post('/answer', async (req, res) => {
    try {
      const uid = await verifyFirebaseIdToken(req.header('authorization'));
      if (!uid) return res.status(401).json({ error: 'unauthenticated' });

      const rate = await checkRateLimit(uid, 'answer', { maxRequests: 12, windowMs: 60_000 });
      if (!rate.allowed) return res.status(429).json({ error: 'rate_limited', resetAt: rate.resetAt });

      const body = (req.body || {}) as AnswerRequest;
  const query = String(body.query || '').trim().slice(0, 800);
      if (!query) return res.status(400).json({ error: 'query is required' });

      const maxSources = Math.max(1, Math.min(body.maxSources ?? 5, 6));
      const maxCharsPerSource = Math.max(2000, Math.min(body.maxCharsPerSource ?? 10_000, 20_000));

      const rawResults: SearchResult[] = await braveSearch(query, maxSources);

      // Dedupe by normalized URL while preserving order.
      const dedupedResults: Array<{ id: number; r: SearchResult; key: string }> = [];
      const seen = new Set<string>();
      for (let i = 0; i < rawResults.length; i++) {
        const r = rawResults[i];
        const key = normalizeUrlForDedupe(r.url);
        if (!key || seen.has(key)) continue;
        seen.add(key);
        dedupedResults.push({ id: dedupedResults.length + 1, r, key });
        if (dedupedResults.length >= maxSources) break;
      }

      // Fetch extracts but keep stable ids tied to search-result ordering.
      const fetched = await Promise.all(
        dedupedResults.map(async ({ id, r }) => {
          try {
            const page = await fetchAndExtract(r.url, maxCharsPerSource);
            return { id, r, page };
          } catch {
            return { id, r, page: null as any };
          }
        })
      );

      const goodFetched = fetched.filter((x) => x.page && x.page.text) as Array<{
        id: number;
        r: SearchResult;
        page: NonNullable<(typeof fetched)[number]['page']>;
      }>;

      // Keep sources aligned to *stable ids*. Do not renumber after filtering.
      const sources: SourceOut[] = goodFetched.map(({ id, r, page }) => ({
        id,
        url: page.url || r.url,
        title: (page.title || r.title || undefined) as any,
        excerpt: page.excerpt || r.snippet,
      }));

      const stitched = goodFetched
        .map(({ id, page, r }) => {
          const title = (page.title || r.title) ? `TITLE: ${page.title || r.title}\n` : '';
          const snippet = r.snippet ? `SNIPPET: ${r.snippet}\n` : '';
          return `SOURCE [${id}]\nURL: ${page.url || r.url}\n${title}${snippet}CONTENT:\n${page.text}`;
        })
        .join('\n\n');

      const prompt = [
        'You are a factual web research assistant. Answer using ONLY the provided sources.',
        'Rules:',
        '- If info is missing, say you cannot find it in sources.',
        '- Cite claims with inline [n] markers matching source numbers.',
        '- Keep it concise but complete.',
        '',
        `QUESTION: ${query}`,
        '',
        stitched,
      ].join('\n');

      const completion = await openai.chat.completions.create({
  model: BROWSE_SYNTHESIS_MODEL,
        messages: [{ role: 'user', content: prompt }],
        temperature: 0.2,
        max_tokens: 700,
      });

  const rawAnswer = completion.choices[0]?.message?.content || '';

      const allowed = new Set<number>(sources.map((s) => s.id));
      let answer = sanitizeInlineCitations(rawAnswer, allowed).trim();

      // If we have sources but the model didn't cite anything, be explicit.
      if (sources.length > 0 && !hasAnyValidCitation(answer, allowed)) {
        answer = [
          'I found some sources, but they don\'t explicitly confirm the key claim(s) for your question.\n',
          'Here\'s what I can say from the available pages, and I\'ll include the sources so you can verify:',
          '',
          answer,
        ].join('\n').trim();
      }

      const out: AnswerResponse = {
        answer,
        sources,
        debug: {
          searchProvider: 'brave',
          fetchedPages: goodFetched.length,
        },
      };

      return res.json({ ...out, rateLimitRemaining: rate.remaining });
    } catch (e) {
      console.error('browse/answer error', e);
      return res.status(500).json({ error: 'internal' });
    }
  });

  return router;
}
