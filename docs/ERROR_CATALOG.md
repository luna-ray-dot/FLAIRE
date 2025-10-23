# Flaire Error Catalog

This catalog tracks identified issues with priority, location, impact, fixes, and verification guidance.

## Error ID: FLA-P1-ENV-0001
Priority: P1
Category: Configuration
Status: New

## Location
File: `lib/config/environment_config.dart`, referenced by `lib/main.dart`
Line(s): env getters throwing when empty; `main.dart` calls `EnvironmentConfig.validate()`

## Description
App loads `.env.development` with `flutter_dotenv` but `EnvironmentConfig` reads compile-time `String.fromEnvironment` and throws when values are not passed via `--dart-define`.

## Root Cause
Two environment systems in parallel without a bridge.

## Impact Analysis
- User Impact: App fails to start.
- System Impact: Initialization aborts before Firebase.
- Business Impact: Blocks development/testing.
- Security Impact: Risk of ad-hoc logging of secrets.

## Recommended Fix
### Short-term Solution
- In `EnvironmentConfig`, read from dotenv when in debug/profile, fallback to `fromEnvironment` for release. Remove printing secrets.

### Long-term Solution
- Standardize on dart-defines across all environments and CI; remove `Environment` duplicate.

## Prevention
- Add CI check ensuring required dart-defines provided.

## Testing Required
- Start app with and without dart-defines; verify no crash and that services connect.

---

## Error ID: FLA-P1-FB-0002
Priority: P1
Category: Firebase Config
Status: New

## Location
File: `lib/firebase_options.dart`
Line(s): Linux case throws `UnsupportedError`; option constants are placeholders.

## Description
`DefaultFirebaseOptions.currentPlatform` throws on Linux and contains placeholder API keys/IDs.

## Root Cause
`firebase_options.dart` not regenerated for all targets with actual config.

## Impact Analysis
- User Impact: Desktop (Linux) cannot run with Firebase features.
- System Impact: `Firebase.initializeApp` fails.

## Recommended Fix
### Short-term Solution
- Run FlutterFire CLI and regenerate options for all targeted platforms (including Linux). Commit the generated file.

### Long-term Solution
- Add a preflight asserting supported platform options exist; docs for adding new target.

## Testing Required
- Launch on Linux and Android; ensure Firebase initializes.

---

## Error ID: FLA-P1-AUTH-0003
Priority: P1
Category: Compilation / Model
Status: New

## Location
File: `lib/services/auth_service.dart`
Line(s): ~187–244 and ~248–313 (duplicate `_createUserDocument`)

## Description
Two private methods with same name but different signatures/returns; one constructs fields absent in `models/user.dart` (e.g., `bio`, `level`, etc.).

## Impact Analysis
- Build fails; or runtime data mismatches.

## Recommended Fix
### Short-term Solution
- Remove the obsolete method and align the remaining implementation with `User.toFirestore()` schema.

### Long-term Solution
- Centralize user creation schema and validate in tests.

## Testing Required
- Build succeeds; sign-up flow creates a valid user doc; `AuthProvider` loads user.

---

## Error ID: FLA-P1-FUNC-0004
Priority: P1
Category: Cloud Functions
Status: New

## Location
File: `functions/index.js`
Line(s): ~81 (`onSignIn`)

## Description
Uses `functions.auth.user().onSignIn` which is not a valid trigger.

## Recommended Fix
- Replace with callable function for last-login, or update last-login via client; keep `onCreate` for provisioning only.

## Testing Required
- Deploy functions; verify no deployment error and last-login updates via chosen path.

---

## Error ID: FLA-P2-NOTIF-0005
Priority: P2
Category: Notifications
Status: New

## Location
File: `lib/services/notification_service.dart`
Line(s): ~324–341

## Description
`zonedSchedule` called with `DateTime` via `dynamic` and timezone not initialized.

## Recommended Fix
- Initialize timezone (`tz.initializeTimeZones`), set local, convert to `tz.TZDateTime.from`.

## Testing Required
- Schedule notifications and verify firing at correct local time.

---

## Error ID: FLA-P2-INIT-0006
Priority: P2
Category: Initialization
Status: New

## Location
File: `lib/app.dart`
Line(s): ~248–253 (Firebase/Hive init)

## Description
Duplicated initialization handled already in `main.dart`.

## Fix
- Remove duplicate init; ensure services/providers rely on single bootstrap.

---

## Error ID: FLA-P2-ERR-0007
Priority: P2
Category: Error Handling
Status: New

## Location
Files: `lib/widgets/error/error_boundary.dart`, `lib/core/error/error_handler.dart`, `lib/services/analytics_service.dart`, `lib/services/error_tracking_service.dart`

## Description
Multiple assignments to `FlutterError.onError` can overwrite handlers.

## Fix
- Centralize via `GlobalErrorHandler`. Others call into it rather than assigning.

---

## Error ID: FLA-P3-API-0008
Priority: P3
Category: Config/Networking
Status: New

## Location
File: `lib/services/api_service.dart`

## Description
Hardcoded base URL; not using env config.

## Fix
- Replace constants with `EnvironmentConfig.apiBaseUrl` and wire auth endpoints accordingly.

---

## Error ID: FLA-P4-NAV-0009
Priority: P4
Category: Navigation
Status: New

## Location
File: `lib/app.dart`

## Description
Using both `home` and `initialRoute` with `onGenerateRoute`.

## Fix
- Choose one approach to clarify initial navigation and deep linking.

---

## Error ID: FLA-P5-LOG-0010
Priority: P5
Category: Logging Hygiene
Status: New

## Location
Files: `lib/main.dart`, `analysis_options.yaml`

## Description
Printing env and allowing `print` in production scope.

## Fix
- Use `Logger` with masking; set lints to avoid `print` in release.

---

Additional issues will be appended as the analysis progresses.
