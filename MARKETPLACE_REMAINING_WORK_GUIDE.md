# 🚀 MARKETPLACE - REMAINING WORK QUICK REFERENCE

**Status:** 47% Complete (8/17 Features Done)  
**Next Milestone:** Item Detail Screen + Deck Publishing (Target: 65% Complete)

---

## 🎯 WEEK 2 PRIORITY TASKS

### Day 1-2: Item Detail Screen Enhancement
**File:** `lib/screens/marketplace/item_detail_screen.dart`

**Add These Components:**

```dart
// 1. Wishlist Heart Button (Top Right)
IconButton(
  icon: Icon(_isInWishlist ? Icons.favorite : Icons.favorite_border),
  color: _isInWishlist ? Colors.red : Colors.white,
  onPressed: () async {
    await _marketplaceService.toggleWishlist(userId, itemId);
    setState(() => _isInWishlist = !_isInWishlist);
  },
)

// 2. Similar Items Section (After Description)
_buildSectionHeader('Similar Items'),
FutureBuilder(
  future: _marketplaceService.getSimilarItems(itemId),
  builder: (context, snapshot) {
    return HorizontalItemScroll(items: snapshot.data);
  },
)

// 3. Comments/Q&A Section (Bottom)
_buildSectionHeader('Questions & Reviews'),
FutureBuilder(
  future: _marketplaceService.getComments(itemId),
  builder: (context, snapshot) {
    return CommentsList(comments: snapshot.data);
  },
)

// 4. Version History (If currentVersion > 1)
if (item.currentVersion > 1)
  _buildVersionHistory(),

// 5. Creator Follow Button (Below Creator Name)
if (userId != item.creatorId)
  FollowButton(
    creatorId: item.creatorId,
    isFollowing: _isFollowing,
    onToggle: () => _toggleFollow(),
  ),
```

**Estimated Time:** 2 days

---

### Day 3: Deck Publishing UI
**File:** `lib/screens/marketplace/publish_note_screen.dart`

**Changes Needed:**

```dart
// 1. Rename file to publish_item_screen.dart (or keep and extend)

// 2. Add content type selector at top
SegmentedButton(
  segments: [
    ButtonSegment(value: 'note', label: Text('Note')),
    ButtonSegment(value: 'deck', label: Text('Deck')),
  ],
  selected: {_selectedType},
  onSelectionChanged: (Set<String> newSelection) {
    setState(() => _selectedType = newSelection.first);
  },
)

// 3. Show different forms based on type
if (_selectedType == 'note')
  _buildNotePublishForm()
else
  _buildDeckPublishForm()

// 4. Deck form should include:
// - Deck selection dropdown
// - Preview first 5 cards
// - Card count display  
// - Difficulty distribution chart
// - Source attribution (if AI-generated)
```

**Estimated Time:** 1 day

---

### Day 4-5: Creator Analytics Dashboard
**File:** `lib/screens/marketplace/my_earnings_screen.dart`

**Transform into Full Dashboard:**

```dart
// 1. Top KPI Cards Row
Row(
  children: [
    KPICard(title: 'Total Views', value: analytics['totalViews'], icon: Icons.visibility),
    KPICard(title: 'Unlocks', value: analytics['totalUnlocks'], icon: Icons.lock_open),
    KPICard(title: 'Revenue', value: '${analytics['totalRevenue']} LP', icon: Icons.bolt),
    KPICard(title: 'Avg Rating', value: analytics['avgRating'], icon: Icons.star),
  ],
)

// 2. Revenue Chart (30 days)
RevenueChart(
  data: analytics['revenueByDay'],
  height: 200,
)

// 3. Top Items Performance Table
DataTable(
  columns: ['Item', 'Views', 'Unlocks', 'Revenue', 'Rating'],
  rows: analytics['topItems'].map((item) => DataRow(...)),
)

// 4. Engagement Metrics
EngagementCard(
  wishlists: analytics['totalWishlists'],
  comments: analytics['totalComments'],
  followers: analytics['followerCount'],
)

// 5. Conversion Rate Indicator
ConversionRateWidget(
  rate: analytics['conversionRate'],
  trend: analytics['conversionTrend'],
)
```

**Backend Already Ready:**
```dart
final analytics = await _marketplaceService.getCreatorAnalytics(userId);
// Returns: totalItems, totalViews, totalUnlocks, totalRevenue, 
//          avgRating, conversionRate, topItems, etc.
```

**Estimated Time:** 2 days

---

## 🔍 WEEK 3 PRIORITY TASKS

### Day 1-2: Algolia Search Integration

**1. Install Package:**
```yaml
# pubspec.yaml
dependencies:
  algolia: ^1.1.2
```

**2. Create Service:**
```dart
// lib/services/marketplace/algolia_search_service.dart
class AlgoliaSearchService {
  final algolia = Algolia.init(
    applicationId: 'YOUR_APP_ID',
    apiKey: 'YOUR_SEARCH_KEY',
  );
  
  Future<List<MarketplaceItem>> search(String query) async {
    final index = algolia.instance.index('marketplace_items');
    final results = await index.query(query).getObjects();
    return results.hits.map((h) => MarketplaceItem.fromAlgolia(h)).toList();
  }
}
```

**3. Replace in marketplace_home_screen.dart:**
```dart
// OLD
final items = await _marketplaceService.searchItems(query: query);

// NEW
final items = await _algoliaSearchService.search(query);
```

**Benefits:**
- Sub-100ms search
- Typo tolerance
- Faceted filtering
- Instant results

