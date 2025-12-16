# 🧪 Quick Testing Guide - Gemini Migration

**Test the migrated AI Tutor features to verify everything works!**

---

## 🚀 Quick Start

```bash
# Run the app
flutter run

# Or for specific device
flutter run -d chrome
flutter run -d emulator-5554
```

---

## ✅ Test Checklist

### 1. Basic Chat (5 minutes)

**Test**: Open AI Tutor → Send simple question

```
Test Input: "What is 2 + 2?"
Expected: Quick response (< 2 seconds), correct answer
Status: [ ] PASS  [ ] FAIL
```

```
Test Input: "Explain photosynthesis"
Expected: Detailed explanation, well-formatted
Status: [ ] PASS  [ ] FAIL
```

```
Test Input: "Help me understand calculus derivatives"
Expected: Patient, educational response with examples
Status: [ ] PASS  [ ] FAIL
```

**What to Check:**
- ✅ Response appears quickly
- ✅ Markdown formatting works
- ✅ Message appears in chat bubble
- ✅ No error messages
- ✅ Can send follow-up questions

---

### 2. Streaming Chat (3 minutes)

**Test**: Send a longer question and watch response stream

```
Test Input: "Write a detailed essay about the water cycle, including all stages"
Expected: Response appears word-by-word (streaming)
Status: [ ] PASS  [ ] FAIL
```

**What to Check:**
- ✅ Words appear gradually (not all at once)
- ✅ Smooth streaming (no stuttering)
- ✅ Complete response displayed
- ✅ Can stop mid-stream if needed
- ✅ No UI freezing

---

### 3. Image Upload & Analysis (5 minutes)

**Test**: Upload an image (screenshot, diagram, photo)

```
Test Action: Upload image of math equation
Test Input: "What is this equation and how do I solve it?"
Expected: Recognizes equation, provides solution steps
Status: [ ] PASS  [ ] FAIL
```

```
Test Action: Upload image of diagram
Test Input: "Explain this diagram"
Expected: Describes diagram, explains concepts
Status: [ ] PASS  [ ] FAIL
```

**What to Check:**
- ✅ Image uploads successfully
- ✅ Analysis is accurate
- ✅ Response references the image
- ✅ Can ask follow-up questions about image
- ✅ Error handling if image fails

---

### 4. Conversation History (3 minutes)

**Test**: Have a multi-turn conversation

```
Turn 1: "What is Python?"
Turn 2: "What are its main uses?"
Turn 3: "How does it compare to JavaScript?"
Expected: Context maintained across all turns
Status: [ ] PASS  [ ] FAIL
```

**What to Check:**
- ✅ AI remembers previous messages
- ✅ Responses build on context
- ✅ "it" and "that" references work
- ✅ Conversation flows naturally
- ✅ History persists in UI

---

### 5. Context Integration (5 minutes)

**Test**: Ask questions related to your flashcards/subjects

```
Prerequisite: Have some flashcards or subjects created
Test Input: "Quiz me on [your subject]"
Expected: Questions related to your learning materials
Status: [ ] PASS  [ ] FAIL
```

**What to Check:**
- ✅ Uses your learning context
- ✅ References your materials
- ✅ Personalized to your level
- ✅ Helpful for studying

---

### 6. Problem-Solving Mode (3 minutes)

**Test**: Ask for step-by-step problem solving

```
Test Input: "Solve this step by step: 3x + 5 = 20"
Expected: Step-by-step solution with explanations
Status: [ ] PASS  [ ] FAIL
```

**What to Check:**
- ✅ Shows each step clearly
- ✅ Explains the reasoning
- ✅ Final answer is correct
- ✅ Encourages learning

---

### 7. Regenerate Response (2 minutes)

**Test**: Try regenerating an AI response

```
Test Action: Click regenerate button on AI message
Expected: New, different response generated
Status: [ ] PASS  [ ] FAIL
```

**What to Check:**
- ✅ Button works
- ✅ New response is different
- ✅ Quality maintained
- ✅ Original message replaced

---

### 8. Error Handling (3 minutes)

**Test**: Simulate error conditions

```
Test Action: Turn off internet, send message
Expected: Graceful error message, no crash
Status: [ ] PASS  [ ] FAIL
```

```
Test Action: Send very long message (>10,000 characters)
Expected: Handles gracefully, maybe warns
Status: [ ] PASS  [ ] FAIL
```

**What to Check:**
- ✅ No app crashes
- ✅ User-friendly error messages
- ✅ Can recover from errors
- ✅ Retry mechanism works

---

### 9. Performance Test (5 minutes)

**Test**: Rapid-fire questions

```
Test Action: Send 10 questions quickly
Expected: All responses arrive, no lag
Status: [ ] PASS  [ ] FAIL
```

