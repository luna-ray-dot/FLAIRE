# ⚡ TEST THE INTELLIGENT SCHEDULING SYSTEM NOW

## 🚀 Quick Test Guide

### Prerequisites
- App running on device/emulator
- Firebase connection active
- Document upload feature working

---

## 📋 Test Case 1: Technical Document (Calculus PDF)

### Step 1: Upload Document
1. Open the app
2. Go to document upload screen
3. Upload a **technical PDF** (math, physics, computer science)
4. Provide:
   - Subject: "Calculus I"
   - Exam Date: Leave blank (auto-calculate) OR set 2 weeks from now
   - Study Hours/Day: 3

### Step 2: Check Console Output
Look for these log messages:

```
🧠 Content Analysis Results:
   Complexity: Technical
   Has Formulas: 45 detected
   Has Definitions: 23 detected
   Abstraction Level: High
   Vocabulary Difficulty: 8.5/10
   Estimated Hours: 18.5 hours
   Prerequisites: ["Algebra", "Functions", "Limits"]

📅 Frequency Recommendation:
   Frequency: Frequent (3 sessions/week)
   Minutes/Session: 90
   Days/Week: [Monday, Wednesday, Friday]
   Optimal Time: morning
   Energy Level: High
   Rationale: Technical content with heavy formulas requires focused morning study sessions 3x per week

📅 Exam Date: 2025-01-25 (auto-generated: 14 days for 18.5h content)

🧠 Generating INTELLIGENT timetable for user: {userId}
   Complexity: Technical
   Frequency: 3x per week
   Optimal Time: morning

📅 Schedule: 12 sessions over 28 calendar days

✅ Intelligent timetable generated successfully with 12 session days
```

### Step 3: Verify Timetable in Firestore
Navigate to: `timetables/{userId}/ai_generated/{timetableId}`

**Check these fields**:

```javascript
{
  "totalSessions": 12,  // NOT 14 or 28! Actual session count
  "totalDays": 28,      // Calendar days spanned
  "schedulingStrategy": {
    "type": "frequency-based",
    "complexity": "technical",
    "frequency": "frequent",
    "sessionsPerWeek": 3,
    "minutesPerSession": 90,
    "optimalTime": "morning",
    "rationale": "Technical content requires..."
  },
  "dailyLessons": [
    {
      "date": "2025-01-13",  // Monday
      "weekday": "Monday",
      "scheduledTime": "morning",
      "energyLevel": "High",
      "lessons": [{
        "type": "introduction",
        "topic": "Algebra",
        "duration": 90,
        "sessionNumber": 1,
        "goals": ["Understand scope", "Preview concepts", ...]
      }]
    },
    {
      "date": "2025-01-15",  // Wednesday (NOT Tuesday!)
      "weekday": "Wednesday",
      ...
    },
    {
      "date": "2025-01-17",  // Friday (NOT Thursday!)
      "weekday": "Friday",
      ...
    }
    // Pattern continues: Mon/Wed/Fri only
  ]
}
```

**Verify**:
- ✅ Only Mon/Wed/Fri dates (no consecutive days!)
- ✅ `scheduledTime` is "morning"
- ✅ Session types progress: introduction → foundation → deepDive → practice → examPrep
- ✅ `totalSessions` matches actual session count (NOT calendar days)
- ✅ Each session is 90 minutes

---

## 📋 Test Case 2: Reading Document (Literature PDF)

### Step 1: Upload Document
1. Upload a **reading-heavy PDF** (novel, history, essay)
2. Subject: "American Literature"
3. Exam Date: Leave blank OR set 3 weeks from now
4. Study Hours/Day: 2

### Step 2: Check Console Output
Expected:

```
🧠 Content Analysis Results:
   Complexity: Reading
   Has Formulas: 0 detected
   Has Definitions: 8 detected
   Vocabulary Difficulty: 6.2/10
   Estimated Hours: 12.0 hours

📅 Frequency Recommendation:
   Frequency: Moderate (2 sessions/week)
   Minutes/Session: 60
   Days/Week: [Tuesday, Thursday]
   Optimal Time: evening
   Energy Level: Moderate
   Rationale: Reading-focused content is well-suited for relaxed evening sessions 2x per week
```

