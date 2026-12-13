import { createGetUrl } from 'fumadocs-core/source';

export const appName = 'minibot';

// Production is served under /minibot/docs on liuyidi.me.
// Set NEXT_PUBLIC_BASE_PATH at build time; empty in local `pnpm dev`.
export const basePath = process.env.NEXT_PUBLIC_BASE_PATH ?? '';

/** Prefix a /public asset with the deployment base path. */
export function assetPath(path: string): string {
  return `${basePath}${path}`;
}

// basePath already includes `/minibot/docs`, so docs live at `/{lang}/...`
// (not `/{lang}/docs/...`) to avoid `/minibot/docs/zh/docs/...`.
export const docsRoute = '/';
export const docsImageRoute = '/og';
export const docsContentRoute = '/llms.mdx';

export const gitConfig = {
  user: 'liuyidi',
  repo: 'minibot',
  branch: 'main',
};

const getImageUrl = createGetUrl(docsImageRoute);

export function getPageImageUrl(page: { slugs: string[]; locale?: string }) {
  const segments = [...page.slugs, 'image.png'];

  return { segments, url: getImageUrl(segments, page.locale) };
}
