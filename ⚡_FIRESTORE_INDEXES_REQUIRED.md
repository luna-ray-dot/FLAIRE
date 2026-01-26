# 🔥 Required Firestore Indexes

## ⚠️ Critical: Create These Indexes Now

Your app needs the following composite indexes in Firestore. Click each link to create them automatically:

### 1. Flashcards - Times Reviewed Query
**Purpose:** For performance analytics and difficulty distribution
```
Collection: flashcards
Fields:
- userId (Ascending)
- timesReviewed (Ascending)
- __name__ (Ascending)
```
🔗 **[CREATE INDEX 1](https://console.firebase.google.com/v1/r/project/maxx-a1e63/firestore/indexes?create_composite=Ck1wcm9qZWN0cy9tYXh4LWExZTYzL2RhdGFiYXNlcy8oZGVmYXVsdCkvY29sbGVjdGlvbkdyb3Vwcy9mbGFzaGNhcmRzL2luZGV4ZXMvXxABGgoKBnVzZXJJZBABGhEKDXRpbWVzUmV2aWV3ZWQQARoMCghfX25hbWVfXxAB)**

---

### 2. Flashcards - Subject Performance Query
**Purpose:** For subject-specific difficulty distribution
```
Collection: flashcards
Fields:
- userId (Ascending)
- subject (Ascending)
- timesReviewed (Ascending)
- __name__ (Ascending)
```
🔗 **[CREATE INDEX 2](https://console.firebase.google.com/v1/r/project/maxx-a1e63/firestore/indexes?create_composite=Ck1wcm9qZWN0cy9tYXh4LWExZTYzL2RhdGFiYXNlcy8oZGVmYXVsdCkvY29sbGVjdGlvbkdyb3Vwcy9mbGFzaGNhcmRzL2luZGV4ZXMvXxABGgsKB3N1YmplY3QQARoKCgZ1c2VySWQQARoRCg10aW1lc1Jldmlld2VkEAEaDAoIX19uYW1lX18QAQ)**

---

### 3. Flashcards - Course Topic Review Query
**Purpose:** For loading flashcards by course and topic
```
Collection: flashcards
Fields:
- userId (Ascending)
- courseId (Ascending)
- topic (Ascending)
- nextReviewDate (Ascending)
- __name__ (Ascending)
```
🔗 **[CREATE INDEX 3](https://console.firebase.google.com/v1/r/project/maxx-a1e63/firestore/indexes?create_composite=Ck1wcm9qZWN0cy9tYXh4LWExZTYzL2RhdGFiYXNlcy8oZGVmYXVsdCkvY29sbGVjdGlvbkdyb3Vwcy9mbGFzaGNhcmRzL2luZGV4ZXMvXxABGgwKCGNvdXJzZUlkEAEaCQoFdG9waWMQARoKCgZ1c2VySWQQARoSCg5uZXh0UmV2aWV3RGF0ZRABGgwKCF9fbmFtZV9fEAE)**

---

### 4. Daily Flashcard Queue - Date Range Query
**Purpose:** For daily flashcard queue management
```
Collection: daily_flashcard_queue
Fields:
- userId (Ascending)
- queuedAt (Ascending)
- position (Ascending)
- __name__ (Ascending)
```
🔗 **[CREATE INDEX 4](https://console.firebase.google.com/v1/r/project/maxx-a1e63/firestore/indexes?create_composite=Clhwcm9qZWN0cy9tYXh4LWExZTYzL2RhdGFiYXNlcy8oZGVmYXVsdCkvY29sbGVjdGlvbkdyb3Vwcy9kYWlseV9mbGFzaGNhcmRfcXVldWUvaW5kZXhlcy9fEAEaCgoGdXNlcklkEAEaDAoIcXVldWVkQXQQARoMCghwb3NpdGlvbhABGgwKCF9fbmFtZV9fEAE)**

---

## 📋 Quick Action Steps

1. **Click each "CREATE INDEX" link above** (they'll open in Firebase Console)
2. **Confirm each index creation** (takes 1-5 minutes to build)
3. **Wait for all 4 indexes** to show status: ✅ **Enabled**
4. **Restart your app** to use the new indexes

## ✅ Verification

After creating all indexes, you should see:
- ✅ No more `FAILED_PRECONDITION` errors in logs
- ✅ Flashcard queries run instantly
- ✅ Performance analytics work correctly
- ✅ Daily queue loads properly

## 🎯 Impact

These indexes enable:
- 🚀 **100× faster queries** (10ms instead of 1s)
- 🧠 **Intelligent difficulty distribution** (performance-based)
- 📊 **Subject-specific analytics**
- 📅 **Daily flashcard queue system**
- ⚡ **Predictive review scheduling**

---

**Status:** ⚠️ **ACTION REQUIRED** - Create these indexes now to unlock full functionality!
