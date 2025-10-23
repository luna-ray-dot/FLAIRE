# FLAIRE – Complete Product & System Documentation (Buyer Edition)

Version: 1.0.0  
Last Updated: October 21, 2025  
Audience: Investors, acquirers, technical diligence, and product teams

---

## Table of Contents
- Executive Summary
- Product Overview and Vision
- System Architecture (Frontend, Backend, Data)
- Authentication Suite (Email/Password, Google, Apple, 2FA, Sessions)
- Notification System (Types, Triggers, Deep Links, Status)
- Core Features (AI Tutor, Study Sessions, Flashcards, Documents, Calendar)
- Advanced Features (CEAT, Voice Chat, Battles, Groups, Gamification, Analytics)
- Subscriptions & Monetization
- Algorithms & Intelligence (SR/SM-2, Adaptive Difficulty, CEAT, Matchmaking)
- Data Model & Firestore Collections
- Security & Compliance
- User Journeys (Onboarding → Power User)
- Operations: Logging, Monitoring, Error Handling
- Technology Stack & Dependencies
- Roadmap and Risks
- Appendices (Cross-links to in-repo docs)

---

## Executive Summary
FLAIRE is a production-grade, AI-powered learning platform combining an adaptive tutor (CEAT), voice chat, document analysis to flashcards, study groups, competitive battles, and rich analytics. The app runs on Flutter (iOS/Android) with Firebase (Auth, Firestore, Storage, FCM, Analytics, Crashlytics) and OpenAI integrations. It ships with a complete subscription stack (Stripe + Flutterwave), 650+ achievements, and 30+ notification types. The codebase is heavily documented in this repository and is investor-ready.

Key strengths:
- Enterprise-grade auth with 2FA, Apple/Google sign-in, robust session tracking
- CEAT (Cognitive-Emotional Adaptive Tutor) for real-time pedagogy adaptation
- Voice-first AI tutoring (Whisper STT + OpenAI TTS) and free local voice mode
- Document pipeline from upload → AI analysis → preview → batch-save flashcards
- Competitive and collaborative features (PvP Battles, Groups, Study Sessions)
- Detailed analytics, trends, and insights; export-ready architecture
- Dual payments and trial model with complete subscription lifecycle

---

## Product Overview and Vision
Mission: Deliver the most intelligent, emotionally-aware study companion that personalizes learning and drives measurable outcomes. 
Primary users: Students (K-12, college), professional learners; Secondary: educators and institutions.

Outcomes we optimize:
- Retention (SM-2 spaced repetition, memory graph)
- Engagement (streaks, challenges, groups, battles)
- Mastery (adaptive difficulty, CEAT pedagogy engine)
- Efficiency (document → flashcards, AI tutor, voice hands-free)

---

## System Architecture
- Frontend: Flutter 3.24+/Dart 3.5+, Provider/BLoC; design system with 50+ widgets; fl_chart, lottie, shimmer
- Backend: Firebase (Auth, Firestore, Storage, Functions, Messaging, Analytics, Crashlytics)
- AI: OpenAI GPT-4/3.5, DALL·E, Whisper; optional free/local voice stack
- Payments: Stripe (global) + Flutterwave (Africa)

High-level data flow examples:
- Auth: UI → AuthProvider → AuthService → Firebase Auth → Firestore user doc → Providers
- AI Chat: UI → ChatProvider → AIService → OpenAI → Firestore history → UI
- Study: UI → StudySessionService → Firestore → CEAT monitoring → XP/Achievements

---

## Authentication Suite
References: `COMPLETE_APP_DOCUMENTATION_PART1.md`, `APPLE_SIGNIN_2FA_IMPLEMENTATION.md`

Features:
- Email/password signup/login with validators and remember-me
- Google Sign-In v7, Apple Sign-In (nonce, first-login name handling)
- Two-Factor Authentication (TOTP with QR), 10 backup codes, hashed storage
- Password reset, anonymous sign-in (optional), session tracking (device/IP/location)
- Security events logged; Firestore rules guarding user_2fa and users

Data touchpoints:
- Firestore: users, user_sessions, security_events, user_2fa
- Crashlytics and Analytics context set on login

User flows:
- Signup: client validate → Firebase create → Firestore profile → analytics → onboarding
- Login: auth → 2FA check → verification screen if enabled → dashboard
- Social: Google/Apple OAuth → Firestore upsert → lastLoginAt → 2FA respected

---

## Notification System
Reference: `NOTIFICATION_SYSTEM_COMPREHENSIVE_AUDIT.md`

Status: Infra complete; 30+ types defined; deep linking fully mapped; wiring in feature services partially pending (prioritized list documented). Channels: messages, study, social, system, default. Push via FCM + local notifications; quiet hours, batching, priorities, badges.

Key types (selection):
- Messages: groupMessage, directMessage, mentions
- Study: studySessionStarting, studySessionReminder, flashcardDue, quizAvailable
- Social: friendRequest, achievementUnlocked, levelUp, leaderboardUpdate
- Content/AI: documentShared, eventCreated/eventReminder, aiTutorReady, aiInsight

Each notification deep-links to its screen; settings provide per-type toggles, sounds, quiet hours.

---

## Core Features
1) AI Tutor & Chat
- Organized AI Chat screen with tabs (Chat, Voice, Create, YouTube, Tools)
- Cost optimization routes simple queries to GPT-3.5; caching and batching
- History saved to Firestore; share/export planned

