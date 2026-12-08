# iSubscribe

[简体中文](README.md) | English

**Local-First, Cross-Platform Subscription & Billing Tracker with Optional Self-Hosted NAS Sync**

> [!NOTE]
> **Phases 1–3 are feature-complete and actively refined!** Both the self-hosted server (Go + SQLite: delta sync, Bark/Webhook/SMTP notifications, read-only IMAP billing scanner) and the cross-platform client (Flutter for `ios` / `windows` / `macos`: offline-first by default, NAS & WebDAV sync, multi-tier stacked memberships, external YAML/JSON preset packs, iOS Home/Lock Screen widgets, AI receipt/text parsing, and Draft Inbox) ship with unit and end-to-end tests.

---

## Motivation

Video memberships, cloud storage, AI tools, lifetime software licenses, shared family plans, and domain renewals are scattered across Apple, Alipay, WeChat, Stripe, and individual vendor sites—most of which do not provide open subscription APIs.  
**iSubscribe** gives you a **minimal, privacy-first, local-first** ledger:

- **Zero-Friction Offline Start**: Works immediately out of the box with local SQLite storage and native notifications—no login, account creation, or server required.
- **Optional Lightweight NAS Sync**: Run a ~20 MB Go + SQLite Docker container on your NAS to enable two-way incremental sync across iPhone, Windows, and macOS over Tailscale, ZeroTier, WireGuard, or HTTPS.
- **Built for Privacy & Multi-Platform**: Features Apple-inspired Bento UI, light/dark themes, English/Chinese localization, WebDAV sync support, and App Store–ready permission configurations.

---

## UI Preview

| iOS Mobile (Light Bento Style) | Windows / macOS Desktop |
| :---: | :---: |
| ![iOS Mobile Preview](docs/assets/preview-ios-mobile.jpg) | ![Desktop Light Preview](docs/assets/preview-desktop-light.jpg) |

| Dark Mode (Preset Catalog, Analytics & Sync Settings) |
| :---: |
| ![Dark Mode Preview](docs/assets/preview-dark-mode.jpg) |

---

## Key Features

- **Comprehensive Billing Models**
  - Recurring subscriptions (`day` / `week` / `month` / `quarter` / `year` / custom every N cycles)
  - **Auto-renewal vs. manual-renewal** tracking plus highlighted **trial expiration alerts**
  - **Multi-tier stacked memberships**: track sequential membership tiers (e.g., SVIP / VIP queues) under the same service with combined expiration dates
  - **Introductory / promo price, renewal price & voucher deductions**: accurately track first-period discounts, standard renewal prices, and applied vouchers
  - **Family / Shared AA Splitting**: record total bill, total seats, and your actual share, track member repayments, and toggle between *"My Share"* and *"Total Price"*
  - **One-Time Buyouts & Multi-Year Plans**: automatically amortize daily and monthly equivalent costs
  - **Immutable Billing History (`billing_records`)**: snapshots each payment amount and exchange rate at billing time so future price or FX changes never rewrite past records
- **Multi-Currency & Exchange Rates**
  - Unified reporting in your base currency across CNY, USD, HKD, JPY, EUR, GBP, TRY, and more, complete with currency flag icons
  - Bundled offline fallback rates, periodic auto-refresh when online or connected to NAS, and manual rate overrides
- **Omnichannel Reminders & Calendar**
  - Native client-side local notifications (works offline on iOS, Windows, and macOS)
  - Standard RFC 5545 `.ics` calendar feed served by your NAS for native subscription in Apple Calendar, Outlook, etc.
  - Scheduled NAS push notifications via **Bark, Webhooks (Feishu, WeCom, Telegram, Discord, ntfy), and SMTP Email** (renewal alerts + 1st-of-month billing summary)
  - Native iOS Home Screen & Lock Screen WidgetKit widgets showing remaining monthly charges and upcoming renewals
