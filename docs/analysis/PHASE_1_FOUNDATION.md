# Phase 1 — Project Foundation Analysis

Date: 2025-10-12

This document captures the entry points, dependencies, configuration, and initialization flow for the Flaire Flutter app.

## 1) pubspec.yaml — Dependencies and Assets

SDK:
- Dart SDK: ">=3.0.0 <4.0.0"
- Flutter: uses Material 3 themes; multiple federated plugins

Assets declared:
- assets/images/
- assets/icons/
- assets/animations/
- assets/sounds/

### Dependency map (purpose per package)

- Core/Framework
  - flutter: Flutter SDK
  - cupertino_icons: iOS-styled icons

- State Management
  - provider: App-wide state via ChangeNotifier/Provider

- Configuration/Env
  - flutter_dotenv: Load .env.* at runtime

- Firebase Suite
  - firebase_core: Core initialization
  - firebase_auth: Authentication
  - cloud_firestore: Firestore database
  - firebase_storage: Cloud Storage
  - firebase_database: Realtime Database
  - firebase_analytics: Analytics events
  - firebase_crashlytics: Crash reporting
  - firebase_messaging: Push notifications
  - cloud_functions: Callable functions

- Google Sign-in
  - google_sign_in: OAuth sign-in

- UI & Media
  - google_fonts: Inter and others
  - flutter_svg: Render SVG assets
  - cached_network_image: Image caching
  - flutter_animate, shimmer, lottie: Animations and skeletons

- Routing
  - go_router: Declarative routing (note: current app uses custom onGenerateRoute; go_router present but not wired yet)

- Networking
  - http, dio: REST clients
  - retrofit: Typed API clients (codegen with build_runner)
  - web_socket_channel: Realtime websockets

- JSON/Codegen
  - json_annotation, json_serializable, build_runner: Model serialization

- Local Storage
  - hive, hive_flutter: Local key-value store
  - shared_preferences: Simple key-value

- Audio/Voice
  - audioplayers: Playback
  - speech_to_text: STT
  - flutter_tts: TTS
  - record (+ dependency_overrides for record_linux): Voice recording

- Device/Platform
  - connectivity_plus: Network state
  - flutter_local_notifications, timezone, permission_handler: Local notifications and scheduling
  - package_info_plus, device_info_plus: App/device info

- Files & Imaging
  - file_picker, path_provider, image_picker: File IO & picking
  - image: Image processing
  - pdf: PDF creation/manipulation

- AI/ML
  - google_mlkit_text_recognition, google_mlkit_face_detection: On-device ML
  - google_generative_ai: Gemini client

- Utilities
  - intl: Localization/formatting
  - uuid: ID generation
  - path, mime: File path & MIME utils
  - url_launcher: External URLs
  - qr_flutter: QR generation
  - fl_chart: Charts
  - share_plus: Sharing
  - encrypt, crypto, archive: Security/crypto and archiving

- Testing/Dev
  - flutter_test, test, mockito: Testing
  - flutter_lints: Lints
  - flutter_launcher_icons: App icon generation


## 2) App Entry and Initialization

Primary entry: `lib/main.dart`

Sequence (happy path):
1) Ensure Flutter bindings
2) Load environment file: `.env.development` via flutter_dotenv
3) Initialize global error handler: `GlobalErrorHandler().initialize()`
4) Validate environment variables: `EnvironmentConfig.validate()`
5) Initialize Firebase: `FirebaseConfig.initialize()` (core services + analytics/crashlytics/messaging)
6) Initialize Hive: `Hive.initFlutter()`
7) Construct and initialize core services:
   - NotificationService, OfflineService, AnalyticsService, ErrorTrackingService, SoundService
8) runApp(FlaireApp)

`lib/app.dart` wires the widget tree:
- MultiProvider sets up:
  - Core: AuthProvider, UserProvider, ThemeProvider, GradientThemeProvider
  - Services: ChatGPTServiceV2, DatabaseService, PDFProcessingService, IntegrationService, SoundService, PerformanceService, UIIntegrationService, AIService, EnhancedBattleService, StudyMaterialsService, GradingService, XPService, PracticeModeService, TournamentService, SpectatorService, AdvancedAIService, EnhancedGamificationService, MobileFirstService, AudioLearningService, EnhancedSocialService, AccessibilityService, MultilingualService, OfflineModeService, AdvancedStudyToolsService, MemoryTechniquesService
  - Feature providers: StudyProvider, ExamProvider, ReviewProvider, AnalyticsProvider, ChatProvider, DocumentProvider, TimetableProvider, AchievementProvider, NotificationProvider, EnhancedBattleProvider, BattleProvider