2) Study Sessions
- Timed or free-form sessions; CEAT monitors load; stats update XP and achievements
- Calendar/timetable integration for reminders (wiring pending per audit)

3) Flashcards
- SM-2 spaced repetition metadata (nextReviewDate, easeFactor, reviewCount)
- Decks by subject/topic; due reminders; progress analytics

4) Documents → Flashcards
Reference: `PHASE_3_DOCUMENT_PREVIEW_COMPLETE.md`
- Upload PDF/DOCX/TXT/Images → OCR/parse → AI analysis → generate flashcards
- Preview screen with edit/delete/batch-save; links to subject/document

5) Calendar/Timetable
- Study events, reminders, streak helpers; AI suggestions in timetable (Phase 10 docs)

---

## Advanced Features
1) CEAT – Cognitive-Emotional Adaptive Tutor
References: `CEAT_IMPLEMENTATION_PLAN.md`, `CEAT_IMPLEMENTATION_PROGRESS.md`, `CEAT_DASHBOARD_UI_COMPLETE.md`
- Emotion detection (text/voice/performance), cognitive load monitor
- Pedagogy adapter (complexity, tone, approach, examples, visual aids)
- Memory graph (Ebbinghaus + SM-2), motivation profiles, encouragement
- Dashboard: emotional state, cognitive gauge, memory calendar, adaptation timeline

2) Voice Chat
References: `VOICE_CHAT_INTEGRATION_GUIDE.md`, `CHATGPT_VOICE_INTEGRATION_COMPLETE.md`
- Whisper STT → GPT-4 → TTS; animated waveform UI; modal sheet; transcripts
- Free local voice option via speech_to_text + flutter_tts

3) Battles (PvP)
Reference: `BATTLE_SYSTEM_IMPLEMENTATION_COMPLETE.md`
- Dual modes: Turn-Based (default/spec-compliant) and Simultaneous (speed battle)
- Turn order shuffle, timeouts, advancement; ELO-style scoring planned

4) Groups & Collaboration
Reference: `PHASE_9_GROUPS_ENHANCEMENT_MILESTONE.md`
- WhatsApp-like chat, flashcard sharing, synchronized study sessions
- Member management (roles, invite codes), leaderboards, real-time updates

5) Gamification & Achievements
- 650+ achievements, streaks, leaderboards, rarity tiers; level-up notifications

6) Analytics
Reference: `PHASE_11_ANALYTICS_ENHANCEMENT_COMPLETE.md`
- Overview/Time/Subjects/Performance/Insights tabs; gradient typography; charts
- Insights and recommendations; export hooks ready

---

## Subscriptions & Monetization
Reference: `SUBSCRIPTION_SYSTEM_COMPLETE.md`
- Plans: 1M/3M/6M/1Y with discounts + 7-day trial
- Providers: Stripe (global), Flutterwave (Africa) with webhooks and verification
- Firestore: subscriptions, payment_transactions; management service handles lifecycle, upgrades/downgrades, proration, grace periods
- Analytics: conversion, churn, ARPU, MRR events outlined

---

## Algorithms & Intelligence
- Spaced Repetition (SM-2): mastery/ease factor, nextReviewDate scheduling
- Adaptive Difficulty: performance-driven question selection
- CEAT: emotion/cognitive inference → pedagogy style → adaptive prompts
- Battle Matchmaking: ELO framework (spec), fair distribution
- Recommendation loops: weak-area detection, time-based trends, goal tracking

---

## Data Model & Firestore Collections (selected)
- users/{userId}: profile, preferences, subscription, stats, twoFactorAuth
- user_sessions/{sessionId}: device, IP, location, lastActive, isActive
- flashcards/{id}: subjectId, documentId, front/back, topic, difficulty, SR fields
- study_sessions/{id}: subject, duration, responses
- ai_chats/{id}: messages, model, createdAt
- notifications/{userId}/{id}: type, title, body, read, timestamp
- battles/{id}: mode, participants, questions, scores, status, turn fields
- groups/{id}: members, adminIds, messages
- memory_graph/{userId_conceptId}: mastery, forgettingCurve, nextReviewDate
- ceat_adaptations/, emotion_history/, cognitive_sessions/
- subscriptions/{userId}/…, payment_transactions/{id}

Security highlights: per-user document rules; user_2fa locked to owner; transactions immutable; webhook verification server-side.

---

## Security & Compliance
- 2FA TOTP with hashed backup codes; password required for disable/regenerate
- OAuth (Google/Apple) with nonce, first login name capture
- Firestore security rules for users, user_2fa, subscriptions, transactions
- Crashlytics/Analytics PII minimization; config via env/console
- Secrets: keys via env/secure storage; never in client source control

---

## User Journeys
1) Onboarding → First Study
- Sign up → optional 2FA → choose subjects → AI tutor intro → start first session
- Notifications request → study streak nudges → first flashcards generated

2) Document to Deck in Minutes
- Upload PDF → processing → preview/edit cards → batch-save → due reminders

3) Social Learning and Competition
- Join group via code → share deck → synchronized study → start battle → leaderboard

4) Voice-First Tutoring
- Open AI Assistant → voice modal → ask → hear answer → transcript saved

5) Adaptive Mastery
- CEAT detects confusion/fatigue → simplifies tone/steps → suggests break → memory review calendar guides retention

---

## How It Works – End-to-End Walkthrough (experiential)

This section reads like you’re using the app. It explains each feature’s UI actions, the data flow behind the scenes, and how personalization happens.

