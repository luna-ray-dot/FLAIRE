# 🎯 FLAIRE - Full Application Deep Dive

## Complete Technical Architecture Documentation

**Generated**: $(date)  
**Version**: 1.0.0  
**Framework**: Flutter/Dart  
**Backend**: Firebase  

---

# 📊 PHASE 1: COMPLETE ARCHITECTURE MAP

## 1.1 Codebase Statistics

| Metric | Count |
|--------|-------|
| **Total Dart Files** | 1,008 |
| **Total Directories** | 159 |
| **Screen Files** | 248 |
| **Service Files** | 261 |
| **Widget Files** | 100+ |
| **Model Files** | 80+ |
| **Provider Files** | 35+ |

---

## 1.2 Top-Level Directory Structure

```
lib/
├── app.dart                          # Main app entry point
├── main.dart                         # Flutter bootstrap
├── firebase_options.dart             # Firebase configuration
│
├── config/                           # Configuration files
│   ├── ai_config.dart               # AI model configuration
│   ├── environment_config.dart      # Environment variables
│   ├── responsive_typography.dart   # Typography scaling
│   └── firebase_remote_config.dart  # Remote config
│
├── core/                             # Core utilities
│   ├── providers/                   # Provider factory
│   │   └── optimized_providers.dart # Central provider registration
│   ├── result/                      # Result type wrapper
│   └── utils/                       # Shared utilities
│
├── models/                           # Data models (80+ files)
│   ├── flashcard.dart              # Flashcard model with SRS
│   ├── exam.dart                   # Exam & ExamQuestion models
│   ├── course.dart                 # Course model
│   ├── user.dart                   # User model
│   ├── gamification.dart           # XP, levels, achievements
│   ├── marketplace/                # Marketplace models
│   ├── podcast/                    # Podcast models
│   └── analytics/                  # Analytics models
│
├── navigation/                       # Navigation system
│   └── app_router.dart             # Central route definitions
│
├── providers/                        # State management (35+ files)
│   ├── auth_provider.dart          # Authentication state
│   ├── theme_provider.dart         # Theme management
│   ├── gradient_theme_provider.dart # Gradient themes
│   ├── study_provider.dart         # Study sessions
│   ├── exam_provider.dart          # Exams
│   ├── flashcards_provider.dart    # Flashcards
│   └── ...                         # 30+ more providers
│
├── screens/                          # UI screens (248 files)
│   ├── dashboard/                  # Main dashboard
│   ├── study/                      # Study features
│   ├── exams/                      # Exam system
│   ├── review/                     # Retention/review
│   ├── retention/                  # Spaced repetition
│   ├── battle/                     # Quiz battles
│   ├── ai_tutor/                   # AI tutoring
│   ├── podcast/                    # Podcast generator
│   ├── marketplace/                # Note marketplace
│   ├── timetable/                  # Schedule management
│   ├── gamification/               # XP & achievements
│   ├── settings/                   # App settings
│   └── ...                         # 15+ more screen categories
│
├── services/                         # Business logic (261 files)
│   ├── ai/                         # AI services
│   │   └── claude_service.dart    # Claude Sonnet 4.5
│   ├── gemini_service.dart         # Imagen 3 + Veo 3
│   ├── exam_service.dart           # Exam operations
│   ├── flashcards_service.dart     # Flashcard operations
│   ├── spaced_repetition_service.dart # SM-2 algorithm
│   └── ...                         # 250+ more services
│
├── widgets/                          # Reusable widgets (100+ files)
│   ├── navigation/                 # Navigation widgets
│   │   ├── glassmorphic_bottom_nav.dart # Main nav bar
│   │   └── main_navigation_wrapper.dart
│   ├── ui/                         # UI components
│   │   ├── glass_card.dart        # Glassmorphic cards
│   │   └── ...
│   ├── study/                      # Study widgets
│   ├── exams/                      # Exam widgets
│   └── ...                         # 20+ widget categories
│
└── theme/                            # Theming
    └── app_theme.dart               # Theme definitions
```

---

## 1.3 Feature-to-File Mapping

