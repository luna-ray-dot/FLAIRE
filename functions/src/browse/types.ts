export interface SearchResult {
  title: string;
  url: string;
  snippet?: string;
  source?: string;
}

export interface PageExtract {
  url: string;
  title?: string;
  text: string;
  excerpt?: string;
  fetchedAt: string;
}

export interface AnswerRequest {
  query: string;
  maxSources?: number;
  maxCharsPerSource?: number;
}

export interface AnswerResponse {
  answer: string;
  sources: Array<{
    id: number;
    title?: string;
    url: string;
    excerpt?: string;
  }>;
  debug?: {
    searchProvider: string;
    fetchedPages: number;
  };
}
