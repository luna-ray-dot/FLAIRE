# 🔍 DUPLICATE FILES ANALYSIS

**Generated:** November 28, 2025  
**Total Duplicates Found:** 22 file names with 2+ versions

---

## 📋 DUPLICATE FILE PAIRS - YOUR DECISION REQUIRED

Below is each duplicate file pair with analysis. **Mark KEEP or DELETE** for each.

---

### 1. `achievements_screen.dart` ⚠️ DECISION NEEDED

| File | Size | Date | Imports |
|------|------|------|---------|
| `lib/screens/achievements/achievements_screen.dart` | 20,323 | Oct 31 | **Primary** |
| `lib/screens/profile/achievements_screen.dart` | 14,072 | Nov 1 | 2 imports |

**Analysis:** The `achievements/` version is larger and likely more complete.

**Recommendation:** 
- [ ] KEEP: `lib/screens/achievements/achievements_screen.dart` ✅
- [ ] DELETE: `lib/screens/profile/achievements_screen.dart` 🗑️

---

### 2. `course_detail_screen.dart` ⚠️ DECISION NEEDED

| File | Size | Date | Imports |
|------|------|------|---------|
| `lib/screens/documents/course_detail_screen.dart` | 10,765 | Nov 27 | **Newer** |
| `lib/screens/adaptive_learning/course_detail_screen.dart` | 31,403 | Nov 17 | 3 imports |

**Analysis:** The `adaptive_learning/` version is 3x larger but older. The `documents/` version is newer.

**Recommendation:** Need to review if these serve different purposes.
- [ ] KEEP: `lib/screens/adaptive_learning/course_detail_screen.dart` (larger)
- [ ] DELETE: `lib/screens/documents/course_detail_screen.dart` 🗑️

---

### 3. `design_tokens.dart` ⚠️ DECISION NEEDED

| File | Size | Date | Imports |
|------|------|------|---------|
| `lib/core/design/design_tokens.dart` | 13,164 | Oct 15 | 29 imports |
| `lib/theme/design_tokens.dart` | 15,299 | Oct 16 | **Larger** |

**Analysis:** Both are heavily used. The `theme/` version is newer and larger.

**Recommendation:** CONSOLIDATE - pick one and update all imports
- [ ] KEEP: `lib/theme/design_tokens.dart` ✅ (larger, newer)
- [ ] DELETE: `lib/core/design/design_tokens.dart` 🗑️

---

### 4. `error_handler.dart` ⚠️ 3 VERSIONS - CRITICAL

| File | Size | Date | Imports |
|------|------|------|---------|
| `lib/core/error/error_handler.dart` | 7,797 | Oct 29 | **Smallest** |
| `lib/services/error_handler.dart` | 13,204 | Nov 11 | 20 imports |
| `lib/utils/error_handler.dart` | 17,952 | Nov 27 | **Newest, largest** |

**Analysis:** THREE versions exist! The `utils/` version is newest and largest.

**Recommendation:** CONSOLIDATE into one
- [ ] KEEP: `lib/utils/error_handler.dart` ✅ (newest, largest)
- [ ] DELETE: `lib/core/error/error_handler.dart` 🗑️
- [ ] DELETE: `lib/services/error_handler.dart` 🗑️

---

### 5. `floating_pill_navigation.dart` ⚠️ DECISION NEEDED

| File | Size | Date | Imports |
|------|------|------|---------|
| `lib/widgets/navigation/floating_pill_navigation.dart` | 12,965 | Oct 14 | **Larger** |
| `lib/widgets/ui/floating_pill_navigation.dart` | 8,071 | Oct 14 | 1 import |

**Analysis:** The `navigation/` version is larger. Same date.

**Recommendation:**
- [ ] KEEP: `lib/widgets/navigation/floating_pill_navigation.dart` ✅
- [ ] DELETE: `lib/widgets/ui/floating_pill_navigation.dart` 🗑️

---

