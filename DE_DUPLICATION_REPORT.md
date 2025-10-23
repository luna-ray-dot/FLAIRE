# Source Deduplication Summary

Date: 2025-10-10

Overview: Audited duplicate or overlapping implementations, kept the most feature-complete/actively used versions, and flagged legacy ones for removal.

## Decisions

- ChatGPT service
  - Kept: `lib/services/chatgpt_service_v2.dart` (+ `part 'chatgpt_functions.dart'`)
  - Adapter: `lib/services/chatgpt_service.dart` now delegates to V2 and unwraps Result<T> for backward compatibility.
  - Rationale: V2 is canonical. Adapter avoids breaking existing callers while we phase-in direct V2 usage in new code.

- PDF processing
  - Kept: `lib/services/pdf_processing_service.dart`
  - Legacy helper: `lib/services/pdf_service.dart` (minimal stubs; referenced by StudyMaterialsService)
  - Action: Keep both for now. `StudyMaterialsService` relies on `pdf_service.dart` for simple file info; `pdf_processing_service.dart` handles validations and extraction. Consider consolidating APIs long-term.

- Gamification models
  - Kept: `lib/models/gamification.dart` (SkillTree, Guild, VirtualItem, etc.)
  - Legacy models flagged: `lib/models/skill_tree.dart`, `lib/models/guild.dart`
  - Change made: Router imports updated to use gamification models; legacy files marked deprecated in header.

- Collaborative notes
  - Kept: `lib/models/social_learning.dart` (CollaborativeNote rich model used by screens/services)
  - Legacy: `lib/models/collaborative_note.dart` (simpler shape)
  - Router updated to use social_learning model; keep legacy file for now. Consider removing once references are fully migrated.

## Active usage signals
- `list_code_usages` shows UI screens and services consistently import:
  - `gamification.SkillTree` and `gamification.Guild`
  - `social_learning.CollaborativeNote`
  - V2 ChatGPT service in `app.dart`, `integration_service.dart`, and key screens.

## Pending migrations
- Replace `import '../services/chatgpt_service.dart'` with direct V2 where feasible (adapter keeps legacy stable):
  - Found in: document_processing_service.dart, ai_tutor_provider.dart, upload_screen.dart, timetable_generator.dart, onboarding/upload_screen.dart.
  - Approach: incrementally swap to `ChatGPTServiceV2` and adopt Result<T> handling.

- StudyMaterialsService currently uses `pdf_service.dart` (stubs) — evaluate moving to `pdf_processing_service.dart` to unify validation and metadata.

## Deletions (defer until references removed)
- `lib/models/skill_tree.dart` (deprecated header added)
- `lib/models/guild.dart` (deprecated header added)
- `lib/models/collaborative_note.dart` (deprecated header added)
- `lib/services/pdf_service.dart` (after consolidating with pdf_processing_service)

## Changes applied in this pass
- Converted `lib/services/chatgpt_service.dart` into a thin adapter to V2.
- Removed temporary duplicates: `lib/models/gamification_temp.dart` and `lib/models/social_learning_temp.dart` (no references).
- Added deprecation headers to legacy models (`skill_tree.dart`, `guild.dart`, `collaborative_note.dart`).

## Notes
- No runtime behavior changed in this pass besides router import alignment and argument types.
- Analyzer is green for navigation after fixes. Tests still queue migration from v1 to v2 ChatGPT where referenced.