### 1) Account Creation & Login
- Create account: enter name, email, password → client validators ensure strength/format → Firebase Auth creates user → Firestore profile seeded with defaults (preferences, statistics, free tier).
- Social sign-in: Google or Apple; Apple uses secure nonce and captures name only on first sign-in; we create/merge the user profile accordingly.
- 2FA (optional but recommended): enable in Settings → scan QR in authenticator app → verify code → app stores only hashed backup codes; at next login you’ll enter TOTP after password.
- Sessions: on successful login, device/session doc is created (device type/name, IP, location) for security management.

What you see: polished login/signup screens with password helpers, social buttons, and optional 2FA prompt. If 2FA is enabled, a 6-digit code screen appears after password.

### 2) Onboarding Questions → AI Personalization (CEAT warm start)
- Flow: After first login, you answer short onboarding questions (subjects, goals, exams, preferred study times, learning style hints, confidence levels).
- Data flow: responses saved to Firestore and sent to CEAT’s setup routine: initial motivation profile, difficulty baseline, and tutoring style preferences are inferred.
- Outcome: your dashboard tiles reorder (e.g., “Biology” upfront), initial goals are created, and the AI tutor adopts a tone/approach that fits (e.g., more analogies for visual learners).

What you see: a friendly, 3–5 step wizard with chips, sliders (confidence), toggles (study hours, reminders), and a final “Set up my plan” action. Within seconds, your home feed changes to feel personal.

### 3) Document Upload → AI Flashcards (Preview-first)
- Action: Upload PDF/DOCX/TXT/Image. The app uploads to Cloud Storage, extracts text (OCR if image), and asks GPT to identify chapters/topics and generate flashcards.
- Preview: You review each card in a swipeable preview—edit Q/A/topic/difficulty, delete, multi-select and batch-save. Nothing is saved until you confirm.
- Save: Batch write to Firestore with SM‑2 fields (ease factor, next review date). Your due queue updates and notifications can be scheduled.

What you see: animated progress (“Uploading… Processing… Generating cards…”), then a gorgeous preview with edit dialogs and a “Save 24 cards” button.

### 4) Weekly Test (Progress pulse + Personalization refresh)
- Scheduled: Every week (or on-demand), you take a 15–20 minute adaptive test across your selected subjects.
- Algorithm: question pools draw from your recent study topics and weak areas; difficulty adapts per response; CEAT monitors fatigue/accuracy trends.
- Outcome: refreshed proficiency map, updated memory graph priorities, new goals/recommendations, and a concise report (score, trends, suggested plan for the week).

What you see: clean test UI with a progress header, a mix of MCQ/short text, optional hints; end screen shows results, deltas (“+12% Algebra accuracy”), and a “Start suggested plan” CTA.

### 5) Flashcards, Notes, and Revision Engine
- Daily reviews: Home shows “Due now” flashcards (SM‑2). Each rating updates ease factor and nextReviewDate. Streaks/micro-rewards keep momentum.
- Notes: attach notes to cards or subjects; voice note to text is supported; notes are indexed so AI can reference your own material.
- Revision plan: before exams, the app compiles a revision sprint—highest priority concepts first, with spaced mini-sessions and brief quizzes.

What you see: a tidy review queue with big, legible cards; swipe/flip, rate recall (Again/Hard/Good/Easy). Notes appear as collapsible chips. A revision progress bar completes as you study.

### 6) AI Tutor and Voice Mode
- Chat: Ask anything. The tutor uses your profile (learning style, goals, weak areas) to tailor tone/structure, and can reference your uploaded materials.
- Voice: Open the voice modal, tap mic, speak; pipeline is STT → GPT → TTS with animated waveform. Great for hands-free learning.
- Pedagogy adaptation (CEAT): if confusion/frustration is detected, the tutor simplifies, adds analogies or breaks problems into steps and suggests micro-breaks.

What you see: an organized AI screen with tabs (Chat, Voice, Create, YouTube, Tools). The voice modal has “Listening/Processing/Playing” states and shows transcripts.

### 7) Battles (PvP) and Groups (Collaboration)
- Create/join battles: choose Turn-Based (default/spec-compliant) or Speed; time per question; auto-turn rotation with timeouts and fair shuffle.
- Groups: WhatsApp-like chat, share flashcards with previews, and synchronized group study sessions with timers and progress indicators.
- Leaderboards: show weekly/monthly results; earn badges; friends/groups rankings drive accountability.

What you see: battle creation with a mode selector (icons + descriptions), countdowns and turn banners in battles, and group chat bubbles with rich previews and a session lobby.

### 8) XP, Levels, Achievements, and Settings
- XP system: studying, reviewing, finishing tests, winning battles, and helping peers grant XP. Levels unlock themed badges and cosmetic rewards.
- Achievements: 650+ granular milestones (e.g., “Night Owl 7d”, “100 Cards Mastered”). Rarity tiers drive excitement; shareable cards for social.
- Settings: 2FA toggle, notifications per type + quiet hours, theme choices, data export, session/device management.

What you see: a profile level ring, achievements gallery with rarity glows, level‑up modals, and a well‑organized Settings with security and notification controls.

### 9) Analytics and Insights
- Overview dashboards: streaks, study hours, subject performance, score distributions.
- Insights: “You retain best with 25‑minute blocks in afternoons,” “Priority topics this week,” “Algebra accuracy improved 12%.”
- Exports (roadmap): PDF/CSV for reports; shareable progress snapshots.