### 📚 STUDY SYSTEM
| Feature | Primary Files |
|---------|--------------|
| Study Screen | `lib/screens/study/study_screen.dart` |
| Subject Selection | `lib/screens/study/subjects_screen.dart` |
| Flashcard Sessions | `lib/screens/study/flashcard_session_screen.dart` |
| Flashcard Player | `lib/screens/study/flashcard_player_screen.dart` |
| Add Subject | `lib/screens/study/add_subject_screen.dart` |
| Study Provider | `lib/providers/study_provider.dart` |
| Flashcard Provider | `lib/providers/flashcards_provider.dart` |
| Study Service | `lib/services/study_service.dart` |
| Flashcard Model | `lib/models/flashcard.dart` |

### 📝 EXAM SYSTEM
| Feature | Primary Files |
|---------|--------------|
| Exams Screen | `lib/screens/exams/exams_screen.dart` |
| Exam Taking | `lib/screens/exams/exam_taking_screen.dart` |
| Exam Results | `lib/screens/exams/exam_results_screen.dart` |
| Exam Management | `lib/screens/exams/exam_management_screen.dart` |
| Proctored Exam | `lib/screens/exams/proctored_exam_screen.dart` |
| Exam Provider | `lib/providers/exam_provider.dart` |
| Exam Service | `lib/services/exam_service.dart` |
| Exam Model | `lib/models/exam.dart` |

### 🔄 REVIEW/RETENTION SYSTEM
| Feature | Primary Files |
|---------|--------------|
| Review Screen | `lib/screens/retention/retention_review_screen.dart` |
| Review Session | `lib/screens/review/review_session_screen.dart` |
| Failed Questions | `lib/screens/review/failed_questions_flashcard_screen.dart` |
| Spaced Repetition | `lib/services/spaced_repetition_service.dart` |
| Review Provider | `lib/providers/review_provider.dart` |
| Weak Spot Analysis | `lib/models/analytics/weak_spot_analysis.dart` |

### 🤖 AI TUTOR SYSTEM
| Feature | Primary Files |
|---------|--------------|
| AI Tutor Main | `lib/screens/ai_tutor/ai_tutor_main_screen.dart` |
| Practice Session | `lib/screens/ai_tutor/practice_session_screen.dart` |
| Voice Chat | `lib/screens/ai_tutor/live_voice_chat_screen.dart` |
| Image Analysis | `lib/screens/ai_tutor/image_analysis_screen.dart` |
| Problem Solving | `lib/screens/ai_tutor/problem_solving_screen.dart` |
| Claude Service | `lib/services/ai/claude_service.dart` |
| AI Tutor Provider | `lib/providers/ai_tutor_provider.dart` |

### 🎙️ PODCAST SYSTEM
| Feature | Primary Files |
|---------|--------------|
| Podcast Generator | `lib/screens/podcast/enhanced_podcast_generator_screen.dart` |
| Podcast Player | `lib/screens/podcast/enhanced_podcast_player_screen.dart` |
| Podcast Library | `lib/screens/podcast/podcast_library_screen.dart` |
| Podcast Analytics | `lib/screens/podcast/podcast_analytics_screen.dart` |
| Podcast Model | `lib/models/podcast/podcast.dart` |

### ⚔️ BATTLE SYSTEM
| Feature | Primary Files |
|---------|--------------|
| Battle Main | `lib/screens/battle/battle_main_screen.dart` |
| Battle Discovery | `lib/screens/battle/battle_discovery_screen.dart` |
| Battle Screen | `lib/screens/battle/enhanced_battle_screen.dart` |
| Battle Results | `lib/screens/battle/enhanced_battle_results_screen.dart` |
| Create Battle | `lib/screens/battle/create_battle_wizard_screen.dart` |
| Team Formation | `lib/screens/teams/team_formation_screen.dart` |
| Battle Provider | `lib/providers/battle_provider.dart` |
| Battle Service | `lib/services/battle_service.dart` |

### 🏆 GAMIFICATION SYSTEM
| Feature | Primary Files |
|---------|--------------|
| Gamification Screen | `lib/screens/gamification/gamification_screen.dart` |
| Achievements | `lib/screens/achievements/achievements_screen.dart` |
| Skill Trees | `lib/screens/gamification/skill_trees_screen.dart` |
| Gamification Provider | `lib/providers/gamification_provider.dart` |
| Gamification Model | `lib/models/gamification.dart` |

