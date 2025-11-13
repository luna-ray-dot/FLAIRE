# 🎯 AI Analytics Navigation Flow - Quick Reference

## 📱 Bottom Navigation Bar (5 Buttons)

```
┌─────────────────────────────────────────────────────────────┐
│                                                               │
│  🏠        📚         🧠          📝         📖              │
│  Home     Study    AI Tutor    Exams     Review             │
│                   (Center)               ⬆️ YOU ARE HERE    │
│                                                               │
└─────────────────────────────────────────────────────────────┘
```

## 🔄 User Journey

```
User taps "Review" button (5th button)
         ↓
RetentionReviewScreen opens
         ↓
Shows 5 tabs at top:
┌────────────────────────────────────────────┐
│ [Weak Spots] [Failed Exams] [Due Today]   │
│        [Mastery]    [Notes]                │
└────────────────────────────────────────────┘
         ↓
Default tab = Weak Spots (AI-POWERED ✨)
         ↓
Shows comprehensive AI Analytics:

┌─────────────────────────────────────────┐
│  📊 Performance Overview                │
│  ├─ 85.5% Average                       │
│  ├─ 92.0% Highest                       │
│  ├─ 78.0% Lowest                        │
│  └─ 📈 IMPROVING (+5.2%)                │
└─────────────────────────────────────────┘

┌─────────────────────────────────────────┐
│  📚 Study Patterns (Last 30 Days)       │
│  ├─ Total: 25 hours                     │
│  ├─ Active Days: 18 days                │
│  ├─ Daily Average: 83 minutes           │
│  ├─ Peak Time: 2:00 PM                  │
│  └─ Most Studied: Mathematics           │
└─────────────────────────────────────────┘

┌─────────────────────────────────────────┐
│  💡 AI Insights                          │
│  ┌───────────────────────────────────┐  │
│  │ 🔥 Consistent Learning             │  │
│  │ 7-day streak! Keep it up!         │  │
│  └───────────────────────────────────┘  │
│  ┌───────────────────────────────────┐  │
│  │ 💪 Room for Improvement            │  │
│  │ Focus on weak areas to boost...   │  │
│  └───────────────────────────────────┘  │
└─────────────────────────────────────────┘

┌─────────────────────────────────────────┐
│  🎯 Weak Spots                           │
│                                          │
│  ┌─────────────────────────────────┐   │
│  │ 🔴 Mathematics                   │   │
│  │ Algebra                          │   │
│  │ ████████░░░░░░░░░░ 40%          │   │
│  │ 12/30 Correct  🔴 CRITICAL      │   │
│  │ [Practice Now]                   │   │
│  └─────────────────────────────────┘   │
│                                          │
│  ┌─────────────────────────────────┐   │
│  │ 🟠 Physics                       │   │
│  │ Thermodynamics                   │   │
│  │ ████████████░░░░░░░░ 60%        │   │
│  │ 18/30 Correct  🟠 MEDIUM        │   │
│  │ [Practice Now]                   │   │
│  └─────────────────────────────────┘   │
│                                          │
│  ┌─────────────────────────────────┐   │
│  │ 🟢 Chemistry                     │   │
│  │ Organic Chemistry                │   │
│  │ ████████████████████ 85%        │   │
│  │ 25/30 Correct  🟢 LOW           │   │
│  │ [Practice Now]                   │   │
│  └─────────────────────────────────┘   │
└─────────────────────────────────────────┘

User taps "Practice Now" on any weak spot
         ↓
Navigates to Practice Session
         ↓
Practice with targeted questions
```

## 🎨 Color Coding

### Mastery Levels:
- 🟢 **Green**: 80-100% mastery (Excellent)
- 🟡 **Yellow**: 60-79% mastery (Good)
- 🟠 **Orange**: 40-59% mastery (Needs Work)
- 🔴 **Red**: 0-39% mastery (Critical)

### Urgency Badges:
- 🟢 **LOW**: Mastery ≥80%
- 🟡 **MEDIUM**: Mastery 60-79%
- 🟠 **HIGH**: Mastery 40-59%
- 🔴 **CRITICAL**: Mastery <40%

### Trends:
- 📈 **IMPROVING**: Score increased >5%
- 📉 **DECLINING**: Score decreased >5%
- ➡️ **STABLE**: Score changed ±5%

### Insights:
- 🟢 **Positive**: Green background (celebrations, achievements)
- 🟠 **Warning**: Orange background (needs attention)
- 🔵 **Info**: Blue background (recommendations, tips)

## 📊 Data Refresh

### Automatic:
- Loads on screen mount
- Parallel loading (all tabs at once)
- Shows loading spinner while fetching

### Manual:
- Pull-to-refresh (swipe down)
- Reloads all AI Analytics data
- Updates all cards and insights

## 🔗 Navigation Paths

### From Review Screen:
1. **Tap Practice Now** → `AppRouter.practiceSessionRoute`
   - Params: subject, topic, mode: 'weak_spot_practice'

2. **Tap Failed Exams tab** → Shows failed exam sections
   - Can generate practice questions
   - Can review explanations

3. **Tap Due Today tab** → Shows spaced repetition items
   - Items due for review today
   - Based on forgetting curve

4. **Tap Mastery tab** → Shows mastery by subject
   - Overall progress bars
   - Subject-level insights

5. **Tap Notes tab** → Shows review notes
   - Weekly summaries
   - User-created notes
   - Can add new notes

### To Review Screen:
- From anywhere: Tap Review button (5th nav button)
- Direct route: `AppRouter.reviewRoute`

## 💾 Data Sources

### Real-Time Firestore:
```
users/{uid}/weak_spots/{weakSpotId}        ← Weak spot data
users/{uid}/study_sessions/{sessionId}     ← Study patterns
users/{uid}/exam_scores/{examId}           ← Performance trends
users/{uid}                                 ← User stats
```

### Service:
```
AIAnalyticsService.getDashboardAnalytics()
  ├─ _getWeakSpots()              → Top 10 weak spots
  ├─ _getStudyPatterns()          → 30-day analysis
  ├─ _getPerformanceTrends()      → Score trends
  └─ _getPredictiveInsights()     → AI recommendations
```

## ⚡ Performance

### Load Time:
- First load: ~2-3 seconds
- Subsequent loads: ~1-2 seconds
- Pull-to-refresh: ~1-2 seconds

### Optimization:
- Parallel data loading with `Future.wait()`
- Firestore indexed queries
- Limited to top 10 weak spots
- 30-day time windows
- Cached calculations

## ✅ Quick Test

1. **Open app** → Tap Review (5th button)
2. **Verify** → See Weak Spots tab with AI Analytics
3. **Check** → Performance Overview card exists
4. **Check** → Study Patterns card exists
5. **Check** → AI Insights section exists
6. **Check** → Weak spot cards with colors
7. **Tap** → Practice Now button
8. **Verify** → Navigates to practice session

---

**Status:** ✅ Complete  
**Route:** `/review` (5th nav button)  
**Tab:** Weak Spots (AI-powered)  
**Ready:** Production ✨

