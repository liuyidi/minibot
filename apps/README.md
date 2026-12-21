# apps/

Native / shell clients that talk to the same minibot Gateway (`docs/client-api.md`).

| App | Path | Status |
|-----|------|--------|
| **Desktop** | `apps/desktop/` | Tauri + local gateway sidecar (shipping) |
| **iOS** | `apps/ios/` | SwiftUI + `MinibotClient` SPM (MVP) |
| **Android** | `apps/android/` | Placeholder (Kotlin planned) |
| **HarmonyOS** | `apps/harmony/` | Placeholder (ArkTS planned) |

Contract: bootstrap + REST sessions + WS multiplex. Do not invent a second API per app.

```bash
# Desktop
cd apps/desktop && npm run dev

# iOS
python3 apps/ios/scripts/generate_xcode_project.py
open apps/ios/MinibotApp/MinibotApp.xcodeproj
```