- **Preset Catalog & Brand Icon Pipeline**
  - **85+ built-in service presets** grouped by company with bilingual and pinyin/alias fuzzy search
  - **External YAML/JSON preset packs & remote subscriptions**: integrates with the official community catalog [`iSubscribe-Presets`](https://github.com/chen3286822/iSubscribe-Presets) (**580+ companies / 700+ global & China services**) via jsDelivr CDN or GitHub Raw, with silent background refresh on launch
  - **Rich Brand Icons**: full-bleed squircle rendering, prioritized `apple-touch-icon` & favicon auto-fetch with local disk caching, plus custom image upload/camera capture with center-cropping
- **Smart Entry & Data Sovereignty**
  - **WebDAV sync** (Jianguoyun / Synology WebDAV / Nextcloud) for cross-device sync without running Docker
  - Lossless JSON backup/restore & CSV import/export
  - **AI screenshot & receipt text parsing** (DeepSeek / OpenAI / Gemini / local Ollama, plus offline local rule-based fallback) and **NAS read-only IMAP billing email scanner** with Draft Inbox confirmation
- **Privacy & Security**
  - Face ID / Touch ID / PIN local app lock and one-tap dashboard amount privacy masking
  - Multi-user NAS isolation with `ALLOW_REGISTRATION=false` to lock down registration for private personal use

---

## Architecture

```mermaid
flowchart TB
    subgraph Clients["Flutter Cross-Platform Client (iOS / Windows / macOS)"]
        UI["Adaptive Apple-Style UI<br/>Mobile Bottom Tabs / Desktop Rail · Bento Cards · EN/ZH"]
        Domain["Core Billing Engine<br/>Cycle Normalization · FX · AA Split · Amortization · Local Alerts"]
        LocalDB[("Local SQLite (Drift)<br/>Local-First · UUIDv4 PKs · Dirty/Tombstone Flags")]
        SyncEngine["Pluggable Sync Engine (SyncEngine)"]
        LocalOnly["LocalOnly Mode<br/>(Default Offline)"]
        NasAdapter["SelfHosted Adapter<br/>(Delta Push/Pull + JWT)"]
        WebDavAdapter["WebDAV Adapter<br/>(Jianguoyun / Synology / Nextcloud)"]

        UI --> Domain --> LocalDB
        LocalDB <--> SyncEngine
        SyncEngine --> LocalOnly
        SyncEngine --> NasAdapter
        SyncEngine --> WebDavAdapter
    end

    subgraph NAS["NAS Docker Server (Go + SQLite, ~15MB RAM)"]
        API["REST API (chi)<br/>Auth · Delta Sync · FX Rates · .ics · Notifiers · Drafts"]
        Jobs["Background Schedulers<br/>FX Refresh · Bark/Webhook/SMTP Push · Read-Only IMAP Scan"]
        ServerDB[("Server SQLite (WAL)<br/>Pure Go modernc.org/sqlite")]

        API <--> ServerDB
        Jobs <--> ServerDB
    end

    NasAdapter <== "Tailscale / ZeroTier / HTTPS<br/>JSON + JWT Bearer" ==> API
    CalApp["iPhone / Mac / Outlook Calendar"] -- "Subscribe /ics/{token}.ics" --> API
```

---

## Repository Structure

```text
iSubscribe/
├── README.md                   # Chinese README
├── README.en.md                # English README
├── LICENSE                     # GNU AGPL-3.0 License
├── PRIVACY.md                  # Privacy Policy & data flows
├── CONTRIBUTING.md             # Contributor guide & dual-licensing CLA
├── AGENTS.md                   # Contributor & AI coding agent guidelines
├── .gitignore
├── .gitattributes
├── deploy/                     # Build & deployment helper scripts
│   ├── build-win.cmd           # Windows one-click build script (with GUI)
│   ├── build-macos.sh          # macOS one-click build script (Release .app + zip)
│   ├── build-ios.sh            # macOS build script for iOS / unsigned IPA
│   └── scripts/                # PowerShell build GUI implementation
├── docs/
│   ├── ARCHITECTURE.md         # Data schema, delta sync protocol & REST API
│   ├── NAS_DEPLOY.md           # NAS Docker deployment, Tailscale & .ics guide
│   ├── BUILD_IOS.md            # macOS/iPhone build, signing & App Store checklist
│   ├── PRESET_TEMPLATES_GUIDE.md # External YAML/JSON preset pack specification
│   ├── ROADMAP.md              # Three-phase development roadmap
│   └── assets/                 # UI preview screenshots
├── server/                     # Go + SQLite NAS server
└── app/                        # Flutter client (iOS / Windows / macOS)
```

---

## Roadmap

| Phase | Deliverables | Status |
| :--- | :--- | :---: |
| **Phase 1: MVP Core** | Full data model, Go + SQLite server (auth, delta sync, FX, `.ics`, Docker), Flutter client (offline-first default, NAS sync, presets, billing engine, local notifications, JSON/CSV import/export, themes & EN/ZH i18n) | ✅ Completed |
| **Phase 2: Push & Ecosystem** | NAS push engine (Bark / Webhook / SMTP email), client WebDAV sync adapter, iOS Home & Lock Screen WidgetKit widgets | ✅ Completed |
| **Phase 3: Smart Semi-Auto Entry** | AI receipt screenshot/text extraction (OpenAI-compatible APIs + local rule fallback), read-only NAS IMAP scanner & Draft Inbox | ✅ Completed |
| **Ecosystem & Polish** | External YAML/JSON preset packs ([`iSubscribe-Presets`](https://github.com/chen3286822/iSubscribe-Presets) with 700+ services), multi-tier stacked memberships, promo/renewal pricing & vouchers, brand icon pipeline | ✅ Shipped & Ongoing |

---

## Quick Start

### 1. Deploy the NAS Server (`server/`)

```bash
cd server
docker compose up -d
```

Or run locally from source:

```bash
cd server
go test -v ./...
go run ./cmd/server
```

### 2. Run or Build the Flutter Client (`app/`)

```bash
cd app
flutter pub get
flutter gen-l10n
dart run build_runner build --delete-conflicting-outputs
flutter test
flutter run -d windows   # or -d macos / -d ios on macOS
```

You can also use the included build helpers:
- **Windows**: run `deploy\build-win.cmd`
- **macOS**: run `./deploy/build-macos.sh` (defaults to a Release `.app` and zip)
- **iOS**: run `./deploy/build-ios.sh` (supports `--no-codesign` for unsigned IPA packaging)

### 3. Subscribe to Official Extended Presets (`iSubscribe-Presets`)

In the app, open **Settings → Preset Catalog & Sources → Subscribe Remote URL** and paste:

```text
https://cdn.jsdelivr.net/gh/chen3286822/iSubscribe-Presets@main/dist/presets.yaml
```

---

## Documentation

- [Architecture & Sync Protocol (docs/ARCHITECTURE.md)](docs/ARCHITECTURE.md)
- [NAS Docker Deployment Guide (docs/NAS_DEPLOY.md)](docs/NAS_DEPLOY.md)
- [iOS Build & App Store Checklist (docs/BUILD_IOS.md)](docs/BUILD_IOS.md)
- [Preset Templates & Remote Subscription Guide (docs/PRESET_TEMPLATES_GUIDE.md)](docs/PRESET_TEMPLATES_GUIDE.md)
- [Official Community Preset Catalog (iSubscribe-Presets)](https://github.com/chen3286822/iSubscribe-Presets)
- [Three-Phase Roadmap (docs/ROADMAP.md)](docs/ROADMAP.md)
- [Privacy Policy (PRIVACY.md)](PRIVACY.md)
- [Contributing & Dual-License CLA (CONTRIBUTING.md)](CONTRIBUTING.md)
- [Contributor & Agent Guidelines (AGENTS.md)](AGENTS.md)

---

## License & Dual Licensing

- **Open-Source License**: This public repository is licensed under the **[GNU Affero General Public License v3.0 (AGPL-3.0)](LICENSE)**. Individuals and self-hosters may freely inspect, modify, and run it; any redistribution or networked derivative service must comply with AGPL-3.0 obligations.
- **Commercial Dual Licensing**: The copyright holder (`chen3286822`) retains the right to distribute the codebase—including alongside private commercial/Pro modules—under proprietary commercial terms (such as official Apple App Store releases). Submitting a PR constitutes agreement to the dual-licensing CLA in [CONTRIBUTING.md](CONTRIBUTING.md).
- **Privacy Policy**: [PRIVACY.md](PRIVACY.md)
- **Trademarks**: All rights to the `iSubscribe` name, icon, and brand assets are reserved by the copyright holder.

---

## Credits & Disclaimers

- **Exchange Rates**: Online FX rates are powered by [ExchangeRate-API](https://www.exchangerate-api.com) (Rates By Exchange Rate API).
- **Typography**: Bundled Latin/numeric font uses [Inter](https://rsms.me/inter/) under the SIL Open Font License 1.1.
- **Trademarks & Pricing Disclaimer**: All product names, logos, brands, and trademarks featured in built-in presets or [`iSubscribe-Presets`](https://github.com/chen3286822/iSubscribe-Presets) remain the property of their respective owners. iSubscribe is an independent open-source project and is not affiliated with, endorsed by, or sponsored by any listed service provider. Preset prices, billing cycles, and tiers are for reference only—always verify against official vendor pricing or your actual invoices.
