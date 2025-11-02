# Firestore Composite Indexes Setup Guide

## Overview
This guide will help you create the required Firestore composite indexes for the FLAIRE app. These indexes are necessary for complex queries that filter and sort on multiple fields.

---

## ⚠️ IMPORTANT: Why Indexes Are Needed

Firestore requires **composite indexes** for queries that:
1. Use multiple `where` clauses on different fields
2. Combine `where` clauses with `orderBy` on different fields
3. Use multiple `orderBy` clauses on different fields

Without these indexes, queries will fail with error messages like:
```
The query requires an index. You can create it here: [Firebase Console URL]
```

---

## 📋 Required Indexes

Based on the error logs, you need to create the following composite indexes:

### Index 1: Subjects Collection
**Collection**: `subjects`
**Fields to index**:
1. `userId` (Ascending)
2. `createdAt` (Ascending)

**Usage**: Fetching subjects for a user ordered by creation date

---

### Index 2: Study Sessions (by startTime)
**Collection**: `study_sessions`
**Fields to index**:
1. `userId` (Ascending)
2. `startTime` (Descending)

**Usage**: Fetching recent study sessions for a user

---

### Index 3: Study Sessions (by createdAt)
**Collection**: `study_sessions`
**Fields to index**:
1. `userId` (Ascending)
2. `createdAt` (Descending)

**Usage**: Fetching study sessions ordered by creation date

---

### Index 4: Flashcard Reviews
**Collection**: `flashcard_reviews`
**Fields to index**:
1. `userId` (Ascending)
2. `timestamp` (Descending)

**Usage**: Fetching flashcard review history for a user

---

### Index 5: Notifications
**Collection**: `notifications`
**Fields to index**:
1. `userId` (Ascending)
2. `createdAt` (Descending)

**Usage**: Fetching notifications for a user in reverse chronological order

---

## 🔧 How to Create Indexes

### Method 1: Using Firebase Console URLs (Recommended - Fastest)

When you see an error in the logs like this:
```
The query requires an index. You can create it here: https://console.firebase.google.com/v1/r/project/maxx-a1e63/firestore/indexes?create_composite=...
```

**Steps**:
1. **Copy the entire URL** from the error log
2. **Paste it into your browser** - This will open Firebase Console with the index pre-configured
3. **Click "Create Index"** button
4. **Wait** for the index to build (usually 1-2 minutes for small databases)
5. ✅ **Done!** The index is now active

### Method 2: Manual Creation via Firebase Console

If you don't have the console URLs, create indexes manually:

1. **Go to Firebase Console**:
   - Visit: https://console.firebase.google.com
   - Select your project: `maxx-a1e63`

2. **Navigate to Firestore Database**:
   - Click "Firestore Database" in the left sidebar
   - Click "Indexes" tab at the top

3. **Create Composite Index**:
   - Click **"Create Index"** button
   - Fill in the form:
     - **Collection ID**: Enter the collection name (e.g., `subjects`)
     - **Fields**: Click "Add field" for each field
       - Field path: Enter field name (e.g., `userId`)
       - Query scope: Select **Ascending** or **Descending**
     - **Query scope**: Leave as "Collection"
   
4. **Click "Create"**

5. **Repeat** for all required indexes listed above

---

## 📊 Index Status Monitoring

### Check Index Build Status

1. Go to: **Firebase Console > Firestore Database > Indexes**
2. You'll see all indexes with their status:
   - 🟢 **Enabled**: Index is ready to use
   - 🟡 **Building**: Index is being created (wait)
   - 🔴 **Error**: Index creation failed (check configuration)

### Estimated Build Times

| Database Size | Build Time |
|--------------|------------|
| < 1,000 docs | 1-2 minutes |
| 1,000-10,000 docs | 5-10 minutes |
| 10,000+ docs | 15-30 minutes |

---

## 🧪 Testing Indexes

After creating indexes, test them by:

1. **Hot Restart** your Flutter app (not hot reload)
2. **Navigate to affected screens**:
   - Study Sessions screen
   - Flashcard Review screen
   - Notifications screen
   - Analytics Dashboard