### 🛒 MARKETPLACE SYSTEM
| Feature | Primary Files |
|---------|--------------|
| Marketplace Home | `lib/screens/marketplace/marketplace_home_screen.dart` |
| Item Detail | `lib/screens/marketplace/item_detail_screen.dart` |
| Publish Note | `lib/screens/marketplace/publish_note_screen.dart` |
| Shopping Cart | `lib/screens/marketplace/shopping_cart_screen.dart` |
| My Earnings | `lib/screens/marketplace/my_earnings_screen.dart` |
| Marketplace Model | `lib/models/marketplace/marketplace_item.dart` |

---

# 📱 PHASE 2: BOTTOM NAVIGATION DEEP DIVE

## 2.1 Navigation Structure

```
┌─────────────────────────────────────────────────────────────────┐
│                    GlassmorphicBottomNav                        │
│  ┌──────┐  ┌──────┐  ┌──────┐  ┌──────┐  ┌──────┐  ┌──────┐   │
│  │ Home │  │Study │  │Podcast│ │AI Tutor│ │ Exams│  │Review│   │
│  │  🏠  │  │  📚  │  │  🎙️  │  │  🧠  │  │  📝  │  │  📖  │   │
│  └──────┘  └──────┘  └──────┘  └──────┘  └──────┘  └──────┘   │
└─────────────────────────────────────────────────────────────────┘
```

### Navigation Routes (from `app_router.dart`):

| Button | Route | Screen | Description |
|--------|-------|--------|-------------|
| **Home** | `/dashboard` | `DashboardScreen` | Main dashboard with widgets |
| **Study** | `/study` | `StudyScreen` | Flashcard study sessions |
| **Podcast** | `/podcast` | `EnhancedPodcastGeneratorScreen` | AI podcast generation |
| **AI Tutor** | `/ai-tutor/main` | `AITutorMainScreen` | AI tutoring hub |
| **Exams** | `/exams` | `ExamsScreen` | Practice & timed exams |
| **Review** | `/review` | `RetentionReviewScreen` | Spaced repetition review |

---

## 2.2 HOME TAB - Dashboard Deep Dive

**File**: `lib/screens/dashboard/dashboard_screen.dart` (756 lines)

### Dashboard Structure:

```dart
Stack(
  children: [
    GradientScaffold(
      body: RefreshIndicator(
        child: SingleChildScrollView(
          children: [
            // User Greeting & Level
            _buildHeaderSection(),
            
            // XP Progress & Daily Goals
            _buildXPProgressCard(),
            
            // Study Streak Widget
            _buildStreakWidget(),
            
            // XP Decay Warnings
            XPDecayWarnings(userId: userId),
            
            // Weak Spot Alerts
            WeakSpotAlerts(userId: userId),
            
            // Battle Suggestions
            BattleSuggestions(userId: userId),
            
            // Mastery Visualization
            MasteryVisualization(userId: userId),
            
            // Subject XP Cards Grid
            SubjectXPCards(userId: userId),
            
            // Friend Activity Feed
            FriendActivity(userId: userId),
            
            // Marketplace Earnings
            MarketplaceEarnings(userId: userId),
            
            // Gamification Dashboard
            GamificationDashboard(userId: userId),
            
            // Bottom padding for nav bar
            SizedBox(height: 100),
          ],
        ),
      ),
    ),
    // Floating Action Buttons
    FloatingJournalButton(),
    FloatingAIButton(),
    // Bottom Navigation
    GlassmorphicBottomNav(currentRoute: dashboardRoute),
  ],
)
```

### Dashboard Data Sources:
- **Dashboard2Service**: Main data loader
- **UserProvider**: User profile & XP
- **GamificationProvider**: Achievements, streaks
- **StudyProvider**: Recent sessions
- **ExamProvider**: Upcoming exams

---

## 2.3 STUDY TAB Deep Dive

**File**: `lib/screens/study/study_screen.dart` (277 lines)

### Study Screen Flow:

```
┌─────────────────────────────────────────────────────────────────┐
│                         STUDY SCREEN                            │
├─────────────────────────────────────────────────────────────────┤
│  ┌─────────────────────────────────────────────────────────┐   │
│  │              QUICK START SECTION                         │   │
│  │  "Start a study session with AI-generated flashcards"    │   │
│  │              [Start Study Session]                       │   │
│  └─────────────────────────────────────────────────────────┘   │
│                                                                 │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │              STUDY SUBJECTS (Grid)                       │   │
│  │  ┌──────────┐  ┌──────────┐  ┌──────────┐             │   │
│  │  │  Math    │  │ Physics  │  │ Biology  │              │   │
│  │  │  📐      │  │  ⚡      │  │  🧬      │              │   │
│  │  │ 5 topics │  │ 3 topics │  │ 8 topics │              │   │
│  │  └──────────┘  └──────────┘  └──────────┘             │   │
│  └─────────────────────────────────────────────────────────┘   │
│                                                                 │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │              RECENT SESSIONS                             │   │
│  │  📚 Physics - Wave Motion (2h ago) - 85%                │   │
│  │  📚 Math - Calculus (Yesterday) - 92%                   │   │
│  └─────────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────────┘
```