**Estimated Time:** 2 days

---

### Day 3: Enhanced Preview System

**For Notes (PDF Preview):**
```dart
// Generate first-page preview on upload
Future<String> _generatePdfPreview(File pdfFile) async {
  final pdf = await PdfDocument.openFile(pdfFile.path);
  final firstPage = await pdf.getPage(0);
  final image = await firstPage.render();
  
  // Upload to Firebase Storage
  final previewUrl = await _uploadPreview(image);
  return previewUrl;
}

// Show in item detail
Image.network(item.previewUrl),
```

**For Decks (Interactive Flip Cards):**
```dart
// Show first 5 cards as flip cards
PageView.builder(
  itemCount: min(5, item.previewCards.length),
  itemBuilder: (context, index) {
    return FlipCard(
      front: CardFace(text: item.previewCards[index].front),
      back: CardFace(text: item.previewCards[index].back),
    );
  },
)
```

**Estimated Time:** 1 day

---

## 📋 QUICK CHECKLIST

### Before Starting Each Task
- [ ] Read current file implementation
- [ ] Check for existing similar features
- [ ] Review service methods available
- [ ] Check data models support needed fields
- [ ] Plan UI layout on paper first

### While Implementing
- [ ] Test each component independently
- [ ] Check for compilation errors frequently
- [ ] Use existing theme colors/styles
- [ ] Add haptic feedback on interactions
- [ ] Handle loading/error/empty states
- [ ] Make responsive for different screen sizes

### After Completing Each Task
- [ ] Run `flutter analyze` - Should show 0 issues
- [ ] Test on emulator - Should work smoothly
- [ ] Check performance - Should be responsive
- [ ] Review code quality - Should be clean
- [ ] Update progress document
- [ ] Commit with descriptive message

---

## 🎯 SUCCESS CRITERIA

### Item Detail Screen ✅ When:
- Wishlist button animates smoothly
- Similar items scroll horizontally
- Comments load and display correctly
- Version history shows if multiple versions
- Follow button works and updates count

### Deck Publishing ✅ When:
- Can select deck from user's decks
- Preview shows first 5 cards
- Quality metrics display
- Publishing succeeds without errors
- Deck appears in marketplace

### Creator Dashboard ✅ When:
- All KPIs load and display
- Revenue chart shows 30-day data
- Top items table is sortable
- Conversion rate calculates correctly
- Dashboard is beautiful and useful

### Algolia Search ✅ When:
- Search returns results in <100ms
- Typos are handled gracefully
- Results are relevant
- Filters work correctly
- UI feels instant

---

## 🚨 COMMON PITFALLS TO AVOID

### 1. Not Handling Null/Empty States
```dart
// ❌ BAD
Text(item.title)

// ✅ GOOD  
Text(item.title ?? 'Untitled')
```

### 2. Not Using Existing Services
```dart
// ❌ BAD - Reimplementing
final items = await _firestore.collection('marketplace_items')...

// ✅ GOOD - Using service
final items = await _marketplaceService.searchItems(...)
```

### 3. Forgetting Haptic Feedback
```dart
// ❌ BAD
onPressed: () => doSomething(),

// ✅ GOOD
onPressed: () {
  _haptics.lightImpact();
  doSomething();
},
```

### 4. Not Checking Existing Data
```dart
// ❌ BAD - Assuming data exists
item.previewCards[0].front

// ✅ GOOD - Safe access
item.previewCards?.isNotEmpty == true 
  ? item.previewCards![0].front 
  : 'No preview'
```

### 5. Hardcoding Colors
```dart
// ❌ BAD
color: Color(0xFFFFD700)

// ✅ GOOD
color: context.warningColor
```

---

## 💡 HELPFUL CODE SNIPPETS

### Load Data with Loading State
```dart
Future<void> _loadData() async {
  setState(() => _isLoading = true);
  try {
    final data = await _service.getData();
    if (mounted) {
      setState(() {
        _data = data;
        _isLoading = false;
      });
    }
  } catch (e) {
    if (mounted) {
      setState(() => _isLoading = false);
      _showError(e.toString());
    }
  }
}
```

### Horizontal Scroll Section
```dart
Widget _buildHorizontalSection(String title, List<Item> items) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 12),
      SizedBox(
        height: 180,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: items.length,
          itemBuilder: (context, index) => _buildCard(items[index]),
        ),
      ),
    ],
  );
}
```

### Bottom Sheet Modal
```dart
void _showBottomSheet() {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (context) => Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: YourContent(),
    ),
  );
}
```

---

## 📞 NEED HELP?

### Check These First:
1. **Existing Implementation** - Look at similar features in codebase
2. **Service Methods** - Check marketplace_service.dart for available methods
3. **Model Fields** - Check marketplace_item.dart for available data
4. **Theme Helper** - Use context.primaryColor, context.textPrimary, etc.
5. **Error Messages** - Read compilation errors carefully

### Common Issues & Solutions:
| Issue | Solution |
|-------|----------|
| Null pointer | Add null checks `?.` |
| Type mismatch | Cast with `as` or convert |
| State not updating | Wrap in `setState()` |
| Async not awaiting | Add `await` keyword |
| Widget not rebuilding | Use `StatefulWidget` |

---

**🎯 Goal: Reach 65% Completion by End of Week 2**  
**🚀 Current: 47% Complete**  
**📈 Target: +18% Progress (3 Major Features)**

**You Got This! 💪**