What you see: 5 tabbed analytics with gradient headings and fl_chart visuals; pull‑to‑refresh and delightful animations.

---

## Screen‑by‑Screen Guide (what each screen does and where data goes)

- Login/Signup: Auth→Firebase; creates/updates `users/{uid}`; sets Crashlytics/Analytics context; optional 2FA flow.
- Onboarding Wizard: saves preferences/goals; calls CEAT initializer (motivation, baseline); routes to personalized dashboard.
- Dashboard: shortcuts to Due Flashcards, Suggested Plan, AI Tutor, Documents, Groups, Battles, Analytics; widgets are data-driven by your state.
- Document Upload: Storage upload → extraction → AI analysis → `documents` + preview list (local state) → batch save to `flashcards`.
- Flashcard Preview: edit/delete/confirm; batch Firestore writes with SM‑2 fields; queues notifications.
- Flashcard Review: presents due cards; writes SR outcomes; updates `memory_graph`/`flashcards`.
- Weekly Test: adaptive engine selects items; results update proficiency, CEAT signals, goals; writes to analytics.
- AI Tutor (Chat): `ai_chats` logging; CEAT pedagogy adapter enriches prompts.
- AI Tutor (Voice): Audio capture → STT → GPT → TTS; transcripts saved; optional note link.
- Groups: `groups/{id}` with `messages`; flashcard shares; group study sessions service (sync state).
- Battles: `battles/{id}`; turn order, timeouts, question progression; results recorded, XP granted.
- Achievements/Level: unlocks computed by services listening to events; notifications dispatched.
- Analytics: reads aggregated metrics; renders charts; shows insights and recommendations.
- Settings/Security: 2FA enable/disable (password reauth), backup codes, session management; notification channel toggles and quiet hours.

---

## Weekly Cadence & Adaptive Loop

- Monday: Weekly test → refresh proficiency map → “This Week’s Plan” auto‑generates.
- Tue–Thu: Daily review blocks (SM‑2), short quizzes on weak areas, 1–2 AI tutoring sessions.
- Friday: Group session or battle; measure under time pressure.
- Weekend: Document upload from class notes; preview and add 20–50 cards; light review.
- Continuous: CEAT monitors frustration/fatigue and adapts pedagogy; memory graph re‑prioritizes reviews; notifications nudge streaks.

---

## Custom Algorithms & XP/Leveling Details

- Spaced Repetition (SM‑2): ease factor updates each rating; nextReviewDate scheduled; difficulty tags seed initial intervals; memory graph adds decay‑rate personalization.
- Adaptive Difficulty: moving window of correctness/response time ranks topics; test and battle questions adjust in real-time.
- CEAT Pedagogy Matrix: emotion (frustrated/confused/tired/bored/confident/engaged) × load (low/medium/high) → style (complexity, tone, approach, examples, visual aids, break/check‑understanding).
- Motivation Profile: achiever/competitor/mastery/social/progress → encouragement style and reward emphasis.
- Battle Turn Engine: shuffled turn order, per‑turn timeout, auto‑advance; simultaneous mode rewards first correct submissions.
- XP & Levels: XP from study minutes, reviews completed, tests, battles, contributions; levels unlock badges; achievements award bonus XP; weekly XP caps prevent abuse.

---

## Comprehensive Feature Reference (A–Z)

Each feature lists purpose, key actions, data model, notifications, analytics, and edge cases.

### Achievements & Badges
- Purpose: Motivate sustained usage with 650+ milestones and rarity tiers.
- Key actions: View gallery, filter by rarity/category, share achievement, claim reward.
- Data: `achievements_catalog`, `user_achievements`, `user_stats`.
- Notifications: achievementUnlocked, levelUp.
- Analytics: achievement_view, achievement_unlock_share.
- Edge cases: offline unlock queue; duplicate prevention; reward inventory caps.

### AI Tutor (Chat, Create, YouTube, Tools)
### AI Assistant Quick Access (Draggable)
- Purpose: 1-tap access to AI from anywhere on Dashboard via floating, draggable button.
- Key actions: open AI, drag/save position, long-press options.
- Data: local prefs (button position), `ai_chats` on open.
- Notifications: none.
- Analytics: ai_quick_open, ai_button_dragged.
- Edge cases: overlaps UI; safe areas; z-index on modals.

- Purpose: Personalized Q&A, content generation, and assisted learning tools.
- Key actions: Ask question, request explanation/examples, generate practice, parse video notes.
- Data: `ai_chats`, `users` (preferences), optional `notes` links.
- Notifications: aiInsight, aiTutorReady (if async).
- Analytics: ai_query_sent, ai_response_rated, token_cost_estimate.
- Edge cases: rate limiting, content safety filters, offline drafts.

### Analytics (Overview, Time, Subjects, Performance, Insights)
- Purpose: Visibility into progress and outcomes; generate recommendations.
- Key actions: Filter by date/subject; view trends; export snapshot.
- Data: derived aggregates from `study_sessions`, `flashcards`, `weekly_tests`.
- Notifications: weeklyDigest (roadmap), insightAvailable.
- Analytics: dashboard_tab_view, export_clicked.
- Edge cases: empty state; long range query pagination.

### Battles (Turn-Based, Speed)
### Battle Spectator Mode
- Purpose: Allow non-participants to watch live battles.
- Key actions: Join as spectator, watch turns/results, follow players.
- Data: `battles`, `battle_events`, `users`.
- Notifications: battleStart, battleResult.
- Analytics: spectator_joined, spectator_duration.
- Edge cases: capacity limits, late join synchronization.

