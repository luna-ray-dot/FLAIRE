import * as functions from 'firebase-functions';
import { SearchResult } from './types';

function braveApiKey(): string | undefined {
  return functions.config().brave?.api_key || process.env.BRAVE_API_KEY;
}

export async function braveSearch(query: string, count: number): Promise<SearchResult[]> {
  const key = braveApiKey();
  if (!key) {
    throw new Error('Brave API key not configured');
  }

  const url = new URL('https://api.search.brave.com/res/v1/web/search');
  url.searchParams.set('q', query);
  url.searchParams.set('count', String(Math.max(1, Math.min(count, 10))));

  const res = await fetch(url.toString(), {
    method: 'GET',
    headers: {
      'Accept': 'application/json',
      'X-Subscription-Token': key,
      'User-Agent': 'FlaireBrowseBot/1.0 (+https://flaire.app)',
    },
  });

  if (!res.ok) {
    const txt = await res.text();
    throw new Error(`Brave search failed: ${res.status} ${txt}`);
  }

  const json = (await res.json()) as any;
  const results = (json?.web?.results ?? []) as any[];

  return results
    .map((r) => ({
      title: String(r.title ?? ''),
      url: String(r.url ?? ''),
      snippet: r.description ? String(r.description) : undefined,
      source: 'brave',
    }))
    .filter((r) => r.title && r.url);
}
