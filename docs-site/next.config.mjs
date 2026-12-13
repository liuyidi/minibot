import { createMDX } from 'fumadocs-mdx/next';

const withMDX = createMDX();

// Production (liuyidi.me) serves under /minibot/docs. Leave empty for local
// `pnpm dev` so the site is at http://localhost:3000/.
const basePath = process.env.NEXT_PUBLIC_BASE_PATH || '';

/** @type {import('next').NextConfig} */
const config = {
  output: 'export',
  reactStrictMode: true,
  trailingSlash: true,
  turbopack: {
    root: import.meta.dirname,
  },
  images: {
    unoptimized: true,
  },
  ...(basePath ? { basePath, assetPrefix: basePath } : {}),
};

export default withMDX(config);