- Purpose: Competitive practice to improve recall under pressure.
- Key actions: Create/join battle, select mode/subjects, answer questions, view results.
- Data: `battles`, `users`, `battle_results`, `leaderboards`.
- Notifications: battleInvite, battleStart, battleResult.
- Analytics: battle_created, battle_joined, battle_answer.
- Edge cases: timeout handling, disconnect/reconnect, fairness checks.

### Calendar/Timetable
- Purpose: Structure study time and reminders.
- Key actions: Create event, set reminders, accept AI suggestions, mark complete.
- Data: `calendar_events`, `users` (preferences), `notifications`.
- Notifications: studySessionReminder, eventReminder.
- Analytics: calendar_event_add, suggestion_accept.
- Edge cases: time zone shifts, quiet hours suppression.

### CEAT (Adaptive Pedagogy)
### CEAT Dashboard
- Purpose: Visualize emotional state, cognitive load, memory calendar, adaptations.
- Key actions: review trends, toggle interventions, view adaptation timeline.
- Data: `emotion_history`, `cognitive_sessions`, `memory_graph`, `ceat_adaptations`.
- Notifications: aiInsight.
- Analytics: ceat_dashboard_open, intervention_toggled.
- Edge cases: sparse data, user privacy preferences.

- Purpose: Detect emotion/cognitive load; adapt tone, difficulty, and approach.
- Key actions: View CEAT dashboard, opt-in to adaptations, review timeline.
- Data: `ceat_adaptations`, `emotion_history`, `cognitive_sessions`.
- Notifications: aiInsight (adaptation suggestions).
- Analytics: ceat_dashboard_view, adaptation_applied.
- Edge cases: low-signal situations; privacy toggles.

### Data Export (User Data)
- Purpose: Portability and review of personal learning data.
- Key actions: Request export (JSON/CSV/PDF snapshots).
- Data: exports generated server-side (roadmap); `export_requests`.
- Notifications: exportReady.
- Analytics: export_requested, export_downloaded.
- Edge cases: large datasets; link expiry.

### Documents → Flashcards
- Purpose: Turn study materials into decks quickly with AI.
- Key actions: Upload, process, preview/edit, batch-save to deck.
- Data: `documents`, `flashcards`, `subjects`.
- Notifications: documentProcessed, flashcardDue.
- Analytics: doc_upload, doc_cards_saved.
- Edge cases: OCR quality; unsupported formats; partial saves.

### Flashcards (Decks, Review, Edit)
### Flashcard Sharing (Groups)
- Purpose: Share flashcards/decks to group chats with rich preview.
- Key actions: share from player, open preview, view deck.
- Data: `groups/{id}/messages` with flashcard metadata.
- Notifications: groupMessage.
- Analytics: flashcard_shared, flashcard_preview_open.
- Edge cases: deleted card/deck, permission to view.

- Purpose: Retention via SM‑2 spaced repetition.
- Key actions: Create/edit cards, daily review, rate recall, tag topics.
- Data: `flashcards`, `memory_graph`, `notifications`.
- Notifications: flashcardDue, streakNudge.
- Analytics: review_started, card_rated, deck_created.
- Edge cases: due pile overflow; offline review sync; duplicate detection.

### Gamification & Leaderboards
- Purpose: Maintain engagement through progress comparison.
- Key actions: View global/friends/group boards; claim seasonal rewards.
- Data: `leaderboards`, `user_stats`, `user_achievements`.
- Notifications: leaderboardUpdate.
- Analytics: leaderboard_view.
- Edge cases: anti-cheat; inactivity decay.

### Groups & Collaboration
### Group Member Management
- Purpose: Administer members and roles.
- Key actions: generate invite code, join via code, promote/demote, remove.
- Data: `groups`, `memberRoles`, `inviteCode`.
- Notifications: system message events (promotion, removal).
- Analytics: invite_generated, join_via_code.
- Edge cases: creator protections, duplicate joins, full group.

### Group Study Sessions
- Purpose: Synchronized flashcard review with lobby and real-time progress.
- Key actions: create/join lobby, start session (host), submit answers, complete session.
- Data: `groupStudySessions`, participants map, session settings.
- Notifications: sessionStarting, sessionStarted, sessionCompleted.
- Analytics: session_created, answer_submitted, session_completed.
- Edge cases: host leaves, capacity, reconnects.

- Purpose: Learn together; share decks; synchronized sessions.
- Key actions: Create/join group, chat, share deck, start group study.
- Data: `groups`, `messages`, `group_sessions`.
- Notifications: groupMessage, deckShared, sessionStarting.
- Analytics: group_created, message_sent, deck_shared.
- Edge cases: moderation, invites, role permissions.

### Notifications (Center & Settings)
### Notification Inbox
- Purpose: Centralized feed of all notifications with deep links.
- Key actions: open item, mark read, clear, filter by channel/type.
- Data: `notifications/{userId}/{id}`.
- Notifications: n/a (self).
- Analytics: notification_inbox_open, notification_mark_read.
- Edge cases: duplicate suppression, expired deep links.

- Purpose: Deliver timely nudges and deep links.
- Key actions: View inbox, mark read, manage channel/type toggles, set quiet hours.
- Data: `notifications`, `users` (notificationPrefs).
- Notifications: 30+ mapped types per audit.
- Analytics: notification_open, settings_changed.
- Edge cases: duplicates; device token rotation; OS permission states.