### Step 3: Verify Timetable
Check Firestore:

```javascript
{
  "schedulingStrategy": {
    "complexity": "reading",
    "frequency": "moderate",
    "sessionsPerWeek": 2,
    "minutesPerSession": 60,
    "optimalTime": "evening"
  },
  "dailyLessons": [
    { "date": "2025-01-14", "weekday": "Tuesday" },
    { "date": "2025-01-16", "weekday": "Thursday" },
    { "date": "2025-01-21", "weekday": "Tuesday" },
    // Pattern: Tue/Thu only
  ]
}
```

**Verify**:
- ✅ Only Tue/Thu dates
- ✅ `scheduledTime` is "evening"
- ✅ Sessions are 60 minutes (shorter than technical)
- ✅ Fewer sessions per week (2 vs 3)

---

## 📋 Test Case 3: Memorization Document (Vocabulary List)

### Step 1: Upload Document
1. Upload a **memorization-heavy document** (vocabulary, definitions, facts)
2. Subject: "Spanish Vocabulary"
3. Exam Date: 1 week from now
4. Study Hours/Day: 1

### Step 2: Check Console Output
Expected:

```
🧠 Content Analysis Results:
   Complexity: Memorization
   Has Definitions: 150 detected
   Estimated Hours: 7.5 hours

📅 Frequency Recommendation:
   Frequency: Daily (5 sessions/week)
   Minutes/Session: 45
   Days/Week: [Monday, Tuesday, Wednesday, Thursday, Friday]
   Optimal Time: afternoon
   Rationale: Memorization benefits from frequent, distributed practice sessions
```

### Step 3: Verify Timetable
Check Firestore:

```javascript
{
  "schedulingStrategy": {
    "complexity": "memorization",
    "frequency": "daily",
    "sessionsPerWeek": 5,
    "minutesPerSession": 45,
    "optimalTime": "afternoon"
  },
  "dailyLessons": [
    { "date": "2025-01-13", "weekday": "Monday" },
    { "date": "2025-01-14", "weekday": "Tuesday" },
    { "date": "2025-01-15", "weekday": "Wednesday" },
    { "date": "2025-01-16", "weekday": "Thursday" },
    { "date": "2025-01-17", "weekday": "Friday" },
    { "date": "2025-01-20", "weekday": "Monday" },
    // Pattern: Mon-Fri (skip weekends)
  ]
}
```

**Verify**:
- ✅ Mon-Fri pattern (5x per week)
- ✅ `scheduledTime` is "afternoon"
- ✅ Sessions are 45 minutes (shortest)
- ✅ Most frequent schedule (5x vs 2-3x)

---

## 🔍 Advanced Verification

### Check Session Type Progression
For any timetable, verify session types follow this pattern:

```javascript
Session 1: "introduction"    // First lesson always intro
Sessions 2-4: "foundation"   // Early 30%
Sessions 5-8: "deepDive"     // Middle 40%
Sessions 9-10: "practice"    // Later 20%
Session 11-12: "examPrep"    // Final 10%
```

### Check Learning Goals Customization
Each session type should have unique goals:

**Introduction**:
- "Understand the scope of [topic]"
- "Preview key concepts and vocabulary"
- "Identify learning objectives"

**Foundation**:
- "Master core principles of [topic]"
- "Build prerequisite knowledge"
- "Practice fundamental examples"

**DeepDive**:
- "Explore advanced concepts in [topic]"
- "Apply knowledge to complex problems"
- "Develop deep understanding"

**Practice**:
- "Apply [topic] to real scenarios"
- "Complete practice problems"
- "Identify areas needing review"

**ExamPrep**:
- "Review key concepts from [topic]"
- "Practice exam-style questions"
- "Build confidence and strategy"

### Check Activities Customization
Verify activities match session type:

**Introduction**: Read overviews, Watch videos, Create concept map
**Foundation**: Study concepts, Work examples, Create notes
**DeepDive**: Analyze problems, Complete exercises, Discuss with peers
**Practice**: Complete problems, Review flashcards, Take quiz
**ExamPrep**: Review notes, Complete mock exam, Identify weaknesses