3. **Check logs** - No more "requires an index" errors should appear

---

## 🚨 Common Issues & Solutions

### Issue 1: "Index Already Exists"
**Solution**: The index is already created. No action needed.

### Issue 2: "Index Build Failed"
**Causes**:
- Field doesn't exist in any documents
- Incorrect field name (check spelling)
- Database permissions issue

**Solution**: 
1. Verify field names match your Firestore documents exactly
2. Check at least one document has all indexed fields
3. Delete failed index and recreate

### Issue 3: Query Still Failing After Index Creation
**Causes**:
- Index is still building (check status)
- Query doesn't match index exactly
- App cache needs clearing

**Solution**:
1. Wait for index to finish building (status = "Enabled")
2. Verify query uses exact same fields and sort order
3. Hot restart app to clear cache

---

## 📝 Index Configuration Reference

### Example Index Configuration (JSON)

If you want to export/import indexes, here's the JSON format:

```json
{
  "indexes": [
    {
      "collectionGroup": "subjects",
      "queryScope": "COLLECTION",
      "fields": [
        { "fieldPath": "userId", "order": "ASCENDING" },
        { "fieldPath": "createdAt", "order": "ASCENDING" }
      ]
    },
    {
      "collectionGroup": "study_sessions",
      "queryScope": "COLLECTION",
      "fields": [
        { "fieldPath": "userId", "order": "ASCENDING" },
        { "fieldPath": "startTime", "order": "DESCENDING" }
      ]
    },
    {
      "collectionGroup": "study_sessions",
      "queryScope": "COLLECTION",
      "fields": [
        { "fieldPath": "userId", "order": "ASCENDING" },
        { "fieldPath": "createdAt", "order": "DESCENDING" }
      ]
    },
    {
      "collectionGroup": "flashcard_reviews",
      "queryScope": "COLLECTION",
      "fields": [
        { "fieldPath": "userId", "order": "ASCENDING" },
        { "fieldPath": "timestamp", "order": "DESCENDING" }
      ]
    },
    {
      "collectionGroup": "notifications",
      "queryScope": "COLLECTION",
      "fields": [
        { "fieldPath": "userId", "order": "ASCENDING" },
        { "fieldPath": "createdAt", "order": "DESCENDING" }
      ]
    }
  ]
}
```

**To use this**:
1. Save as `firestore.indexes.json` in your project root
2. Run: `firebase deploy --only firestore:indexes`

---

## ✅ Verification Checklist

After creating all indexes, verify:

- [ ] All 5 indexes show status "Enabled" in Firebase Console
- [ ] App hot restarted (not just hot reload)
- [ ] Study Sessions screen loads without errors
- [ ] Flashcard Review screen loads without errors
- [ ] Notifications screen loads without errors
- [ ] No "requires an index" errors in logs
- [ ] Analytics Dashboard queries work properly

---

## 📚 Additional Resources

- **Firebase Indexes Documentation**: https://firebase.google.com/docs/firestore/query-data/indexing
- **Index Management Best Practices**: https://firebase.google.com/docs/firestore/query-data/index-overview
- **Query Performance**: https://firebase.google.com/docs/firestore/best-practices

---

## 🎯 Next Steps After Index Creation

1. **Verify** all indexes are enabled
2. **Test** all affected screens thoroughly
3. **Monitor** Firebase Console for any new index requirements
4. **Document** any additional indexes needed for future features

---

## 💡 Pro Tips

1. **Automatic Index Creation**: When developing, Firebase will show you the exact URL to create missing indexes in error messages. Always click these URLs - it's the fastest way!

2. **Index Exemptions**: Single-field queries (like `where('userId', '==', 'abc')` alone) don't need indexes. Only queries with multiple fields or orderBy need them.

3. **Cost**: Firestore indexes are free, but they do consume storage. Each index adds minimal overhead (~few KB per document).

4. **Performance**: Indexed queries are dramatically faster. A query that takes 5 seconds without an index might take 50ms with one.

---

**Status**: Manual action required - indexes must be created via Firebase Console
**Priority**: High - Required for app functionality
**Estimated Time**: 10-15 minutes total