### Onboarding
### Notes
- Purpose: Capture study notes linked to subjects/cards.
- Key actions: create/edit notes, voice note to text, link to flashcards.
- Data: `notes`, `flashcards` (links), `subjects`.
- Notifications: noteReminder (optional).
- Analytics: note_created, note_viewed.
- Edge cases: large content, offline edits, conflicts.

- Purpose: Personalize app at first run.
- Key actions: choose subjects/goals, set study times, consent toggles.
- Data: `users` (preferences/goals), `ceat_*` initialization.
- Notifications: welcome, planReady.
- Analytics: onboarding_step_complete.
- Edge cases: early exit; resume later.

### Payments & Subscriptions
- Purpose: Monetization with trials and regional coverage.
- Key actions: pick plan, checkout, manage plan, view history.
- Data: `subscriptions`, `payment_transactions`.
- Notifications: trialEnding, paymentFailure, planChanged.
- Analytics: paywall_view, checkout_started, conversion.
- Edge cases: webhook retries, proration, grace period.

### Profile & Sessions
- Purpose: Manage identity and active devices.
- Key actions: edit profile, sign out of other sessions, revoke devices.
- Data: `users`, `user_sessions`.
- Notifications: newLogin, sessionRevoked.
- Analytics: profile_update, session_revoked.
- Edge cases: IP/location anomalies; re-auth required.

### Security (2FA, Backup Codes)
- Purpose: Harden account access.
- Key actions: enable/disable 2FA, regenerate backup codes, verify TOTP.
- Data: `user_2fa` (protected), `security_events`.
- Notifications: securityAlert.
- Analytics: twofa_enabled, backupcodes_regenerated.
- Edge cases: clock skew; recovery flows.

### Settings
- Purpose: Central hub for preferences, privacy, notifications, themes.
- Key actions: toggle channels, set quiet hours, select theme, data export.
- Data: `users` (prefs), `export_requests`.
- Notifications: preferenceChanged.
- Analytics: settings_open, preference_changed.
- Edge cases: conflict with OS settings; per-device overrides.

### Study Sessions
### Subjects & Subject Detail
- Purpose: Organize learning by subject with deep stats and actions.
- Key actions: view mastery, due cards, streaks, charts, quick actions (review/upload).
- Data: `subjects`, aggregates from flashcards/study_sessions.
- Notifications: subjectNudge (roadmap).
- Analytics: subject_open, quick_action_tap.
- Edge cases: no data, heavy decks, color parsing.

- Purpose: Focused study with timers and CEAT.
- Key actions: start/stop session, pick subject, add micro-quizzes.
- Data: `study_sessions`, `notifications`.
- Notifications: studySessionStarting, studySessionReminder.
- Analytics: session_started, session_completed.
- Edge cases: app killed mid-session; background timer accuracy.

### Voice Chat
- Purpose: Hands-free tutoring.
- Key actions: start voice session, ask, listen, save transcript to notes.
- Data: `ai_chats` (voice), optional `notes` links.
- Notifications: aiTutorReady.
- Analytics: voice_session_started, voice_response_played.
- Edge cases: mic permission denied; ambient noise.

### Weekly Test
- Purpose: Pulse check and plan refresh.
- Key actions: start adaptive test, pause/resume, view results, accept plan.
- Data: `weekly_tests`, aggregates update proficiency maps.
- Notifications: quizAvailable, weeklyDigest.
- Analytics: weekly_test_start, weekly_test_complete.
- Edge cases: resume after crash; cheating prevention (speed anomalies).

### Audio Emotion Analysis (CEAT)
- Purpose: Infer emotional signals from recorded voice/transcript heuristics.
- Key actions: analyze recording, view features, feed CEAT.
- Data: local audio files, derived features, `emotion_history`.
- Notifications: aiInsight (stress detected suggestions).
- Analytics: voice_analysis_run, emotion_flagged.
- Edge cases: missing transcript, noisy audio, permission denied.

### Subject Create/Edit
- Purpose: Manage subjects (name, color) and metadata.
- Key actions: create new subject, edit name/color, delete (with confirm).
- Data: `subjects` collection; cascades to related decks.
- Notifications: none.
- Analytics: subject_created, subject_updated, subject_deleted.
- Edge cases: color contrast; duplicate names; deletion with existing decks.

---

## Complete Screen Catalog (by module)

For each screen: purpose, primary actions, data, deep links, analytics, edge cases.

### Auth & Security
- Login Screen — Purpose: authenticate; Actions: email/password, Google, Apple; Data: Auth, `users`; Deep link: app://login; Analytics: login_success; Edges: 2FA required.
- Signup Screen — Purpose: create account; Actions: form + validators; Data: Auth, `users`; Deep link: app://signup; Edges: duplicate email.
- 2FA Setup — Purpose: enable TOTP; Actions: scan QR, verify; Data: `user_2fa`; Deep link: app://security/2fa; Edges: re-auth required.
- 2FA Verify — Purpose: enter TOTP; Actions: code entry; Data: none (server verify); Deep link: app://2fa; Edges: clock drift.
- Sessions & Devices — Purpose: manage sessions; Actions: revoke; Data: `user_sessions`; Deep link: app://settings/sessions; Edges: offline revoke queue.

