# Download releases

The WebUI reads a release manifest at runtime. Keep the WebUI separate from the
large install artifacts: upload versioned artifacts and the manifest to object
storage, then set `VITE_MINIBOT_RELEASES_URL` to the public manifest URL when
building the WebUI. The local `/releases.json` remains a safe development
fallback.

## Recommended hosting

Use object storage (Aliyun OSS or Tencent COS) behind CDN, for example
`downloads.liuyidi.me`:

```text
minibot/
  releases.json
  webui/                 # WebUI hashed assets (Publish WebUI → OSS/CDN)
    assets/
  android/…
  macos/…
```

WebUI production builds set
`VITE_ASSET_BASE=https://downloads.liuyidi.me/minibot/webui/<version>/`
so `index.html` on `bot.liuyidi.me` loads JS/CSS from the CDN. Assets are
uploaded **pre-gzipped** (`Content-Encoding: gzip`) because OSS itself does not
compress `application/javascript` by default. HTML/API/WebSocket stay on the
bot origin.

> **Important:** binding `downloads.liuyidi.me` as an OSS custom domain
> (`*.taihangcda.cn`) is **not** edge CDN. For real HIT / HTTP/2 see
> [downloads-cdn.md](./downloads-cdn.md). Verify with
> `scripts/verify-downloads-cdn.sh`.

KaTeX is pinned separately (only changes when the `katex` npm version changes):

```text
minibot/webui/vendor/katex/<katexVersion>/
  katex.min.css
  katex.mjs
  fonts/…
```

Publish WebUI sets `VITE_KATEX_VENDOR_BASE` to that URL and externalizes katex
from the app bundle. The HTML only injects an import map — stylesheet / JS are
loaded on demand when markdown with math is first rendered (not modulepreloaded).

Syntax highlighting is pinned the same way (keyed by `react-syntax-highlighter`
version; React is shared with the SPA via a window bridge):

```text
minibot/webui/vendor/syntax-highlight/<rshVersion>/
  syntax-highlight.js
  chunks/…
```

Publish WebUI sets `VITE_SYNTAX_VENDOR_BASE` so CodeBlock loads that entry
instead of re-bundling ~270 language grammars into each app release.
The `releases.json` served from OSS should contain absolute artifact URLs, for
example:

```json
{
  "macos": {
    "version": "1.0.20",
    "fileName": "minibot-1.0.20-minibot_1.0.20_arm64.dmg",
    "url": "https://downloads.liuyidi.me/minibot/macos/…"
  },
  "windows": { "version": "1.0.13", "url": "https://downloads.liuyidi.me/minibot/windows/…" },
  "linux": { "version": "1.0.13", "url": "https://downloads.liuyidi.me/minibot/linux/…" }
}
```

Set a platform's `url` to `null` until its public package is ready. The UI then
shows it as coming soon rather than exposing a broken download link.

## Automated desktop publishing (recommended)

Public desktop packages are the local-gateway app under `apps/desktop/`.

1. Merge the release commit to `main`, then run **Release** manually to create
   the shared `v<version>` tag.
2. Workflow **Publish Desktop** (`.github/workflows/publish-desktop.yml`)
   runs on that tag (or via manual `workflow_dispatch`), builds the installers,
   and publishes GitHub Release `desktop-v<version>`.
3. Workflow **Sync Desktop Release to OSS**
   (`.github/workflows/sync-oss-desktop.yml`) runs automatically after
   **Publish Desktop** completes, downloads the workflow artifacts or published
   release assets, and executes `scripts/sync-desktop-release-to-oss.sh` to
   upload installers and update `minibot/releases.json` on OSS.
4. `sync-oss-desktop` posts to Feishu after OSS sync completes.

Configure repository **Variables**: `OSS_BUCKET`, `OSS_REGION`, `OSS_ENDPOINT`,
`OSS_PUBLIC_BASE_URL` (optional `OSS_PREFIX`, `OSS_OBJECT_ACL`).

Configure repository **Secrets**: `OSS_ACCESS_KEY_ID`, `OSS_ACCESS_KEY_SECRET`
(RAM user with `oss:PutObject` on this bucket only), `FEISHU_RELEASE_WEBHOOK_URL`
(Feishu custom bot webhook used by both release notifications).

You can also re-run sync manually: Actions → Sync Desktop Release to OSS →
  provide tag `desktop-v…` (legacy `desktop-v2-v…` still accepted).

## Manual publishing

1. Install and configure [ossutil](https://help.aliyun.com/zh/oss/developer-reference/ossutil-overview/).
2. Copy `scripts/oss-release.env.example` to `scripts/oss-release.env`, fill in
   bucket / endpoint / public CDN URL. Do not commit secrets.
3. Export `OSS_ACCESS_KEY_ID` and `OSS_ACCESS_KEY_SECRET`, then:

```bash
cd /path/to/minibot
source scripts/oss-release.env
scripts/publish-oss-releases.sh --version 1.0.0-beta.1 \
  --macos /path/to/app.dmg \
  --windows /path/to/setup.exe \
  --linux /path/to/app.deb
```

Or sync from an already-published GitHub release:

```bash
scripts/sync-desktop-release-to-oss.sh --tag desktop-v1.0.15
```

## Release checklist

- macOS: prefer Apple Silicon `.dmg` (CI also builds Intel); both are uploaded
  (`url` + `intelUrl` in `releases.json`).
- Windows: NSIS `.exe` installer; Authenticode sign before treating as production.
- Linux: prefer `.deb` (AppImage / rpm also accepted by the sync script).
- Android: upload a **release APK** (`production-apk` EAS profile) with
  `scripts/publish-oss-releases.sh --android …`; the download page reads
  `releases.json` and can QR-code the APK URL.
- iOS: **cannot** sideload a production IPA from OSS the way Android does.
  Put App Store / TestFlight links in `ios.url` when listed; Ad Hoc QR only
  works on registered UDIDs. Leave `ios.url` null until then.
- Use immutable versioned filenames; keep `releases.json` Cache-Control: no-cache.

The QR code on the download page encodes the platform artifact URL from
`releases.json`. The public page lives at
`https://liuyidi.me/minibot/download/` (site module, no login). Legacy
`https://bot.liuyidi.me/#/download/` redirects there.
