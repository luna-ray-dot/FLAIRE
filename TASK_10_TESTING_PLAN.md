# Task 10: Testing & Verification Plan

## Objective
Verify all Phase 1 implementations work correctly and integrate seamlessly.

## Test Categories

### 1. Compilation & Static Analysis ✅
- [x] Run flutter analyze
- [x] Check for errors (target: 0 errors)
- [x] Review warnings (only safe deprecations allowed)

### 2. Service Integration Tests

#### A. Claude Service ✅
- [ ] Verify ClaudeService is instantiated
- [ ] Test chat() method
- [ ] Test chatStream() method
- [ ] Test analyzeDocument() method
- [ ] Test generateQuestions() method
- [ ] Test generateDailyLesson() method
- [ ] Verify API key configuration
- [ ] Test error handling

#### B. Gemini Service ✅
- [ ] Verify GeminiService is instantiated
- [ ] Test generateImage() (Imagen 3)
- [ ] Test generateVideo() (Veo 2)
- [ ] Test chat() method
- [ ] Test analyzeImage() method
- [ ] Verify API key configuration
- [ ] Test error handling

#### C. AI Router ✅
- [ ] Verify backend priority: Claude → Gemini → OpenAI
- [ ] Test backend selection logic
- [ ] Test fallback mechanism
- [ ] Verify service registry integration

#### D. AI Timetable Service ✅
- [ ] Verify service registration
- [ ] Test exam analysis
- [ ] Test material fetching
- [ ] Test study plan generation
- [ ] Test daily lesson generation
- [ ] Test Firestore persistence
- [ ] Verify error handling & fallbacks

### 3. UI/UX Tests

#### A. AI Chatbot (Bottom Navigation) ✅
- [ ] Verify single AI chatbot entry point
- [ ] Test bottom nav button navigation
- [ ] Verify duplicate chatbots removed
- [ ] Test chat functionality
- [ ] Verify Claude integration

#### B. Settings Screen ✅
- [ ] Verify bloat removed (22 tiles remaining)
- [ ] Test all remaining settings work
- [ ] Verify no broken imports
- [ ] Check for missing screens
- [ ] Test navigation to sub-settings

#### C. Timetable Screen ✅
- [ ] Verify AI generation button visible
- [ ] Test button navigation
- [ ] Verify icon is correct (sparkle)
- [ ] Test exam selection
- [ ] Test study hours slider
- [ ] Test date picker
- [ ] Test generation flow
- [ ] Verify success dialog

### 4. File Structure Verification

#### A. Deleted Files ✅
- [ ] Verify duplicate AI chatbots deleted (4 files)
- [ ] Verify duplicate settings deleted (6 files)
- [ ] Verify no broken imports
- [ ] Check navigation routes updated

#### B. New Files ✅
- [ ] ClaudeService (500 lines)
- [ ] GeminiService (500 lines)
- [ ] AITimetableService (490 lines)
- [ ] AITimetableGenerationScreen (532 lines)
- [ ] Updated service_registry.dart
- [ ] Updated ai_config.dart

### 5. Configuration Tests

#### A. Environment Variables ✅
- [ ] CLAUDE_API_KEY configured
- [ ] GEMINI_API_KEY configured
- [ ] OPENAI_API_KEY configured
- [ ] All keys in .env.example

#### B. AI Configuration ✅
- [ ] Claude model: claude-sonnet-4-20250514
- [ ] Gemini models: gemini-2.0-flash-exp, imagen-3.0, veo-2.0
- [ ] OpenAI model: gpt-4o
- [ ] Deprecated configs marked

### 6. Integration Flow Tests

#### A. Exam → Timetable → AI Lesson Flow ✅
- [ ] Create test exam
- [ ] Upload test materials
- [ ] Trigger AI generation
- [ ] Verify Claude called
- [ ] Verify study plan created
- [ ] Verify daily lessons generated
- [ ] Verify Firestore save
- [ ] Verify success notification

#### B. AI Chatbot Flow ✅
- [ ] Navigate via bottom nav
- [ ] Send test message
- [ ] Verify Claude response
- [ ] Test streaming
- [ ] Test error handling

### 7. Error Handling Tests

- [ ] Test network errors
- [ ] Test invalid API keys
- [ ] Test JSON parse errors
- [ ] Test Firestore errors
- [ ] Test null/empty data
- [ ] Verify user-friendly messages
- [ ] Verify fallback mechanisms

### 8. Performance Tests

- [ ] Check app startup time
- [ ] Verify service lazy loading
- [ ] Test concurrent AI requests
- [ ] Check memory usage
- [ ] Verify no memory leaks

### 9. Code Quality Checks

- [ ] No unused imports
- [ ] No unused variables
- [ ] Proper error handling
- [ ] Logger integration
- [ ] Type safety
- [ ] Documentation completeness

## Testing Strategy

1. **Automated Tests** (flutter analyze)
2. **Manual Inspection** (file verification)
3. **Integration Tests** (service interaction)
4. **User Flow Tests** (end-to-end scenarios)

## Success Criteria

✅ 0 compilation errors
✅ Only safe deprecation warnings
✅ All services properly registered
✅ All UIs accessible and functional
✅ AI integrations working
✅ Error handling robust
✅ User experience smooth

## Test Execution Order

1. Static Analysis (flutter analyze)
2. File Structure Verification
3. Service Registration Checks
4. Configuration Validation
5. Manual Code Review
6. Integration Flow Verification
7. Error Handling Tests
8. Final Smoke Test

---

**Status:** Ready to execute
**Estimated Time:** 2 hours
**Current Progress:** 0%