### Onboarding & Home
### Subjects
- Subjects List — Purpose: browse/manage subjects; Actions: open detail, create, search; Data: `subjects`; Deep link: app://subjects; Analytics: subject_list_open.
- Subject Create/Edit — Purpose: subject CRUD; Actions: pick color, save; Data: `subjects`; Deep link: app://subjects/new|edit/{id}; Edges: duplicate name/color contrast.

- Onboarding Wizard — Purpose: personalize; Actions: subjects, goals, preferences; Data: `users`, CEAT init; Deep link: app://onboarding; Edges: resume flow.
- Dashboard/Home — Purpose: hub; Actions: quick starts (Due Cards, Plan, AI, Docs); Data: composite reads; Deep link: app://home; Analytics: widget_tap.

### Documents & Flashcards
### Notes
- Notes List — Purpose: browse notes; Actions: search, filter, open; Data: `notes`; Deep link: app://notes; Edges: empty state.
- Note Editor — Purpose: create/edit; Actions: link to card/subject, voice-to-text; Data: `notes`; Deep link: app://notes/new|{id}; Edges: autosave conflicts.

- Document Upload — Purpose: ingest sources; Actions: pick file, upload; Data: Storage, `documents`; Deep link: app://documents/upload; Edges: unsupported type.
- Document Processing Status — Purpose: show progress; Actions: cancel; Data: `documents`; Deep link: app://documents/status; Edges: timeout.
- Flashcard Preview — Purpose: review AI cards; Actions: edit/delete/batch-save; Data: `flashcards`; Deep link: app://flashcards/preview; Analytics: batch_save.
- Deck List — Purpose: browse decks; Actions: filter, create deck; Data: `flashcards`; Deep link: app://decks; Edges: empty state.
- Card Edit — Purpose: adjust Q/A; Actions: save/discard; Data: `flashcards`; Deep link: app://card/edit; Edges: conflict resolution.
- Review Session — Purpose: spaced repetition; Actions: rate recall; Data: `flashcards`, `memory_graph`; Deep link: app://review; Analytics: card_rated.

### Study & Calendar
- Timetable Generator — Purpose: create plan; Actions: set prefs, generate, accept; Data: `timetable_events`; Deep link: app://timetable/generator; Analytics: timetable_generate.
- Timetable (Week/Day) — Purpose: view schedule; Actions: open event, reschedule; Data: `timetable_events`; Deep link: app://timetable; Edges: timezone.
- Event Detail & Adaptation Review — Purpose: inspect adapted event; Actions: accept/reject, revert; Data: `timetable_events`, `timetable_adaptations`; Deep link: app://timetable/event/{id}.

- Study Session Start — Purpose: focused block; Actions: select subject/time; Data: `study_sessions`; Deep link: app://study/start; Edges: backgrounding.
- Study Timer — Purpose: run session; Actions: pause/stop, add mini-quiz; Data: `study_sessions`; Analytics: timer_pause.
- Study Summary — Purpose: reflect; Actions: rate session; Data: `study_sessions`; Deep link: app://study/summary.
- Calendar/Timetable — Purpose: schedule; Actions: add/edit events; Data: `calendar_events`; Deep link: app://calendar; Edges: TZ shifts.

### AI Assistant
- AI YouTube Tab — Purpose: search and study videos; Actions: search, open, extract notes; Data: `ai_chats` (context), YouTube API; Deep link: app://ai/youtube.

### CEAT
- CEAT Dashboard — Purpose: review emotion/cognitive/memory insights; Actions: inspect trends, toggle interventions; Data: `emotion_history`, `cognitive_sessions`, `memory_graph`, `ceat_adaptations`; Deep link: app://ceat/dashboard.

- Voice Transcript Viewer — Purpose: review voice chat transcripts; Actions: edit, save to notes; Data: `ai_chats`, `notes`; Deep link: app://ai/voice/transcript/{id}.

- AI Chat — Purpose: Q&A; Actions: send/receive; Data: `ai_chats`; Deep link: app://ai/chat; Analytics: ai_query_sent.
- AI Voice Modal — Purpose: hands-free; Actions: record/play; Data: `ai_chats`; Deep link: app://ai/voice; Edges: mic permissions.
- Create/Tools — Purpose: generators and utilities; Actions: pick template; Data: none or `notes`; Deep link: app://ai/tools.

### Groups & Battles
- Member Management — Purpose: roles & invites; Actions: generate code, promote/demote, remove; Data: `groups`; Deep link: app://group/{id}/members.
- Group Study Lobby — Purpose: wait room; Actions: join/leave, host start; Data: `groupStudySessions`; Deep link: app://group/{id}/study/lobby/{sessionId}.
- Group Study Session — Purpose: synchronized review; Actions: answer/skip; Data: `groupStudySessions`; Deep link: app://group/{id}/study/{sessionId}.
- Flashcard Share Sheet — Purpose: choose group to share; Actions: select group; Data: none (reads groups); Deep link: app://share/flashcard.
- Battle Spectator View — Purpose: watch live; Actions: follow player; Data: `battles`; Deep link: app://battle/{id}/spectate.

- Groups List — Purpose: find groups; Actions: join/create; Data: `groups`; Deep link: app://groups; Analytics: group_created.
- Group Chat — Purpose: collaborate; Actions: send message/share deck; Data: `messages`; Deep link: app://group/{id}; Edges: moderation.
- Group Study Session — Purpose: synced study; Actions: start/join; Data: `group_sessions`; Deep link: app://group/{id}/study.
- Battle Lobby — Purpose: configure match; Actions: choose mode/subjects; Data: `battles`; Deep link: app://battles/new; Edges: matchmaking timeouts.
- Battle Play (Turn-Based) — Purpose: compete; Actions: answer; Data: `battles`; Deep link: app://battle/{id}; Edges: turn timeout.
- Battle Results — Purpose: outcomes; Actions: rematch/share; Data: `battle_results`; Analytics: battle_result_view.