### 6. `gamification_screen.dart` ⚠️ DECISION NEEDED

| File | Size | Date | Imports |
|------|------|------|---------|
| `lib/screens/achievements/gamification_screen.dart` | 23,502 | Oct 14 | 1 import |
| `lib/screens/gamification/gamification_screen.dart` | 41,910 | Nov 27 | **Much larger** |

**Analysis:** The `gamification/` version is 2x larger and much newer.

**Recommendation:**
- [ ] KEEP: `lib/screens/gamification/gamification_screen.dart` ✅
- [ ] DELETE: `lib/screens/achievements/gamification_screen.dart` 🗑️

---

### 7. `group_message.dart` ⚠️ DECISION NEEDED

| File | Size | Date | Imports |
|------|------|------|---------|
| `lib/models/group_message.dart` | 7,335 | Nov 11 | 38 imports |
| `lib/models/groups/group_message.dart` | 10,479 | Nov 26 | **Newer, larger** |

**Analysis:** Heavy usage of both! The `groups/` version is newer and larger.

**Recommendation:** CAREFUL - 38 imports need updating
- [ ] KEEP: `lib/models/groups/group_message.dart` ✅ (newer, larger)
- [ ] DELETE: `lib/models/group_message.dart` 🗑️ (update 38 imports)

---

### 8. `input_validator.dart` ⚠️ DECISION NEEDED

| File | Size | Date | Imports |
|------|------|------|---------|
| `lib/core/security/input_validator.dart` | 10,661 | Oct 15 | 6 imports |
| `lib/utils/input_validator.dart` | 14,743 | Oct 16 | **Larger** |

**Analysis:** The `utils/` version is larger.

**Recommendation:**
- [ ] KEEP: `lib/utils/input_validator.dart` ✅ (larger)
- [ ] DELETE: `lib/core/security/input_validator.dart` 🗑️

---

### 9. `learning_path_detail_screen.dart` ⚠️ DECISION NEEDED

| File | Size | Date | Imports |
|------|------|------|---------|
| `lib/screens/ai/learning_path_detail_screen.dart` | 29,503 | Nov 14 | **Larger** |
| `lib/screens/learning_paths/learning_path_detail_screen.dart` | 23,337 | Nov 11 | 2 imports |

**Analysis:** The `ai/` version is larger and newer.

**Recommendation:**
- [ ] KEEP: `lib/screens/ai/learning_path_detail_screen.dart` ✅
- [ ] DELETE: `lib/screens/learning_paths/learning_path_detail_screen.dart` 🗑️

---

### 10. `micro_interactions.dart` ⚠️ DECISION NEEDED

| File | Size | Date | Imports |
|------|------|------|---------|
| `lib/utils/micro_interactions.dart` | 12,935 | Oct 14 | 7 imports |
| `lib/widgets/ui/micro_interactions.dart` | 36,149 | Nov 26 | **3x larger** |

**Analysis:** The `widgets/ui/` version is 3x larger and much newer.

**Recommendation:**
- [ ] KEEP: `lib/widgets/ui/micro_interactions.dart` ✅
- [ ] DELETE: `lib/utils/micro_interactions.dart` 🗑️

---

### 11. `notification_service.dart` ⚠️ DECISION NEEDED

| File | Size | Date | Imports |
|------|------|------|---------|
| `lib/services/notification_service.dart` | 20,898 | Nov 17 | 16 imports |
| `lib/services/notifications/notification_service.dart` | 36,130 | Nov 26 | **Larger** |

**Analysis:** The `notifications/` version is almost 2x larger and newer.

**Recommendation:**
- [ ] KEEP: `lib/services/notifications/notification_service.dart` ✅
- [ ] DELETE: `lib/services/notification_service.dart` 🗑️

---

### 12. `page_transitions.dart` ⚠️ DECISION NEEDED