### Study Screen Components:
| Component | Purpose |
|-----------|---------|
| `SubjectSelectionCard` | Subject cards in grid |
| `StudySessionCard` | Recent session cards |
| `RecentSessionsList` | Session history list |
| `LoadingButton` | Action buttons with state |

### Study Session Flow:

```
User taps "Start Study Session"
         │
         ▼
┌──────────────────────┐
│ _showSubjectDialog() │  ← User selects subject
└──────────────────────┘
         │
         ▼
┌──────────────────────┐
│ StudyProvider.       │
│ startStudySession()  │  ← Creates session in Firestore
└──────────────────────┘
         │
         ▼
┌──────────────────────┐
│ FlashcardSessionScreen│  ← Navigate with sessionId
│ /study/session       │
└──────────────────────┘
         │
         ▼
┌──────────────────────┐
│ AI generates         │  ← Claude creates flashcards
│ flashcards for topic │
└──────────────────────┘
         │
         ▼
┌──────────────────────┐
│ User reviews cards   │  ← Rate: Again/Hard/Good/Easy
│ with SRS ratings     │
└──────────────────────┘
         │
         ▼
┌──────────────────────┐
│ Update spaced        │  ← SM-2 algorithm updates
│ repetition data      │     nextReviewDate
└──────────────────────┘
```

---

## 2.4 EXAMS TAB Deep Dive

**File**: `lib/screens/exams/exams_screen.dart` (375 lines)

### Exams Screen Tabs:

```
┌─────────────────────────────────────────────────────────────────┐
│                         EXAMS SCREEN                            │
├─────────────────────────────────────────────────────────────────┤
│     [Practice]      [Upcoming]      [History]                   │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  PRACTICE TAB:                                                  │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │              QUICK PRACTICE                              │   │
│  │  "Take a practice exam to test your knowledge"           │   │
│  │              [Generate Practice Exam]                    │   │
│  └─────────────────────────────────────────────────────────┘   │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │              SUBJECT-BASED EXAMS (Grid)                  │   │
│  │  ┌──────────┐  ┌──────────┐  ┌──────────┐             │   │
│  │  │  Math    │  │ Physics  │  │ Biology  │              │   │
│  │  │  20 Qs   │  │  15 Qs   │  │  25 Qs   │              │   │
│  │  │  30 min  │  │  25 min  │  │  40 min  │              │   │
│  │  └──────────┘  └──────────┘  └──────────┘             │   │
│  └─────────────────────────────────────────────────────────┘   │
│                                                                 │
│  UPCOMING TAB:                                                  │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │  📅 Physics Midterm - Tomorrow 2:00 PM                  │   │
│  │  📅 Math Final - Friday 10:00 AM                        │   │
│  └─────────────────────────────────────────────────────────┘   │
│                                                                 │
│  HISTORY TAB:                                                   │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │  ✅ Physics Quiz - 85% - Oct 15                         │   │
│  │  ❌ Math Test - 62% - Oct 10                            │   │
│  └─────────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────────┘
```

### Exam Question Types:
| Type | Description |
|------|-------------|
| `multiple_choice` | 4 options, 1 correct |
| `true_false` | Boolean answer |
| `short_answer` | Text input |
| `essay` | Long-form with rubric |
| `code` | Programming with test cases |
| `math` | LaTeX formula support |
| `matching` | Match pairs |
| `fill_blank` | Complete the sentence |

### Exam Taking Flow:

