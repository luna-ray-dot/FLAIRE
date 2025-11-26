# 🔍 ALGOLIA SEARCH INTEGRATION GUIDE

**Purpose:** Enterprise-grade search for FLAIRE Marketplace  
**Package:** algolia ^1.1.2  
**Target Performance:** <100ms search response time  

---

## 📋 Table of Contents

1. [Overview](#overview)
2. [Setup Instructions](#setup-instructions)
3. [Index Configuration](#index-configuration)
4. [Integration Steps](#integration-steps)
5. [Search Features](#search-features)
6. [Usage Examples](#usage-examples)
7. [Performance Optimization](#performance-optimization)
8. [Troubleshooting](#troubleshooting)

---

## 🎯 Overview

### Why Algolia?

**Current Problem (Client-Side Search):**
- ❌ Slow performance with large datasets
- ❌ Limited to loaded data only
- ❌ No typo tolerance
- ❌ Basic text matching only
- ❌ Poor user experience at scale

**Algolia Solution:**
- ✅ Sub-100ms search responses
- ✅ Searches across all marketplace items
- ✅ Typo tolerance & synonyms
- ✅ Advanced filtering & faceting
- ✅ Search analytics
- ✅ Autocomplete suggestions
- ✅ Scalable to millions of items

### Architecture

```
┌─────────────────┐
│  Flutter App    │
│  (User Query)   │
└────────┬────────┘
         │
         ▼
┌─────────────────────────┐
│ AlgoliaSearchService    │
│ (Client SDK)            │
└────────┬────────────────┘
         │ HTTPS
         ▼
┌─────────────────────────┐
│  Algolia Cloud          │
│  (Search Index)         │
└────────┬────────────────┘
         │
         ▼
┌─────────────────────────┐
│  Search Results         │
│  (<100ms)               │
└─────────────────────────┘
```

---

## 🚀 Setup Instructions

### Step 1: Create Algolia Account

1. **Sign up:** https://www.algolia.com/users/sign_up
2. **Free Tier Limits:**
   - 10,000 search requests/month
   - 10,000 records
   - Perfect for MVP and testing

### Step 2: Create Application

1. Go to Algolia Dashboard
2. Click "Create Application"
3. Name: `FLAIRE-Marketplace`
4. Region: Choose closest to your users (e.g., US-East, EU-West)

### Step 3: Get API Keys

Navigate to **Settings → API Keys**

You need 3 keys:

| Key Type | Purpose | Where to Use |
|----------|---------|--------------|
| **Application ID** | Identifies your app | `algolia_search_service.dart` |
| **Search-Only API Key** | Client-side search (safe) | `algolia_search_service.dart` |
| **Admin API Key** | Index management (SECURE!) | Firebase Cloud Functions |

⚠️ **SECURITY WARNING:**
- ✅ Search-Only Key: Safe in client code
- ❌ Admin Key: NEVER in client code (use Cloud Functions only)

### Step 4: Configure Environment Variables

Create `.env` file in project root:

```env
ALGOLIA_APP_ID=YOUR_APPLICATION_ID
ALGOLIA_SEARCH_KEY=YOUR_SEARCH_ONLY_KEY
ALGOLIA_ADMIN_KEY=YOUR_ADMIN_KEY  # For backend only!
```

Add to `.gitignore`:
```
.env
*.env
```

### Step 5: Update Service Configuration

Edit `lib/services/marketplace/algolia_search_service.dart`:

```dart
// Replace these constants:
static const String _applicationId = 'YOUR_ALGOLIA_APP_ID';
static const String _searchApiKey = 'YOUR_ALGOLIA_SEARCH_API_KEY';
```

With your actual keys from Step 3.

### Step 6: Install Package

```bash
flutter pub get
```

---

## 📊 Index Configuration

### Index Structure

**Index Name:** `marketplace_items`

**Searchable Attributes (in order of importance):**
```json
[
  "title",
  "description",
  "tags",
  "creatorName",
  "subject"
]
```

**Attributes for Faceting:**
```json
[
  "subject",
  "level",
  "contentType",
  "creatorName",
  "tags"
]
```

**Numeric Attributes for Filtering:**
```json
[
  "priceLP",
  "qualityScore",
  "avgRating",
  "viewCount",
  "unlockCount"
]
```

**Custom Ranking (tie-breaker):**
```json
[
  "desc(qualityScore)",
  "desc(avgRating)",
  "desc(unlockCount)",
  "desc(viewCount)"
]
```

### Configure in Dashboard

1. Go to **Indices → Configuration**
2. **Searchable Attributes:**
   - Click "Add Attribute"
   - Add in order: title, description, tags, creatorName, subject
3. **Faceting:**
   - Enable: subject, level, contentType, creatorName, tags
4. **Filtering:**
   - Add numeric: priceLP, qualityScore, avgRating
5. **Ranking:**
   - Add custom: desc(qualityScore), desc(avgRating), desc(unlockCount)

### Index Settings JSON

```json
{
  "searchableAttributes": [
    "title",
    "description",
    "tags",
    "creatorName",
    "subject"
  ],
  "attributesForFaceting": [
    "searchable(subject)",
    "searchable(level)",
    "searchable(contentType)",
    "searchable(creatorName)",
    "searchable(tags)"
  ],
  "customRanking": [
    "desc(qualityScore)",
    "desc(avgRating)",
    "desc(unlockCount)",
    "desc(viewCount)"
  ],
  "typoTolerance": true,
  "minWordSizefor1Typo": 4,
  "minWordSizefor2Typos": 8,
  "hitsPerPage": 20,
  "maxValuesPerFacet": 100,
  "attributesToSnippet": [
    "description:50"
  ],
  "snippetEllipsisText": "...",
  "removeStopWords": true,
  "queryLanguages": ["en"],
  "highlightPreTag": "<mark>",
  "highlightPostTag": "</mark>"
}
```

---

## 🔄 Integration Steps

### Step 1: Create Indexing Cloud Function

Create `functions/index.js` (Firebase Cloud Functions):

```javascript
const functions = require('firebase-functions');
const admin = require('firebase-admin');
const algoliasearch = require('algoliasearch');

admin.initializeApp();

const client = algoliasearch(
  functions.config().algolia.app_id,
  functions.config().algolia.admin_key
);
const index = client.initIndex('marketplace_items');

// Index on create
exports.onMarketplaceItemCreate = functions.firestore
  .document('marketplace_notes/{itemId}')
  .onCreate(async (snap, context) => {
    const data = snap.data();
    const objectID = context.params.itemId;

    // Transform to Algolia format
    const record = {
      objectID,
      id: objectID,
      creatorId: data.creatorId,
      creatorName: data.creatorName,
      title: data.title,
      description: data.description,
      subject: data.subject,
      level: data.level,
      contentType: 'note',
      priceLP: data.priceLP,
      qualityScore: data.qualityScore,
      avgRating: data.avgRating,
      viewCount: data.viewCount || 0,
      unlockCount: data.unlockCount || 0,
      tags: data.tags || [],
      thumbnailUrl: data.thumbnailUrl,
      publishedAt: data.publishedAt?._seconds * 1000,
      status: data.status,
      // Note-specific
      pageCount: data.pageCount,
      fileSizeBytes: data.fileSizeBytes,
    };

    return index.saveObject(record);
  });

// Index on update
exports.onMarketplaceItemUpdate = functions.firestore
  .document('marketplace_notes/{itemId}')
  .onUpdate(async (change, context) => {
    const newData = change.after.data();
    const objectID = context.params.itemId;

    const record = {
      objectID,
      // ... same as above
    };

    return index.saveObject(record);
  });

// Delete from index
exports.onMarketplaceItemDelete = functions.firestore
  .document('marketplace_notes/{itemId}')
  .onDelete(async (snap, context) => {
    const objectID = context.params.itemId;
    return index.deleteObject(objectID);
  });
```

### Step 2: Deploy Cloud Functions

```bash
# Set Algolia config
firebase functions:config:set \
  algolia.app_id="YOUR_APP_ID" \
  algolia.admin_key="YOUR_ADMIN_KEY"

# Deploy
firebase deploy --only functions
```

### Step 3: Initial Index Population

Run once to index existing items:

```javascript
// scripts/index_existing_items.js
const admin = require('firebase-admin');
const algoliasearch = require('algoliasearch');

admin.initializeApp();

const client = algoliasearch('APP_ID', 'ADMIN_KEY');
const index = client.initIndex('marketplace_items');

async function indexExistingItems() {
  const snapshot = await admin.firestore()
    .collection('marketplace_notes')
    .where('status', '==', 'published')
    .get();

  const records = snapshot.docs.map(doc => ({
    objectID: doc.id,
    ...transformDocToAlgolia(doc.data()),
  }));

  await index.saveObjects(records);
  console.log(`Indexed ${records.length} items`);
}

indexExistingItems();
```

### Step 4: Initialize in Flutter App

Edit `lib/main.dart`:

```dart
import 'services/marketplace/algolia_search_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize services
  await Firebase.initializeApp();
  
  // 🆕 Initialize Algolia
  AlgoliaSearchService().initialize();
  
  runApp(MyApp());
}
```

### Step 5: Update Marketplace Home Screen

Edit `lib/screens/marketplace/marketplace_home_screen.dart`:

```dart
import '../../services/marketplace/algolia_search_service.dart';

// Replace old search method
Future<void> _performSearch(String query) async {
  setState(() => _isSearching = true);

  try {
    final searchService = AlgoliaSearchService();
    
    // Build filters
    final filters = AlgoliaSearchService.buildFilterString(
      subject: _selectedSubject,
      level: _selectedLevel,
      maxPrice: _maxPrice,
      minQuality: _minQuality,
    );

    // Search
    final result = await searchService.searchItems(
      query: query,
      filters: filters,
      page: 0,
      hitsPerPage: 20,
    );

    setState(() {
      _searchResults = result.items;
      _isSearching = false;
    });

    // Show performance metric
    if (result.isInstantSearch) {
      Logger.info('⚡ Instant search: ${result.processingTimeMS}ms');
    }
  } catch (e) {
    Logger.error('Search error: $e');
    setState(() => _isSearching = false);
  }
}
```

---

## 🎯 Search Features

### 1. Basic Text Search

```dart
final result = await AlgoliaSearchService().searchItems(
  query: 'calculus derivatives',
);
```

### 2. Filtered Search

```dart
final filters = AlgoliaSearchService.buildFilterString(
  subject: 'Mathematics',
  level: 'University',
  maxPrice: 100,
  minRating: 4.0,
);

final result = await AlgoliaSearchService().searchItems(
  query: 'linear algebra',
  filters: filters,
);
```

### 3. Faceted Search (for filter UI)

```dart
final facets = await AlgoliaSearchService().searchWithFacets(
  query: 'physics',
  facets: ['subject', 'level', 'contentType'],
);

// Use facets to build filter chips
// facets['subject'] = {'Physics': 45, 'Mathematics': 30, ...}
```

### 4. Autocomplete Suggestions

```dart
final suggestions = await AlgoliaSearchService().getSuggestions(
  'calcul',  // User typing...
  maxSuggestions: 5,
);

// Returns: ['Calculus I', 'Calculus II', 'Calculus III', ...]
```

### 5. Pagination

```dart
// Page 1
final page1 = await AlgoliaSearchService().searchItems(
  query: 'chemistry',
  page: 0,
  hitsPerPage: 20,
);

// Page 2
final page2 = await AlgoliaSearchService().searchItems(
  query: 'chemistry',
  page: 1,
  hitsPerPage: 20,
);
```

---

## ⚡ Performance Optimization

### 1. Optimize Payload Size

Only retrieve needed attributes:

```dart
final result = await AlgoliaSearchService().searchItems(
  query: 'biology',
  attributesToRetrieve: [
    'id', 'title', 'subject', 'priceLP', 'thumbnailUrl'
  ],
);
```

### 2. Cache Search Results

```dart
final Map<String, AlgoliaSearchResult> _searchCache = {};

Future<AlgoliaSearchResult> _searchWithCache(String query) async {
  if (_searchCache.containsKey(query)) {
    return _searchCache[query]!;
  }

  final result = await AlgoliaSearchService().searchItems(query: query);
  _searchCache[query] = result;
  
  return result;
}
```

### 3. Debounce Search Input

```dart
Timer? _debounceTimer;

void _onSearchChanged(String query) {
  _debounceTimer?.cancel();
  _debounceTimer = Timer(Duration(milliseconds: 300), () {
    _performSearch(query);
  });
}
```

### 4. Prefetch Popular Queries

```dart
Future<void> _prefetchPopularSearches() async {
  final popular = ['calculus', 'physics', 'chemistry'];
  
  for (final query in popular) {
    await AlgoliaSearchService().searchItems(query: query);
  }
}
```

---

## 🐛 Troubleshooting

### Issue: "Invalid API Key"

**Cause:** Wrong API key or not initialized  
**Solution:**
1. Verify keys in Algolia dashboard
2. Check environment variables
3. Ensure `initialize()` called in main.dart

### Issue: "Index does not exist"

**Cause:** Index not created yet  
**Solution:**
1. Go to Algolia dashboard
2. Create index named `marketplace_items`
3. Run initial indexing script

### Issue: "No search results"

**Cause:** Index is empty  
**Solution:**
1. Verify Cloud Functions deployed
2. Check Firestore triggers are working
3. Run manual indexing script
4. Check index in Algolia dashboard

### Issue: "Slow search performance"

**Cause:** Large payloads or poor network  
**Solution:**
1. Use `attributesToRetrieve` to limit fields
2. Enable compression in Algolia settings
3. Choose closer Algolia region
4. Implement caching

### Issue: "Search results don't match Firestore"

**Cause:** Index out of sync  
**Solution:**
1. Check Cloud Function logs
2. Re-run indexing script
3. Verify trigger configuration
4. Clear and rebuild index

---

## 📊 Monitoring & Analytics

### View Search Analytics

1. Go to **Algolia Dashboard → Analytics**
2. Metrics to monitor:
   - Search queries per day
   - Click-through rate
   - No-result searches (improve these!)
   - Popular queries
   - Average response time

### Set Up Alerts

1. Go to **Monitoring → Alerts**
2. Create alerts for:
   - High response time (>100ms)
   - High no-result rate (>10%)
   - API quota approaching limit

---

## 🎓 Best Practices

### DO ✅

- ✅ Use Search-Only API key in client
- ✅ Index only published items
- ✅ Implement debouncing on input
- ✅ Cache frequent searches
- ✅ Monitor search analytics
- ✅ Use filters for better performance
- ✅ Implement infinite scroll with pagination

### DON'T ❌

- ❌ Never expose Admin API key
- ❌ Don't index sensitive data
- ❌ Don't search on every keystroke (debounce!)
- ❌ Don't fetch all attributes if not needed
- ❌ Don't ignore no-result queries
- ❌ Don't skip error handling

---

## 🚀 Next Steps

1. **Setup Algolia account** (15 minutes)
2. **Deploy Cloud Functions** (30 minutes)
3. **Index existing items** (10 minutes)
4. **Test search in app** (15 minutes)
5. **Monitor performance** (ongoing)

---

## 📚 Resources

- **Algolia Docs:** https://www.algolia.com/doc/
- **Flutter Package:** https://pub.dev/packages/algolia
- **Dashboard:** https://www.algolia.com/dashboard
- **Community:** https://discourse.algolia.com/

---

**Status:** ✅ Service Created - Ready for Configuration  
**Performance Target:** <100ms search response time  
**Scalability:** Up to 10,000 items (free tier)  

🔍 **Enterprise search is ready to deploy!**