---

## ❌ Common Issues & Solutions

### Issue 1: All sessions scheduled consecutively
**Expected**: Mon/Wed/Fri pattern
**Actual**: Every day
**Solution**: Check if `FrequencyRecommendation.getOptimalDayIndices()` is being called correctly

### Issue 2: Complexity always "Reading"
**Expected**: Technical for PDFs with formulas
**Actual**: Reading for everything
**Solution**: Check if `ContentAnalyzerService` is detecting formulas (look for `∫`, `Σ`, `→`, etc.)

### Issue 3: Time always "Morning"
**Expected**: Morning for technical, evening for reading
**Actual**: Morning for everything
**Solution**: Check if `FrequencyCalculatorService.selectOptimalTime()` is using the correct complexity

### Issue 4: Sessions always 90 minutes
**Expected**: 90 for technical, 60 for reading, 45 for memorization
**Actual**: 90 for everything
**Solution**: Check frequency recommendation logic in `FrequencyCalculatorService.calculate()`

### Issue 5: No `schedulingStrategy` in timetable
**Expected**: Object with complexity, frequency, rationale
**Actual**: Missing field
**Solution**: Verify using `generateTimetableFromExamsWithAnalysis` not `generateTimetableFromExams`

---

## 🎯 Success Checklist

After testing, you should see:

✅ **Content Analysis Working**
- [ ] Technical documents detected as "Technical"
- [ ] Reading documents detected as "Reading"
- [ ] Memorization documents detected as "Memorization"
- [ ] Formula count accurate
- [ ] Definition count accurate

✅ **Frequency Calculation Working**
- [ ] Technical → 3x per week
- [ ] Reading → 2x per week
- [ ] Memorization → 5x per week
- [ ] Optimal time matches complexity

✅ **Schedule Generation Working**
- [ ] Meeting dates follow frequency pattern
- [ ] No consecutive days for 2-3x per week courses
- [ ] Weekends skipped
- [ ] Total sessions matches frequency × weeks

✅ **Session Intelligence Working**
- [ ] First session is "introduction"
- [ ] Session types progress naturally
- [ ] Learning goals customized per type
- [ ] Activities customized per type
- [ ] Difficulty increases over time

✅ **Timetable Metadata Working**
- [ ] `schedulingStrategy` object present
- [ ] Contains all expected fields
- [ ] Rationale explains scheduling decisions
- [ ] `totalSessions` vs `totalDays` calculated correctly

---

## 📊 Performance Benchmarks

**Expected Performance**:
- Content analysis: <500ms
- Frequency calculation: <100ms
- Timetable generation: <2s
- Total pipeline: <5s

**If slower**:
- Check document size (should be <500KB text)
- Check network latency to Firestore
- Check if Claude AI being called unnecessarily

---

## 🎉 What Success Looks Like

### Console Output ✅
```
🧠 Content Analysis Results: ✓
📅 Frequency Recommendation: ✓
📅 Exam Date: ✓
🧠 Generating INTELLIGENT timetable: ✓
📅 Schedule: X sessions over Y days ✓
✅ Intelligent timetable generated successfully ✓
```

### Firestore Data ✅
- Frequency-based schedules (not daily)
- Correct time-of-day preferences
- Session type progression
- Custom learning goals
- Scheduling metadata

### User Experience ✅
- Realistic study schedules
- Appropriate session frequencies
- Natural learning progression
- Content-aware timing

---

## 📞 Need Help?

If tests fail or behavior is unexpected:

1. **Check console logs** - Are analysis results printing?
2. **Check Firestore** - Is `schedulingStrategy` present?
3. **Check method calls** - Is `generateTimetableFromExamsWithAnalysis` being called?
4. **Check document type** - Is content analysis detecting correctly?

---

**Status**: ✅ READY FOR TESTING
**Time Required**: 15-20 minutes for all test cases
**Difficulty**: Easy (just upload documents and check logs)

**GO TEST IT NOW!** 🚀