```
User starts exam
       │
       ▼
┌────────────────────┐
│ ExamTakingScreen   │
│ - Timer starts     │
│ - Questions load   │
└────────────────────┘
       │
       ▼
┌────────────────────┐
│ Answer questions   │
│ - Navigate freely  │
│ - Flag for review  │
└────────────────────┘
       │
       ▼
┌────────────────────┐
│ Submit exam        │
│ - Auto-grade MCQ   │
│ - AI grade essays  │
└────────────────────┘
       │
       ▼
┌────────────────────┐
│ ExamResultsScreen  │
│ - Score breakdown  │
│ - Explanations     │
│ - Weak spots       │
└────────────────────┘
```

---

## 2.5 REVIEW TAB Deep Dive

**File**: `lib/screens/retention/retention_review_screen.dart` (800+ lines)

### Review Screen Tabs:

```
┌─────────────────────────────────────────────────────────────────┐
│                    REVIEW & RETENTION                           │
├─────────────────────────────────────────────────────────────────┤
│  [Weak Spots] [Failed Exams] [Due Today] [Mastery] [Notes]     │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  WEAK SPOTS TAB:                                                │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │  📊 Performance Overview                                 │   │
│  │  Average: 72%  |  Highest: 95%  |  Lowest: 45%          │   │
│  │  Trend: IMPROVING ↗ (+8%)                               │   │
│  └─────────────────────────────────────────────────────────┘   │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │  📚 Study Patterns (Last 30 Days)                       │   │
│  │  Total: 24 hours  |  Active Days: 18                    │   │
│  │  Peak Time: 8 PM  |  Most Studied: Physics              │   │
│  └─────────────────────────────────────────────────────────┘   │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │  🎯 Weak Spots                                          │   │
│  │  ┌─────────────────────────────────────────────┐       │   │
│  │  │ 🔴 CRITICAL - Calculus > Integration        │       │   │
│  │  │    Mastery: 35%  |  12/24 correct           │       │   │
│  │  │    Last reviewed: 5 days ago                │       │   │
│  │  │    [Practice Now]                           │       │   │
│  │  └─────────────────────────────────────────────┘       │   │
│  └─────────────────────────────────────────────────────────┘   │
│                                                                 │
│  FAILED EXAMS TAB:                                              │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │  ❌ Physics > Wave Motion                                │   │
│  │     Failed on: Oct 10, 2024                              │   │
│  │     [View Flashcards] [AI Practice]                      │   │
│  └─────────────────────────────────────────────────────────┘   │
│                                                                 │
│  DUE TODAY TAB:                                                 │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │  📅 Spaced Repetition Items Due                         │   │
│  │  • Physics - Electromagnetic Waves [Review]             │   │
│  │  • Math - Derivatives [Review]                          │   │
│  └─────────────────────────────────────────────────────────┘   │
│                                                                 │
│  MASTERY TAB:                                                   │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │  Topic Mastery Levels                                   │   │
│  │  Biology - Cell Division    ████████░░ 80% Advanced    │   │
│  │  Physics - Mechanics        ██████░░░░ 60% Intermediate│   │
│  │  Math - Algebra             ████░░░░░░ 40% Beginner    │   │
│  └─────────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────────┘
```

### Spaced Repetition (SM-2) Algorithm:

```dart
// From lib/services/spaced_repetition_service.dart

// Card Rating → Next Review Interval
CardRating.again  → 1 minute    // Failed, review immediately
CardRating.hard   → 10 minutes  // Difficult, short interval
CardRating.good   → 1-6+ days   // Based on repetition count
CardRating.easy   → 4-9+ days   // Longer intervals, bonus

// Ease Factor adjustment
again: easeFactor - 0.20 (min 1.3)
hard:  easeFactor - 0.15 (min 1.3)
good:  no change
easy:  easeFactor + 0.15 (max 2.5)

// Interval calculation
interval = previous_interval × easeFactor
```

---

# 🤖 PHASE 3: AI INTEGRATION MAP

