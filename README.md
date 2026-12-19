# vo2match

Athlete matching app (Flutter + Supabase). Swipe to find your pace and people.

**Display name:** vo2match  
**Tagline:** FIND YOUR PACE. FIND YOUR PEOPLE.

## Phase 1–5

- Phone OTP auth (Supabase Auth)
- Profiles + Storage (max 5 photos; optional during onboarding for MVP)
- Onboarding: 18+, multi-select sport chip blocks, Discover show-me (women / men / everyone), optional photos / VO₂max + race, Cebu City
- **Me → Edit profile** (display name, bio, sports chips, photos, VO₂max, race, city, show_me) saved to Supabase
- Bottom nav **Discover · Matches · Me**
- Discover swipe deck filtered by show-me preference + like/pass writes + empty state
- **Phase 3 Match:** mutual-like detection, celebration UI, Matches list (newest first)
- **Phase 4 Chat:** thread per match, text send/receive via Supabase Realtime, persisted history, basic unread badges
- **Phase 5 Safety:** Block + Report (reason taxonomy) from chat / other profile; blocked users leave Discover + Matches; messaging refused both ways (DB trigger + client)
- Seed: **50 Cebu athletes (25F / 25M)** with varied sports; athletes **041–050** ship with mutual matches for Matches/chat demos
- Sport chips are multi-select (max 5) and **shown** on Discover cards and Me
- Stitch UI tokens: burnt-orange primary + teal secondary, Barlow Condensed / Lexend
- Profile **VO₂max** (not Telemetry) + optional easy pace + looking-for intent

## Setup

1. Copy the example env for local runs, then fill the blank key:
   ```bash
   cp .env.example .env
   ```
   - `SUPABASE_URL` is already set in `.env.example`
   - `SUPABASE_ANON_KEY` — leave blank in git; paste publishable `sb_publishable_…` **or** legacy anon JWT (`eyJ…`) into your local `.env` only
   - `DEMO_MODE=false` for real OTP
2. Apply schema + seed (pick one):
   - **Dashboard (no CLI token):** open SQL Editor, paste `supabase/manual_apply_all.sql`, Run.
   - **CLI:** `supabase login` → `supabase link --project-ref <ref>` → `supabase db push`
   Confirm Storage migration ran (`profile-photos` public bucket + upload policies). Without it, gallery picks can still work but uploads fail — onboarding allows **Skip**.
   **Phase 5 only (if earlier SQL already applied):** paste just `supabase/migrations/20241218000010_blocks_reports.sql` in the SQL Editor and Run.
   **Stitch UI / seed expand (after Phase 5):** paste `20241219000011_looking_for_easy_pace.sql` then `20241219000012_seed_cebu_athletes_40.sql`.
3. Auth → Providers → enable **Phone** (required even when using test numbers).
4. Optional local OTP without SMS: Auth → Phone → **Test Phone Numbers** — add an E.164 number + fixed code in the Dashboard. Keep those values in your gitignored `.env` comments or a private note; do not commit them. Test numbers bypass Twilio; production phones still need an SMS provider.
   - **Matches/chat demo:** after applying the matched-seed migration, add seed phone `+639170000041` (Eva Lim) as a test number and sign in — she already matches Felix, Hiro, and Grace (with a starter chat vs Felix). Other `+639170000042`…`050` phones work the same for their pairs. If you already use documented test phone `+639171234567`, re-run that migration once so it can wire Eva/Grace/Felix matches to that auth user.
5. Run:

```bash
flutter pub get
flutter run
```

### API keys

`supabase_flutter` initializes with `publishableKey`. Both formats work:

| Format | Example prefix | Notes |
|--------|----------------|-------|
| Publishable (preferred) | `sb_publishable_…` | Project Settings → API Keys |
| Legacy anon JWT | `eyJ…` | Same settings page; use if a tool rejects the new format |

Never put a `sb_secret_…` / `service_role` key in the Flutter app.

### Demo mode

If `DEMO_MODE=true` or Supabase keys are empty, the app runs against local Cebu seed data. Any phone + any 4+ digit code signs in. No invented secrets.

`TESTING_RESET_SWIPES=true` (debug builds only) shows Me → **Reset swiped people**. That control also appears in `DEMO_MODE`; it is never shown in release/profile builds.

## Secrets you must provide

| Secret / config | Where |
|-----------------|--------|
| `SUPABASE_URL` | Project Settings → API |
| `SUPABASE_ANON_KEY` | Project Settings → API Keys (publishable or legacy anon) |
| Phone provider enabled | Auth → Providers → Phone (must be on for OTP, including test numbers) |
| Optional test phone + fixed OTP | Auth → Phone → Test Phone Numbers (local/demo only; do not commit) |
| SMS provider (Twilio, etc.) | Auth → Phone — needed for real-device OTP; test numbers bypass SMS |
| (Optional) Supabase access token | Only for `supabase db push` / Management API — never ship in the app |
| (Optional) service role / secret key | Only for trusted admin tooling — never ship in the app |

## Branding

Official heart logo: `assets/branding/vo2match-logo.webp` (cream splash).
