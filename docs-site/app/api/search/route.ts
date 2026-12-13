import { source } from '@/lib/source';
import { createFromSource } from 'fumadocs-core/search/server';

export const revalidate = false;

export const { staticGET: GET } = createFromSource(source, {
  // Orama language codes; Chinese falls back to english tokenizer which is fine for stubs.
  localeMap: {
    en: 'english',
    zh: 'english',
  },
});
