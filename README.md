# vo2match

Athlete matching app (Flutter + Supabase). Swipe to find your pace and people.

**Display name:** vo2match  
**Tagline:** FIND YOUR PACE. FIND YOUR PEOPLE.

## Phase 1–2 (this branch)

- Phone OTP auth (Supabase Auth)
- Profiles + Storage (max 5 photos)
- Onboarding: 18+, multi-select sport chip blocks, optional VO₂max + race, Cebu City
- Me screen; bottom nav **Discover · Matches · Me**
- Discover swipe deck with like/pass writes + empty state
- Seed: 20 Cebu athletes (10F / 10M)
- Sport chips are multi-select and **shown** on Discover cards and Me

## Setup

1. Copy `.env.example` → `.env` and fill:
   - `SUPABASE_URL`
   - `SUPABASE_ANON_KEY`
   - `DEMO_MODE=false` for real OTP
2. Apply SQL under `supabase/migrations/` (CLI `supabase db push` or SQL editor).
3. Enable **Phone** provider in Supabase Auth and configure an SMS provider (Twilio, MessageBird, etc.).
4. Run:

```bash
flutter pub get
flutter run
```

### Demo mode

If `DEMO_MODE=true` or Supabase keys are empty, the app runs against local Cebu seed data. Any phone + any 4+ digit code signs in. No invented secrets.

## Secrets you must provide

| Secret / config | Where |
|-----------------|--------|
| `SUPABASE_URL` | Project Settings → API |
| `SUPABASE_ANON_KEY` | Project Settings → API (public anon key) |
| Phone SMS provider (Twilio SID/token/from, etc.) | Supabase Auth → Phone / Providers |
| (Optional) Supabase service role | Only for admin/seed tooling — never ship in the app |

## Branding

Official heart logo: `assets/branding/vo2match-logo.webp` (cream splash).