## 3.1 AI Model Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                    FLAIRE AI SYSTEM                             │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  ┌───────────────────────────────────────────────────────────┐ │
│  │           PRIMARY AI: Claude Sonnet 4.5                   │ │
│  │           Model: claude-sonnet-4-20250514                 │ │
│  │           Purpose: Reasoning, Tutoring, Content Gen       │ │
│  │           Cost: $3/1M input, $15/1M output tokens        │ │
│  └───────────────────────────────────────────────────────────┘ │
│                          │                                      │
│                          ▼                                      │
│  ┌───────────────────────────────────────────────────────────┐ │
│  │                    USAGE AREAS                            │ │
│  │  • AI Tutor conversations                                 │ │
│  │  • Flashcard generation                                   │ │
│  │  • Exam question generation                               │ │
│  │  • Essay grading                                          │ │
│  │  • Learning path creation                                 │ │
│  │  • Weak spot analysis                                     │ │
│  │  • Practice question generation                           │ │
│  │  • Podcast script writing                                 │ │
│  └───────────────────────────────────────────────────────────┘ │
│                                                                 │
│  ┌───────────────────────────────────────────────────────────┐ │
│  │         MEDIA GENERATION: Gemini (Google)                 │ │
│  ├───────────────────────────────────────────────────────────┤ │
│  │                                                           │ │
│  │  IMAGE GENERATION: Imagen 3                               │ │
│  │  Model: imagen-3.0-generate-002                           │ │
│  │  Purpose: Diagrams, illustrations, visualizations         │ │
│  │  Cost: ~$0.02 per image                                   │ │
│  │  Aspect Ratios: 1:1, 16:9, 9:16, 21:9                    │ │
│  │                                                           │ │
│  │  VIDEO GENERATION: Veo 3                                  │ │
│  │  Model: veo-3.0-generate-preview                          │ │
│  │  Purpose: Educational demos, concept visualizations       │ │
│  │  Cost: ~$0.05 per video                                   │ │
│  │  Duration: 2-16 seconds                                   │ │
│  │  Generation Time: 2-10 minutes                            │ │
│  │                                                           │ │
│  └───────────────────────────────────────────────────────────┘ │
│                                                                 │
│  ┌───────────────────────────────────────────────────────────┐ │
│  │              FALLBACK: OpenAI GPT-4                       │ │
│  │              Model: gpt-4-turbo-2024-04-09               │ │
│  │              Purpose: Backup if Claude unavailable        │ │
│  └───────────────────────────────────────────────────────────┘ │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
```

## 3.2 AI Service Files

| Service | File | Purpose |
|---------|------|---------|
| Claude Service | `lib/services/ai/claude_service.dart` | Primary AI chat & reasoning |
| Gemini Service | `lib/services/gemini_service.dart` | Imagen 3 + Veo 3 media gen |
| AI Config | `lib/config/ai_config.dart` | Model configs & API keys |
| AI Analytics | `lib/services/analytics/ai_analytics_service.dart` | AI usage tracking |

## 3.3 AI Integration Points

### Flashcard Generation
```
User uploads document
        │
        ▼
DocumentProvider.uploadDocument()
        │
        ▼
AI extracts key concepts (Claude)
        │
        ▼
AI generates flashcards with:
  - Front (question/term)
  - Back (answer/definition)
  - Hints
  - Tags
  - Difficulty rating
        │
        ▼
Flashcards saved to Firestore
```

### Exam Generation
```
User requests practice exam
        │
        ▼
ExamProvider.generateWeeklyExam()
        │
        ▼
Claude generates questions:
  - Multiple choice
  - True/false
  - Short answer
  - Essay (with rubric)
        │
        ▼
Each question includes:
  - Question text
  - Options (if applicable)
  - Correct answer
  - Explanation
  - Difficulty
  - Topic tags
```

### AI Tutor Conversation
```
User asks question
        │
        ▼
AITutorProvider.sendMessage()
        │
        ▼
Claude processes with context:
  - User's learning history
  - Current subject
  - Previous conversation
  - Weak spots
        │
        ▼
Response includes:
  - Explanation
  - Examples
  - Related concepts
  - Practice suggestions
```

### Image Generation (Diagrams)
```
User requests diagram
        │
        ▼
GeminiService.generateImage()
        │
        ▼
Imagen 3 creates:
  - Labeled diagrams
  - Flowcharts
  - Concept maps
  - Illustrations
        │
        ▼