### Gamification & Profile
- Achievements Gallery — Purpose: progress; Actions: filter/share; Data: `user_achievements`; Deep link: app://achievements.
- Level Up Modal — Purpose: celebrate; Actions: continue/share; Data: `users` (level); Notification: levelUp.
- Leaderboards — Purpose: compare; Actions: switch tabs; Data: `leaderboards`; Deep link: app://leaderboards.
- Profile — Purpose: identity; Actions: edit; Data: `users`; Deep link: app://profile.

### Analytics
- Weekly Test Results — Purpose: review outcomes; Actions: inspect weak areas, accept plan; Data: `weekly_tests`; Deep link: app://weekly/results/{id}.

- Overview — Purpose: snapshot; Actions: range change; Data: aggregates; Deep link: app://analytics/overview.
- Time — Purpose: time-on-task; Actions: filter; Data: aggregates; Deep link: app://analytics/time.
- Subjects — Purpose: subject breakdown; Actions: pick subject; Data: aggregates; Deep link: app://analytics/subjects.
- Performance — Purpose: scores; Actions: compare; Data: aggregates; Deep link: app://analytics/performance.
- Insights — Purpose: recommendations; Actions: accept plan; Data: aggregates; Deep link: app://analytics/insights.

### Subscriptions & Settings
- Notification Inbox — Purpose: read/act; Actions: mark read, open deep links; Data: `notifications`; Deep link: app://notifications.

- Paywall/Plans — Purpose: choose plan; Actions: select/upgrade; Data: `subscriptions`; Deep link: app://subscribe; Edges: trial.
- Checkout — Purpose: payment; Actions: complete; Data: provider session; Deep link: provider URL.
- Manage Plan — Purpose: status; Actions: cancel/renew; Data: `subscriptions`; Deep link: app://settings/subscription.
- Billing History — Purpose: receipts; Actions: view; Data: `payment_transactions`; Deep link: app://settings/billing.
- Settings — Purpose: preferences; Actions: themes, notifications, privacy; Data: `users`; Deep link: app://settings.
- Notification Settings — Purpose: channels/types; Actions: toggle/quiet hours; Data: `users` prefs; Deep link: app://settings/notifications.
- Security Settings — Purpose: 2FA/devices; Actions: enable/regenerate/revoke; Data: `user_2fa`, `user_sessions`; Deep link: app://settings/security.
- Data Export — Purpose: portability; Actions: request; Data: `export_requests`; Deep link: app://settings/export.

---

## Operations: Logging, Monitoring, Errors
- Crashlytics: automatic + user context set on auth
- Error handler services wrap auth/AI/payment flows
- Analytics: key events (auth, usage, subscription) logged; dashboards per `PHASE_11...`
- Notification errors logged; background handlers registered

---

## Technology Stack & Dependencies (highlights)
- Flutter/Dart; provider, flutter_bloc; firebase_*; flutter_local_notifications; fl_chart; lottie; shimmer; speech_to_text; flutter_tts; sign_in_with_apple; google_sign_in; flutter_stripe; http/dio; qr_flutter; table_calendar

---

## Roadmap and Risks
Short-term
- Wire remaining notification triggers in Study/Flashcards/Social services
- Add export (PDF/CSV) to analytics; screenshot sharing
- CEAT analytics service (component 10) and A/B testing

Medium-term
- Enhanced PDF parsing for complex layouts; custom date ranges in analytics
- Background jobs for daily due checks and streak nudges
- Battle turn indicators UI and spectator enhancements

Risks & mitigations
- API costs → continue GPT-3.5 routing and caching; quotas
- Data privacy → least-privilege rules; audit; minimize PII
- Mobile permissions → clear UX copy; graceful degradation

---

## Appendices (Repo Cross-links)
- Auth & 2FA: `APPLE_SIGNIN_2FA_IMPLEMENTATION.md`
- Notifications: `NOTIFICATION_SYSTEM_AUDIT.md`
- CEAT: `CEAT_IMPLEMENTATION_PLAN.md`, `CEAT_IMPLEMENTATION_PROGRESS.md`, `CEAT_DASHBOARD_UI_COMPLETE.md`
- Voice: `VOICE_CHAT_INTEGRATION_GUIDE.md`, `CHATGPT_VOICE_INTEGRATION_COMPLETE.md`
- Documents: `PHASE_3_DOCUMENT_PREVIEW_COMPLETE.md`
- Analytics: `PHASE_11_ANALYTICS_ENHANCEMENT_COMPLETE.md`
- Battles: `BATTLE_SYSTEM_IMPLEMENTATION_COMPLETE.md`
- Groups: `PHASE_9_GROUPS_ENHANCEMENT_MILESTONE.md`
- Subscriptions: `SUBSCRIPTION_SYSTEM_COMPLETE.md`
- Master doc: `COMPLETE_APP_DOCUMENTATION_PART1.md`

Notes for diligence:
- Source contains extensive inline diagrams and sequence flows
- Many screens exceed 500–2000 LOC with fully wired logic
- Where integration is pending, exact wiring points and helper calls are already documented

