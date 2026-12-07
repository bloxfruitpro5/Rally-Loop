# RallyLoop Phased Build Plan

Starting point: blank Flutter counter in [`app/lib/main.dart`](app/lib/main.dart). Target platforms: iOS/Android primary, web for UI testing. Backend: local Flask + MediaPipe first, AWS later. Auth: Firebase email/password. Coach: scripted in Alpha/Beta, OpenAI in Golden.

## Todos

- [x] Theme, shell nav, shared widgets, mock models/data
- [x] Build Home/Dashboard page from mockup
- [x] Build Train choose / record / side-by-side pages
- [x] Build Session Recap and Coach Chat (scripted)
- [x] Build Community, Challenges, and Me stub pages
- [ ] Firebase setup, email/password auth, user docs
- [ ] Local Flask /analyze with MediaPipe + AnalysisApi
- [ ] Real recording, Storage upload, Firestore sessions/swings
- [ ] Live community feed, AI reply summaries, question leaderboard, challenges
- [ ] OpenAI /coach endpoint, polish, AWS deploy + live URL

## Architecture

```mermaid
flowchart LR
  subgraph flutter [Flutter App]
    UI[Screens]
    Repo[Repositories]
    UI --> Repo
  end
  subgraph firebase [Firebase]
    Auth[Email Auth]
    FS[Firestore]
    Storage[Storage clips]
  end
  subgraph server [Flask Server]
    API["/analyze /coach"]
    MP[MediaPipe Pose]
    OAI[OpenAI Golden]
    API --> MP
    API --> OAI
  end
  Repo --> Auth
  Repo --> FS
  Repo --> Storage
  Repo -->|"http local then AWS"| API
```

**Repo layout (new):**
- [`app/lib/`](app/lib/) — Flutter app (`theme/`, `models/`, `data/`, `widgets/`, `screens/`, `services/`)
- `server/` — Flask + MediaPipe (created in Beta)

**Defaults locked in:** Provider for state, email/password Auth, mock Coach until Golden OpenAI, analysis server URL via `--dart-define=API_BASE_URL=http://localhost:5000`.

---

## Phase 1 — Alpha (UI + mock data)

Goal: navigable dark-theme demo that matches the mockups. No Firebase, camera, or Flask yet.

### 1.1 Foundation
- Rename app to RallyLoop in [`app/pubspec.yaml`](app/pubspec.yaml); add `provider`, `google_fonts`, `material_ui` (Flutter 3.50). Recap chart is a custom painter.
- Theme tokens from mockups: bg `#0D1117`, card `#1F2937`, accent `#C6FF00`, danger/warning reds/yellows; dark `ThemeData` + shared widgets (`AppCard`, `NeonButton`, `PillBadge`, `ScoreRing`, `ProgressBar`).
- Replace counter with `MainShell` + 5-tab bottom nav: Home, Train, Coach, Community, Me.
- Seed `MockData` models: user “Maya”, technique scores, strokes, swings, session recap, coach messages, community posts, challenges/leaderboard.
- **Done:** migrated off deprecated `package:flutter/material.dart` to `package:material_ui`; custom `ScoreRing` (no legacy percent_indicator).

### 1.2 Pages (one small step each)
Build screens against mock data in this order so each PR/step is reviewable on web:

1. **Home / Dashboard** — DONE: greeting + streak, technique score ring + stroke bars, pick-up card, weekly challenge, start CTA, recent swings.
2. **Train Step 1 — Choose stroke** — DONE: 2×2 grid with SELECTED state, PoseFrame reference + phase chips, record CTA.
3. **Train Step 2 — Record** — DONE: capture frame, skeleton overlay, timer, keypoint banner, record/speed/flip controls.
4. **Train Step 3 — Side-by-side** — DONE: REFERENCE vs YOU, phase scrubber, metrics, deviation card, Next swing / Ask Coach.
5. **Session Recap** — DONE: stats, Priority 1 fix + drill, match-score chart, Share / Ask Coach; wired after compare via Finish session.
6. **Coach Chat** — DONE: stroke chip, grounded bubbles, suggestion chips, composer with scripted replies.
7. **Community feed** — DONE: filters, post cards with pose preview + AI summary, likes/replies, Give feedback.
8. **Challenges** — DONE: active challenge + progress, team leaderboard, milestone circles; toggled from Community.
9. **Me (profile stub)** — DONE: editable profile (name/age/doubles/photo), training stats, question leaderboard, milestones.

