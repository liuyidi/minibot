# minibot docs site

Fumadocs + Next.js static handbook for minibot.

- Local: `pnpm install && pnpm dev` → http://localhost:3000/zh/
- Production path: `https://liuyidi.me/minibot/docs/` (`NEXT_PUBLIC_BASE_PATH=/minibot/docs`)

```bash
pnpm install
pnpm dev
# static export for ECS:
NEXT_PUBLIC_BASE_PATH=/minibot/docs pnpm build:static
pnpm start   # serves ./out
```

Content lives in `content/docs/` (`page.mdx` = zh, `page.en.mdx` = en).
Engineering notes stay in the repo-root `docs/` folder; the VitePress portal stays in `site/`.