- AIRouter composed from OpenAI (via ChatGPTServiceV2) and conditionally Gemini/Claude backends using keys from `EnvironmentConfig`
- MaterialApp:
  - `theme`/`darkTheme`: from `config/theme.dart`
  - `themeMode`: from ThemeProvider
  - `onGenerateRoute`: `navigation/app_router.dart`
  - `builder`: wraps child with `ErrorBoundary`
  - `home`: `AppInitializer`

`AppInitializer` performs runtime init:
- Initializes PerformanceService, SoundService, AccessibilityService, MultilingualService, OfflineModeService, MobileFirstService, AdvancedStudyToolsService, MemoryTechniquesService
- Initializes AuthProvider and NotificationProvider
- Renders loading and error UI, then transitions to `AppNavigator`

`AppNavigator` decides first screen:
- If AuthProvider.isLoading => loading
- If not authenticated => `LoginScreen`
- If onboarding not completed => `OnboardingScreen`
- Else => `MainNavigationWrapper` (main app shell)

### Initialization flow diagram

```mermaid
flowchart TD
    A[main()] --> B[load .env.development]
    B --> C[GlobalErrorHandler.initialize]
    C --> D[EnvironmentConfig.validate]
    D --> E[FirebaseConfig.initialize]
    E --> F[Hive.initFlutter]
    F --> G[Instantiate core services]
    G --> H[initialize() each service]
    H --> I[runApp(FlaireApp)]
    I --> J[MultiProvider wiring]
    J --> K[MaterialApp + AppInitializer]
    K --> L[Initialize services/providers]
    L --> M[AppNavigator]
    M --> |unauth| N[LoginScreen]
    M --> |needs onboarding| O[OnboardingScreen]
    M --> |ready| P[MainNavigationWrapper]
```


## 3) Global Configuration Summary

Environment (`lib/config/environment_config.dart`):
- Reads from compile-time `String.fromEnvironment` with dotenv fallbacks
- Required: FIREBASE_PROJECT_ID, FIREBASE_API_KEY, FIREBASE_AUTH_DOMAIN, FIREBASE_STORAGE_BUCKET, OPENAI_API_KEY, ENCRYPTION_KEY (32 chars), JWT_SECRET
- Optional: GEMINI_API_KEY, CLAUDE_API_KEY
- Feature flags & limits: analytics/crashlytics/logging toggles, API/AI rate limits, timeouts, allowed file types

Firebase (`lib/config/firebase_config.dart`):
- Initializes FirebaseApp via `firebase_options.dart`
- Exposes singletons for Auth, Firestore (persistence enabled), Storage, Analytics, Crashlytics, Messaging, Realtime Database
- Utility helpers for common operations (set user, record error, log event, refs)

Theme (`lib/config/theme.dart`):
- Material 3; light/dark schemes
- Design tokens: primary, accent, surface, text colors
- Component themes for buttons, inputs, app bar, cards, bottom nav
- Typography via GoogleFonts (Inter)

Responsive Typography (`lib/config/responsive_typography.dart`):
- Breakpoints: <600 mobile, 600–900 tablet, >900 desktop
- Provides rich set of text styles that scale by device category

AppConfig (`lib/config/app_config.dart`):
- App constants: UI spacing, validation utilities, limits, messages, and feature flags derived from `environment.dart`

Error Handling (`lib/core/error/error_handler.dart`):
- Centralized error capture for Flutter, async, and isolate errors
- Crashlytics integration, plus domain-specific helpers (network/auth/file/AI)

Navigation (`lib/navigation/app_router.dart`):
- Centralized `onGenerateRoute` mapping a large set of named routes to screens
- Helper push/pop utilities and a 404 NotFoundScreen

Env files:
- `.env.development` is loaded; example env files are at repo root (mask actual secrets in production)


---

Status: Phase 1 complete.