Wire flows: Home CTA → Train wizard → Recap → Ask Coach; Community ↔ Challenges via back button; Home challenge / Me links into Challenges.

**Post-1.2 polish:** session swing lineup on Home + side-by-side; deep-link back buttons; Edit Profile screen.

**Alpha exit:** full UI on web/device with mock data only. **Alpha 1.2 complete.**

---

## Phase 2 — Beta (auth, Firestore, real capture + pose)

Goal: real accounts, persisted sessions, record a swing, get analysis from local Flask/MediaPipe.

### 2.1 Firebase
- Add `firebase_core`, `firebase_auth`, `cloud_firestore`, `firebase_storage`; configure iOS/Android/web.
- Auth screens: login + register (email/password); gate `MainShell` behind auth; create `users/{uid}` on signup.
- Firestore collections (minimal):
  - `users` — profile, streak, questionPoints
  - `sessions` — swings[], avgMatch, best, priorityFix
  - `swings` — stroke, match%, keypoints summary, metrics, videoUrl
  - `challenges` / `challengeProgress` — seed one weekly challenge

### 2.2 Local analysis server
- Create `server/` with Flask: `POST /analyze` accepts video + stroke type; MediaPipe Pose on frames; compare to bundled reference keypoints; return match %, joint deltas, largest deviation, overlay keypoints JSON.
- `GET /health`; CORS for Flutter web; `requirements.txt` + short run README.
- Flutter `AnalysisApi` pointing at `API_BASE_URL` (localhost for now).

### 2.3 Capture + Train flow (real)
- `camera` + `video_player` (mobile); web keeps file-picker/mock path for testing.
- Record attempt → upload to Storage → call `/analyze` → show Side-by-side with real metrics → write swing/session to Firestore.
- Home/Recap read live user data when present; fall back to empty states.

### 2.4 Coach (still scripted)
- Persist chat threads in Firestore; replies stay rule-based from latest session metrics (no OpenAI yet).

**Beta exit:** sign up/in, record (mobile), analyze via local Flask, see results + recap from Firestore.

---

## Phase 3 — Golden (full product)

Goal: all mockup features live; deploy server; OpenAI Coach.

### 3.1 Community + questions leaderboard
- Post clip to feed; teammate replies; server/app produces AI summary of replies.
- Asking Coach/community questions increments `questionPoints`; Community/Me leaderboard for most questions asked.

### 3.2 Weekly Challenges
- Track challenge progress from real swing/serve metrics; live leaderboard; unlock milestone badges.

### 3.3 OpenAI Coach
- Flask `POST /coach` with session/swing context + user message; stream or return grounded answer; Flutter switches Coach from scripted → API.
- Keep scripted fallback if key missing.

### 3.4 Polish + deploy
- Slow-mo overlays, scrub sync polish, empty/error states, permissions copy.
- Deploy Flask to AWS (EC2/ECS); switch app to live `API_BASE_URL`; security rules for Auth/Firestore/Storage.

**Golden exit:** end-to-end RallyLoop matching mockups with live analysis, community, challenges, and OpenAI Coach.

---

## Implementation order (small iterative chunks)

Work Alpha 1.1 → each page in 1.2 → Beta Firebase → Flask → capture → Golden features. Prefer web for UI; use iOS/Android when camera is required. Do not deploy AWS until Golden 3.4.