Returns base64 image data
```

---

# 📊 PHASE 4: DATA FLOW VISUALIZATION

## 4.1 Firebase Data Structure

```
Firestore Database
│
├── users/
│   └── {userId}/
│       ├── profile: { name, email, level, xp, streak... }
│       ├── subjects/
│       │   └── {subjectId}: { name, topics, progress... }
│       ├── flashcards/
│       │   └── {flashcardId}: { front, back, nextReviewDate... }
│       ├── exams/
│       │   └── {examId}: { questions, score, analysis... }
│       ├── study_sessions/
│       │   └── {sessionId}: { duration, cardsReviewed... }
│       ├── spaced_repetition/
│       │   └── {itemId}: { interval, easeFactor, nextDue... }
│       ├── achievements/
│       │   └── {achievementId}: { unlocked, progress... }
│       └── settings/
│           └── preferences: { theme, notifications... }
│
├── courses/
│   └── {courseId}: { title, chapters, documents... }
│
├── battles/
│   └── {battleId}: { players, questions, scores... }
│
├── tournaments/
│   └── {tournamentId}: { participants, rounds... }
│
├── groups/
│   └── {groupId}: { members, messages, events... }
│
├── marketplace/
│   └── items/
│       └── {itemId}: { seller, price, downloads... }
│
└── podcasts/
    └── {podcastId}: { title, audio, transcript... }
```

## 4.2 User Data Journey

```
┌─────────────────────────────────────────────────────────────────┐
│                       USER DATA FLOW                            │
└─────────────────────────────────────────────────────────────────┘

     ┌──────────┐
     │  User    │
     │  Action  │
     └────┬─────┘
          │
          ▼
┌─────────────────┐     ┌─────────────────┐     ┌─────────────────┐
│   UI Screen     │────▶│   Provider      │────▶│   Service       │
│                 │     │   (State)       │     │   (Logic)       │
└─────────────────┘     └─────────────────┘     └─────────────────┘
                                                        │
                                                        ▼
                                               ┌─────────────────┐
                                               │   Firebase      │
                                               │   Firestore     │
                                               └─────────────────┘
                                                        │
                                                        ▼
                                               ┌─────────────────┐
                                               │   AI Services   │
                                               │   (if needed)   │
                                               └─────────────────┘
```

---

# 🎮 PHASE 5: GAMIFICATION SYSTEM

## 5.1 XP & Leveling System

```dart
// From lib/models/gamification.dart

XP Sources:
├── Study Session Completed    → 50-200 XP (based on duration)
├── Flashcard Reviewed         → 10-50 XP (based on rating)
├── Exam Completed             → 100-500 XP (based on score)
├── Battle Won                 → 150-300 XP
├── Achievement Unlocked       → 100-1000 XP
├── Daily Streak               → 50 × streak_days XP
└── Friend Activity            → 25 XP per interaction

Level Formula:
level = floor(sqrt(totalXP / 100))

XP to Next Level:
xpNeeded = (currentLevel + 1)² × 100 - totalXP
```

## 5.2 Achievement Categories

| Category | Examples |
|----------|----------|
| **Study** | First Flashcard, 100 Cards Reviewed, Study Streak 7 |
| **Exams** | First Exam, Perfect Score, Exam Master (10 passed) |
| **Battles** | First Battle, 10 Wins, Tournament Champion |
| **Social** | First Friend, Group Leader, Top Contributor |
| **Progress** | Level 5, Level 10, Level 25, Level 50 |
| **Mastery** | Subject Expert, All Topics 80%+, Completionist |

## 5.3 XP Decay System

```
XP decay prevents gaming and encourages consistent study:

Days Inactive  │  XP Decay
───────────────┼───────────
0-2 days       │  0%
3-5 days       │  5% per day
6-10 days      │  10% per day
10+ days       │  15% per day (max 50% total)

Dashboard shows warnings when decay is imminent.
```

---

# 🔄 PHASE 6: COMPLETE USER JOURNEY

## Day 1: Onboarding

```
1. User downloads FLAIRE
2. OptimizedOnboardingScreen guides setup:
   - Create account (Email/Phone/Google)
   - Select subjects of interest
   - Upload first document (optional)
   - Set study goals
3. Dashboard welcomes user with tutorial tooltips
```

## Day 2-7: Core Loop

```
MORNING:
├── Dashboard shows "Due Today" items
├── User reviews spaced repetition cards
└── XP earned, streak maintained

AFTERNOON:
├── User starts study session on weak topic
├── AI generates new flashcards
├── User rates cards (Again/Hard/Good/Easy)
└── SM-2 schedules next reviews

EVENING:
├── Take practice exam
├── Review wrong answers
├── Weak spots auto-detected
├── AI creates remedial flashcards
└── XP & achievements update
```

## Ongoing Engagement

```
WEEKLY:
├── Weekly exam auto-generated
├── Progress analytics updated
├── Podcast generated for review
└── Skill tree progress