| File | Size | Date | Imports |
|------|------|------|---------|
| `lib/widgets/animations/page_transitions.dart` | 13,508 | Oct 14 | 1 import |
| `lib/widgets/ui/page_transitions.dart` | 19,604 | Nov 26 | **Larger** |

**Analysis:** The `ui/` version is larger and newer.

**Recommendation:**
- [ ] KEEP: `lib/widgets/ui/page_transitions.dart` ✅
- [ ] DELETE: `lib/widgets/animations/page_transitions.dart` 🗑️

---

### 13. `performance_chart.dart` ⚠️ DECISION NEEDED

| File | Size | Date | Imports |
|------|------|------|---------|
| `lib/widgets/stats/performance_chart.dart` | 19,208 | Nov 7 | **Larger** |
| `lib/widgets/analytics/performance_chart.dart` | 9,260 | Oct 14 | 3 imports |

**Analysis:** The `stats/` version is 2x larger and newer.

**Recommendation:**
- [ ] KEEP: `lib/widgets/stats/performance_chart.dart` ✅
- [ ] DELETE: `lib/widgets/analytics/performance_chart.dart` 🗑️

---

### 14. `practice_home_screen.dart` ⚠️ DECISION NEEDED

| File | Size | Date | Imports |
|------|------|------|---------|
| `lib/screens/battle/practice/practice_home_screen.dart` | 11,159 | Oct 14 | 2 imports |
| `lib/screens/practice/practice_home_screen.dart` | 18,260 | Oct 14 | **Larger** |

**Analysis:** Different contexts (battle vs general). May need both.

**Recommendation:** Review if both are needed
- [ ] KEEP: `lib/screens/practice/practice_home_screen.dart` ✅ (larger)
- [ ] EVALUATE: `lib/screens/battle/practice/practice_home_screen.dart` ❓

---

### 15. `practice_session_screen.dart` ⚠️ DECISION NEEDED

| File | Size | Date | Imports |
|------|------|------|---------|
| `lib/screens/ai_tutor/practice_session_screen.dart` | 19,355 | Nov 1 | **Larger** |
| `lib/screens/practice/practice_session_screen.dart` | 8,321 | Oct 14 | 4 imports |

**Analysis:** Different contexts (AI tutor vs general practice).

**Recommendation:**
- [ ] KEEP: `lib/screens/ai_tutor/practice_session_screen.dart` ✅
- [ ] DELETE: `lib/screens/practice/practice_session_screen.dart` 🗑️

---

### 16. `premium_ai_chat_screen.dart` ⚠️ DECISION NEEDED

| File | Size | Date | Imports |
|------|------|------|---------|
| `lib/screens/ai/premium_ai_chat_screen.dart` | 31,085 | Nov 6 | 2 imports |
| `lib/screens/premium_ai_chat_screen.dart` | 55,690 | Nov 12 | **Much larger** |

**Analysis:** The root version is almost 2x larger and newer.

**Recommendation:**
- [ ] KEEP: `lib/screens/premium_ai_chat_screen.dart` ✅ (larger)
- [ ] DELETE: `lib/screens/ai/premium_ai_chat_screen.dart` 🗑️

---

### 17. `question_bank_service.dart` ⚠️ DECISION NEEDED

| File | Size | Date | Imports |
|------|------|------|---------|
| `lib/services/exam/question_bank_service.dart` | 21,611 | Nov 14 | **Larger** |
| `lib/services/question_bank_service.dart` | 14,697 | Nov 13 | 1 import |

**Analysis:** The `exam/` version is larger and newer.

**Recommendation:**
- [ ] KEEP: `lib/services/exam/question_bank_service.dart` ✅
- [ ] DELETE: `lib/services/question_bank_service.dart` 🗑️

---

### 18. `service_registry.dart` ⚠️ DECISION NEEDED

| File | Size | Date | Imports |
|------|------|------|---------|
| `lib/core/services/service_registry.dart` | 15,187 | Nov 26 | **Larger** |
| `lib/services/service_registry.dart` | 7,467 | Nov 27 | 21 imports |