**What to Check:**
- ✅ App stays responsive
- ✅ No memory leaks
- ✅ Smooth scrolling
- ✅ No UI freezing
- ✅ Battery usage acceptable

---

### 10. Different Question Types (5 minutes)

**Test various types of questions:**

```
Math: "What is the derivative of x²?"
Status: [ ] PASS  [ ] FAIL

Science: "Explain Newton's first law"
Status: [ ] PASS  [ ] FAIL

Language: "What's the difference between affect and effect?"
Status: [ ] PASS  [ ] FAIL

Code: "How do I create a for loop in Python?"
Status: [ ] PASS  [ ] FAIL

Creative: "Write a short story about a robot"
Status: [ ] PASS  [ ] FAIL
```

**What to Check:**
- ✅ Handles diverse topics
- ✅ Quality consistent across types
- ✅ Appropriate detail level
- ✅ Helpful and educational

---

## 🎯 Success Criteria

**Must Pass (Critical):**
- [ ] Basic chat works (questions get answered)
- [ ] Streaming works smoothly
- [ ] No crashes or errors
- [ ] Response quality is good
- [ ] Can have conversations

**Should Pass (Important):**
- [ ] Image analysis works
- [ ] Context integration works
- [ ] Regenerate works
- [ ] Error handling graceful
- [ ] Performance acceptable

**Nice to Have:**
- [ ] Responses faster than before
- [ ] Better quality than GPT-4o-mini
- [ ] Smooth UX throughout
- [ ] Battery usage reasonable

---

## 🐛 Bug Report Template

If you find issues, report them like this:

```
BUG: [Short description]

Steps to Reproduce:
1. [First step]
2. [Second step]
3. [What happened]

Expected Behavior:
[What should happen]

Actual Behavior:
[What actually happened]

Screenshots:
[If applicable]

Environment:
- Device: [e.g., iPhone 12, Chrome Desktop]
- OS: [e.g., iOS 16, Windows 11]
- App Version: [from settings]

Severity:
[ ] Critical (app crashes)
[ ] High (feature broken)
[ ] Medium (annoying but works)
[ ] Low (minor issue)
```

---

## 📊 Performance Benchmarks

Track these metrics:

```
Response Times:
- Simple question (< 10 words): _____ seconds (target: < 2s)
- Complex question (> 50 words): _____ seconds (target: < 4s)
- First token (streaming): _____ seconds (target: < 1s)
- Image analysis: _____ seconds (target: < 5s)

Memory Usage:
- Idle: _____ MB
- During chat: _____ MB
- Peak: _____ MB

Battery Impact:
- 10 minutes of chatting: _____% battery used
```

---

## 🎉 Quality Check

Compare responses with what you remember from GPT-4o-mini:

```
Overall Quality:
[ ] Much better than before
[ ] Slightly better
[ ] About the same
[ ] Slightly worse
[ ] Much worse

Response Speed:
[ ] Much faster
[ ] Slightly faster
[ ] About the same
[ ] Slightly slower
[ ] Much slower

User Experience:
[ ] Much smoother
[ ] Slightly smoother
[ ] About the same
[ ] Slightly rougher
[ ] Much rougher
```

---

## 🚀 Quick Commands for Testing

```bash
# Run with verbose logging
flutter run --verbose

# Run on specific device
flutter run -d chrome

# Hot reload after changes
# Press 'r' in terminal while app is running

# Clear app data and restart
flutter clean
flutter run

# Check for errors
flutter analyze

# Run tests
flutter test
```

---

## 💡 Testing Tips

1. **Test on multiple devices** (phone, tablet, desktop)
2. **Try different network conditions** (WiFi, 4G, offline)
3. **Test with real study scenarios** (actual homework questions)
4. **Compare side-by-side** (if you can access old version)
5. **Time your responses** (is it faster?)
6. **Check cost metrics** (in Firebase console)
7. **Monitor error logs** (Firebase Crashlytics)

---

## 📝 Testing Log

```
Date: _____________
Tester: _____________
Device: _____________

Tests Passed: ___ / 10
Critical Issues: ___
Medium Issues: ___
Minor Issues: ___

Overall Status:
[ ] ✅ Ready for production
[ ] ⚠️ Needs minor fixes
[ ] ❌ Needs major fixes

Notes:
_______________________________________
_______________________________________
_______________________________________
```

---

## ✅ Sign-Off

```
[ ] All critical tests passed
[ ] No blocking issues found
[ ] Performance acceptable
[ ] Quality meets standards
[ ] Ready for next phase

Signed: _____________
Date: _____________
```

---

**After Testing**: Update GEMINI_MIGRATION_PROGRESS.md with results!

**Time Required**: 30-45 minutes for complete testing

**Next Step**: If tests pass → Migrate remaining services (Phase 2)