SOCIAL:
├── Battle friends/strangers
├── Join study groups
├── Compete in tournaments
├── Share marketplace notes

GAMIFICATION:
├── Level up milestones
├── Achievement hunting
├── Leaderboard climbing
└── Streak maintenance
```

---

# 🔌 PHASE 7: EXTERNAL INTEGRATIONS

## Payment Systems

| Provider | Purpose | Status |
|----------|---------|--------|
| **Stripe** | Subscriptions, marketplace purchases | Configured |
| **Flutterwave** | African payment support | Configured |

## Firebase Services

| Service | Usage |
|---------|-------|
| **Authentication** | Email, Phone, Google, Apple sign-in |
| **Firestore** | Primary database |
| **Cloud Storage** | Document & media storage |
| **Cloud Functions** | Backend logic (exam grading, notifications) |
| **FCM** | Push notifications |
| **Analytics** | Usage tracking |
| **Crashlytics** | Error reporting |
| **Remote Config** | Feature flags |

## Third-Party APIs

| API | Purpose |
|-----|---------|
| **Anthropic Claude** | Primary AI (text generation) |
| **Google Gemini** | Media generation (Imagen 3, Veo 3) |
| **OpenAI** | Fallback AI |
| **PDF.co** | PDF processing |
| **CloudConvert** | Document conversion |
| **YouTube** | Educational video integration |

---

# 📱 PHASE 8: THEME SYSTEM

## Theme Architecture

```dart
// Theme Providers:
├── ThemeProvider (dark/light mode)
│   └── Syncs with GradientThemeProvider
│
└── GradientThemeProvider (gradient themes)
    └── Different gradients for each feature:
        ├── dashboard: Purple → Blue
        ├── study: Pink → Red
        ├── exam: Green → Teal
        ├── review: Orange → Yellow
        └── battle: Blue → Purple
```

## Theme Selection Flow

```
SettingsScreen
     │
     ▼
AppearanceSettingsScreen
     │
     ├── Dark/Light toggle → ThemeProvider.toggleTheme()
     │                              │
     │                              ▼
     │                       GradientThemeProvider.syncWithTheme()
     │
     └── Gradient selection → GradientThemeProvider.setPreset()
```

---

# 🔒 PHASE 9: SECURITY & CONFIGURATION

## Environment Variables (.env.development)

```env
# Firebase
FIREBASE_API_KEY=...
FIREBASE_AUTH_DOMAIN=...
FIREBASE_PROJECT_ID=...
FIREBASE_STORAGE_BUCKET=...

# AI Services
CLAUDE_API_KEY=...
GEMINI_API_KEY=...
OPENAI_API_KEY=...

# Payment
STRIPE_PUBLISHABLE_KEY=...
STRIPE_SECRET_KEY=...
FLUTTERWAVE_PUBLIC_KEY=...

# Document Processing
PDF_CO_API_KEY=...
CLOUDCONVERT_API_KEY=...
```

## Security Measures

- ✅ All API keys in `.env.development`
- ✅ `.env.development` in `.gitignore`
- ✅ Firebase rules for data access
- ✅ Authentication required for all operations
- ✅ Rate limiting on AI calls

---

# 📈 SUMMARY STATISTICS

## Feature Completeness

| Feature Area | Screens | Services | Completion |
|--------------|---------|----------|------------|
| Study System | 8 | 5 | 100% |
| Exam System | 6 | 4 | 100% |
| Review System | 4 | 3 | 100% |
| AI Tutor | 5 | 3 | 100% |
| Battles | 10 | 4 | 100% |
| Gamification | 4 | 2 | 100% |
| Marketplace | 8 | 3 | 100% |
| Podcast | 5 | 2 | 100% |
| Settings | 15 | 0 | 100% |
| Social | 6 | 3 | 100% |

## AI Model Usage

| Model | Purpose | File |
|-------|---------|------|
| Claude Sonnet 4.5 | Text/Reasoning | `claude_service.dart` |
| Imagen 3 | Images/Diagrams | `gemini_service.dart` |
| Veo 3 | Videos | `gemini_service.dart` |
| GPT-4 Turbo | Fallback | `ai_config.dart` |

## Total Route Count: 100+

All routes defined in `lib/navigation/app_router.dart`

---

*Document generated by Claude - Last updated: Session Date*
*FLAIRE v1.0.0 - Complete Application Architecture*