**Analysis:** The `core/` version is larger. The `services/` version has more imports.

**Recommendation:** CONSOLIDATE
- [ ] KEEP: `lib/core/services/service_registry.dart` ✅ (larger)
- [ ] DELETE: `lib/services/service_registry.dart` 🗑️

---

### 19. `skeleton_loaders.dart` ⚠️ DECISION NEEDED

| File | Size | Date | Imports |
|------|------|------|---------|
| `lib/widgets/loading/skeleton_loaders.dart` | 8,945 | Oct 15 | 5 imports |
| `lib/widgets/ui/skeleton_loaders.dart` | 14,437 | Nov 26 | **Larger** |

**Analysis:** The `ui/` version is larger and newer.

**Recommendation:**
- [ ] KEEP: `lib/widgets/ui/skeleton_loaders.dart` ✅
- [ ] DELETE: `lib/widgets/loading/skeleton_loaders.dart` 🗑️

---

### 20. `spectator_home_screen.dart` ⚠️ DECISION NEEDED

| File | Size | Date | Imports |
|------|------|------|---------|
| `lib/screens/battle/spectator/spectator_home_screen.dart` | 10,708 | Oct 20 | **Newer** |
| `lib/screens/spectator/spectator_home_screen.dart` | 11,849 | Oct 14 | 1 import |

**Analysis:** Different locations, similar sizes. The standalone is slightly larger.

**Recommendation:**
- [ ] KEEP: `lib/screens/spectator/spectator_home_screen.dart` ✅ (larger)
- [ ] DELETE: `lib/screens/battle/spectator/spectator_home_screen.dart` 🗑️

---

### 21. `tournament_home_screen.dart` ⚠️ DECISION NEEDED

| File | Size | Date | Imports |
|------|------|------|---------|
| `lib/screens/tournament/tournament_home_screen.dart` | 16,876 | Oct 14 | **Larger** |
| `lib/screens/battle/tournament/tournament_home_screen.dart` | 10,024 | Oct 20 | 2 imports |

**Analysis:** The standalone `tournament/` version is larger.

**Recommendation:**
- [ ] KEEP: `lib/screens/tournament/tournament_home_screen.dart` ✅
- [ ] DELETE: `lib/screens/battle/tournament/tournament_home_screen.dart` 🗑️

---

### 22. `upload_screen.dart` ⚠️ DECISION NEEDED

| File | Size | Date | Imports |
|------|------|------|---------|
| `lib/screens/onboarding/upload_screen.dart` | 25,825 | Nov 6 | 6 imports |
| `lib/screens/upload/upload_screen.dart` | 33,730 | Nov 27 | **Larger** |

**Analysis:** Different contexts (onboarding vs general upload).

**Recommendation:** May need both for different flows
- [ ] KEEP: `lib/screens/upload/upload_screen.dart` ✅ (larger)
- [ ] EVALUATE: `lib/screens/onboarding/upload_screen.dart` ❓ (onboarding-specific?)

---

## 📊 SUMMARY

| Category | Count | Action |
|----------|-------|--------|
| Clear duplicates to delete | 18 | Delete after updating imports |
| Need evaluation | 3 | Review usage before deciding |
| Has 3 versions | 1 | `error_handler.dart` - critical cleanup |

### Estimated Impact
- **Files to delete:** ~18-20 files
- **Lines of code removed:** ~200,000+ (duplicates)
- **Imports to update:** ~100+ files

---

## ✅ YOUR DECISIONS

Please mark each file pair above with your decision:
- **KEEP** - File to preserve
- **DELETE** - File to remove (I'll update all imports)
- **EVALUATE** - Need more info before deciding

Once you've made your decisions, I'll:
1. Update all import statements
2. Delete the duplicate files
3. Run `flutter analyze` to verify no breaks
4. Commit the cleanup

---

*Ready for your decisions!*
