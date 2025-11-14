# 🏪 UNIFIED MARKETPLACE - Implementation Plan

**Date:** November 14, 2025  
**Goal:** ONE marketplace for BOTH notes AND flashcard decks  
**User Access:** Dashboard → Marketplace Button → See everything (notes + decks)

---

## 🎯 THE PROBLEM (Current State)

**Current:**
```
Marketplace Button → Marketplace Home Screen
                     ├─ Tab 1: Browse (NOTES only)
                     └─ Tab 2: Trending (NOTES only)
```

**What's Missing:** Flashcard decks are NOT in the marketplace yet!

---

## ✅ THE SOLUTION (Unified Marketplace)

**New Design:**
```
Marketplace Button → Marketplace Home Screen
                     ├─ Content Type Filter: [All] [Notes] [Decks]
                     ├─ Tab 1: Browse (NOTES + DECKS mixed)
                     ├─ Tab 2: Trending (NOTES + DECKS mixed)
                     └─ Tab 3: Categories (by subject)
```

**Key Principle:** 
ONE unified experience where users can:
- Browse BOTH notes and decks together
- Filter by type (All/Notes/Decks)
- Search across both types
- Buy/sell both with same LP economy
- See trending items (notes + decks combined)

---

## 📋 IMPLEMENTATION STRATEGY

### **Phase 1: Create Unified Item Model**

Instead of separate `MarketplaceNote` and `MarketplaceDeck`, create:

**File:** `lib/models/marketplace/marketplace_item.dart`

```dart
enum MarketplaceItemType {
  note,     // PDF study note
  deck,     // Flashcard deck
}

class MarketplaceItem {
  final String id;
  final MarketplaceItemType type; // 🔑 KEY FIELD
  final String creatorId;
  final String creatorName;
  
  // Common fields (both notes & decks)
  final String title;
  final String description;
  final String subject;
  final List<String> tags;
  final int priceLP;
  final double qualityScore; // 0-1
  final double avgRating; // 0-5
  final int ratingCount;
  final int unlockCount;
  final MarketplaceItemStatus status;
  final DateTime publishedAt;
  
  // Note-specific fields (null for decks)
  final String? fileUrl; // PDF URL
  final int? fileSize;
  final int? pageCount;
  
  // Deck-specific fields (null for notes)
  final int? cardCount;
  final List<FlashcardPreview>? previewCards; // First 5 cards
  final String? fullDeckRef; // Firestore subcollection path
  
  // Common metadata
  final Map<String, dynamic> aiAnalysis;
  final double plagiarismScore;
  final bool isAIGenerated; // true if auto-created
}

class FlashcardPreview {
  final String front;
  final String back;
  final String? hint;
}

enum MarketplaceItemStatus {
  pending,
  published,
  removed,
  suspended,
}
```

**Firestore Structure (Unified):**
```
marketplace_items/{itemId}
├─ id: string
├─ type: enum (note | deck) 🔑
├─ creatorId: string
├─ title: string
├─ description: string
├─ subject: string
├─ tags: array<string>
├─ priceLP: number
├─ qualityScore: number (0-1)
├─ status: enum (pending/published/removed)
├─ unlockCount: number
├─ avgRating: number (0-5)
├─ publishedAt: timestamp
├─ aiAnalysis: object
├─ plagiarismScore: number
├─ isAIGenerated: boolean
│
├─ FOR NOTES ONLY:
│   ├─ fileUrl: string (Firebase Storage)
│   ├─ fileSize: number
│   └─ pageCount: number
│
└─ FOR DECKS ONLY:
    ├─ cardCount: number
    ├─ previewCards: array (first 5)
    └─ fullDeckRef: string (path to subcollection)

marketplace_items/{deckId}/cards/{cardId} (ONLY for decks)
├─ front: string
├─ back: string
├─ hint: string (optional)
├─ order: number
└─ metadata: object

marketplace_unlocks/{unlockId}
├─ userId: string
├─ itemId: string 🔑 (works for both notes & decks)
├─ itemType: enum (note | deck) 🔑
├─ creatorId: string
├─ pricePaid: number
└─ unlockedAt: timestamp
```

---

### **Phase 2: Unified Marketplace Service**

**File:** `lib/services/marketplace/marketplace_service.dart` (UPDATE existing)

**Add Methods:**

```dart
class MarketplaceService {
  // Existing methods for notes...
  
  // NEW: Unified methods for both types
  
  /// Publish item (note OR deck)
  Future<MarketplaceItem> publishItem({
    required MarketplaceItemType type,
    required String creatorId,
    required String title,
    required String description,
    required String subject,
    required int priceLp,
    List<String>? tags,
    
    // For notes:
    File? file,
    
    // For decks:
    List<Flashcard>? cards,
  });
  
  /// Unlock item (note OR deck)
  Future<void> unlockItem({
    required String buyerId,
    required String itemId,
    required MarketplaceItemType type,
  });
  
  /// Search items (unified search across both)
  Future<List<MarketplaceItem>> searchItems({
    String? query,
    MarketplaceItemType? typeFilter, // null = all, note = notes only, deck = decks only
    String? subject,
    int? maxPrice,
    double? minQuality,
    int limit = 20,
  });
  
  /// Get trending items (both notes + decks)
  Future<List<MarketplaceItem>> getTrendingItems({
    MarketplaceItemType? typeFilter,
    int limit = 10,
  });
  
  /// Get user's unlocked items (both notes + decks)
  Future<List<MarketplaceItem>> getUnlockedItems(
    String userId, {
    MarketplaceItemType? typeFilter,
  });
  
  /// Get user's published items (both notes + decks)
  Future<List<MarketplaceItem>> getMyItems(
    String creatorId, {
    MarketplaceItemType? typeFilter,
  });
}
```

---

### **Phase 3: Update Marketplace Home Screen**

**File:** `lib/screens/marketplace/marketplace_home_screen.dart` (UPDATE)

**Changes:**

1. **Add Type Filter (Top Bar)**
```dart
enum ContentTypeFilter {
  all,    // Show both notes + decks
  notes,  // Show notes only
  decks,  // Show decks only
}

ContentTypeFilter _typeFilter = ContentTypeFilter.all;
```

2. **Update Search Bar**
```dart
TextField(
  hintText: _typeFilter == ContentTypeFilter.notes 
      ? 'Search notes...'
      : _typeFilter == ContentTypeFilter.decks
          ? 'Search decks...'
          : 'Search marketplace...', // All
)
```

3. **Add Type Filter Buttons**
```dart
Row(
  children: [
    _buildTypeFilterChip('All', ContentTypeFilter.all, Icons.apps),
    _buildTypeFilterChip('Notes', ContentTypeFilter.notes, Icons.description),
    _buildTypeFilterChip('Decks', ContentTypeFilter.decks, Icons.style),
  ],
)
```

4. **Update Data Loading**
```dart
Future<void> _loadData() async {
  // Load wallet
  final wallet = await _lpService.getWallet(widget.userId);
  
  // Load trending items (both notes + decks)
  final trending = await _marketplaceService.getTrendingItems(
    typeFilter: _typeFilter == ContentTypeFilter.all 
        ? null 
        : (_typeFilter == ContentTypeFilter.notes 
            ? MarketplaceItemType.note 
            : MarketplaceItemType.deck),
    limit: 5,
  );
  
  // Load all items
  final items = await _marketplaceService.searchItems(
    typeFilter: _typeFilter == ContentTypeFilter.all ? null : ...,
    limit: 50,
  );
  
  setState(() {
    _wallet = wallet;
    _trendingItems = trending;
    _items = items;
    _isLoading = false;
  });
}
```

5. **Update UI to Show Mixed Items**
```dart
Widget _buildItemCard(MarketplaceItem item) {
  if (item.type == MarketplaceItemType.note) {
    return NoteCard(note: item); // Show PDF icon, page count
  } else {
    return DeckCard(deck: item); // Show cards icon, card count
  }
}
```

---

### **Phase 4: Create Unified Item Card Widget**

**File:** `lib/widgets/marketplace/marketplace_item_card.dart` (NEW)

```dart
class MarketplaceItemCard extends StatelessWidget {
  final MarketplaceItem item;
  final VoidCallback onTap;
  final bool isTrending;
  
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
        child: Column(
          children: [
            // Header (title, creator, type badge)
            _buildHeader(),
            
            // Content preview
            if (item.type == MarketplaceItemType.note)
              _buildNotePreview() // PDF icon, page count, file size
            else
              _buildDeckPreview(), // First 3 flashcards preview
            
            // Footer (price, quality, rating, stats)
            _buildFooter(),
          ],
        ),
      ),
    );
  }
  
  Widget _buildHeader() {
    return Row(
      children: [
        // Type badge
        _buildTypeBadge(),
        
        // Title
        Expanded(child: Text(item.title)),
        
        // Trending badge
        if (isTrending)
          Icon(Icons.local_fire_department, color: Colors.orange),
      ],
    );
  }
  
  Widget _buildTypeBadge() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: item.type == MarketplaceItemType.note 
            ? Colors.blue.withOpacity(0.2)
            : Colors.purple.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            item.type == MarketplaceItemType.note 
                ? Icons.description 
                : Icons.style,
            size: 14,
            color: item.type == MarketplaceItemType.note 
                ? Colors.blue 
                : Colors.purple,
          ),
          SizedBox(width: 4),
          Text(
            item.type == MarketplaceItemType.note ? 'NOTE' : 'DECK',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: item.type == MarketplaceItemType.note 
                  ? Colors.blue 
                  : Colors.purple,
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildNotePreview() {
    return Row(
      children: [
        Icon(Icons.picture_as_pdf, size: 40),
        SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${item.pageCount} pages'),
            Text(item.fileSizeFormatted),
          ],
        ),
      ],
    );
  }
  
  Widget _buildDeckPreview() {
    return Column(
      children: [
        Icon(Icons.style, size: 40),
        Text('${item.cardCount} flashcards'),
        if (item.previewCards != null && item.previewCards!.isNotEmpty)
          ...item.previewCards!.take(3).map((card) => 
            Text('• ${card.front}', maxLines: 1, overflow: TextOverflow.ellipsis)
          ),
      ],
    );
  }
  
  Widget _buildFooter() {
    return Row(
      children: [
        // Price
        Container(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.orange.withOpacity(0.2),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Icon(Icons.monetization_on, size: 14, color: Colors.orange),
              SizedBox(width: 4),
              Text('${item.priceLP} LP', style: TextStyle(color: Colors.orange)),
            ],
          ),
        ),
        
        Spacer(),
        
        // Quality badge
        _buildQualityBadge(),
        
        // Rating
        Row(
          children: [
            Icon(Icons.star, size: 14, color: Colors.amber),
            Text('${item.avgRating.toStringAsFixed(1)}'),
            Text('(${item.ratingCount})'),
          ],
        ),
        
        // Unlocks
        Row(
          children: [
            Icon(Icons.download, size: 14),
            Text('${item.unlockCount}'),
          ],
        ),
      ],
    );
  }
}
```

---

### **Phase 5: Update Publishing Flow**

**File:** `lib/screens/marketplace/publish_screen.dart` (NEW - replace publish_note_screen.dart)

```dart
class PublishScreen extends StatefulWidget {
  @override
  State<PublishScreen> createState() => _PublishScreenState();
}

class _PublishScreenState extends State<PublishScreen> {
  MarketplaceItemType _selectedType = MarketplaceItemType.note;
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Publish to Marketplace')),
      body: Column(
        children: [
          // Type selector
          Row(
            children: [
              _buildTypeButton(
                'Publish Note',
                MarketplaceItemType.note,
                Icons.description,
              ),
              _buildTypeButton(
                'Publish Deck',
                MarketplaceItemType.deck,
                Icons.style,
              ),
            ],
          ),
          
          // Content
          Expanded(
            child: _selectedType == MarketplaceItemType.note
                ? _buildNotePublishForm()
                : _buildDeckPublishForm(),
          ),
        ],
      ),
    );
  }
  
  Widget _buildNotePublishForm() {
    return Column(
      children: [
        // File picker
        // Title, description
        // Subject, tags
        // Price (AI-suggested)
        // [Publish] button
      ],
    );
  }
  
  Widget _buildDeckPublishForm() {
    return Column(
      children: [
        // Deck selector (from user's flashcard collection)
        // Title, description
        // Subject, tags
        // Price (AI-suggested based on card count)
        // Preview (first 5 cards)
        // [Publish] button
      ],
    );
  }
}
```

---

### **Phase 6: Update Menu Options**

**In MarketplaceHomeScreen, update menu:**

```dart
PopupMenuButton<String>(
  itemBuilder: (context) => [
    PopupMenuItem(
      value: 'publish',
      child: Row(
        children: [
          Icon(Icons.add_circle_outline),
          Text('Publish Content'), // Changed from "Publish Note"
        ],
      ),
    ),
    PopupMenuItem(
      value: 'my_items',
      child: Row(
        children: [
          Icon(Icons.inventory),
          Text('My Items'), // Changed from "My Unlocked Notes"
        ],
      ),
    ),
    PopupMenuItem(
      value: 'earnings',
      child: Row(
        children: [
          Icon(Icons.account_balance_wallet),
          Text('My Earnings'),
        ],
      ),
    ),
  ],
  onSelected: (value) {
    switch (value) {
      case 'publish':
        Navigator.push(context, MaterialPageRoute(
          builder: (_) => PublishScreen(), // New unified screen
        ));
        break;
      case 'my_items':
        Navigator.push(context, MaterialPageRoute(
          builder: (_) => MyItemsScreen(), // Shows both notes + decks
        ));
        break;
      case 'earnings':
        Navigator.push(context, MaterialPageRoute(
          builder: (_) => MyEarningsScreen(),
        ));
        break;
    }
  },
);
```

---

### **Phase 7: Update Detail Screens**

**File:** `lib/screens/marketplace/item_detail_screen.dart` (NEW)

```dart
class ItemDetailScreen extends StatelessWidget {
  final MarketplaceItem item;
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(item.title),
        actions: [
          // Type badge
          _buildTypeBadge(item.type),
        ],
      ),
      body: item.type == MarketplaceItemType.note
          ? _buildNoteDetails()
          : _buildDeckDetails(),
      bottomNavigationBar: _buildUnlockButton(),
    );
  }
  
  Widget _buildNoteDetails() {
    return Column(
      children: [
        // PDF preview (first page)
        // Description
        // Creator info
        // Stats (pages, size, quality, rating)
        // Reviews
      ],
    );
  }
  
  Widget _buildDeckDetails() {
    return Column(
      children: [
        // Flashcard preview (first 5 cards, swipeable)
        // Description
        // Creator info
        // Stats (card count, quality, rating, study sessions)
        // Reviews
      ],
    );
  }
  
  Widget _buildUnlockButton() {
    return ElevatedButton(
      onPressed: () => _unlockItem(),
      child: Text('Unlock with ${item.priceLP} LP'),
    );
  }
  
  Future<void> _unlockItem() async {
    await marketplaceService.unlockItem(
      buyerId: userId,
      itemId: item.id,
      type: item.type,
    );
    
    // Show success
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          item.type == MarketplaceItemType.note
              ? 'Note unlocked! View in My Items'
              : 'Deck unlocked! Imported to your flashcards',
        ),
      ),
    );
  }
}
```

---

## 🎨 UI/UX FLOW (Final Experience)

### **User Journey:**

```
1. USER OPENS APP
   ↓
2. Dashboard → Marketplace Button (storefront icon)
   ↓
3. Marketplace Home Screen
   ├─ Top: Search bar
   ├─ Type filters: [All] [Notes] [Decks] 👈 NEW
   ├─ Subject filters: [All] [Math] [Science]...
   ├─ Sort: [Recent] [Popular] [Price] [Quality]
   ├─ Tabs:
   │   ├─ Browse (mixed notes + decks)
   │   └─ Trending (mixed notes + decks)
   └─ Items:
       ├─ 📄 "Calculus Notes" (Note, 150 LP)
       ├─ 🎴 "Biology Deck" (Deck, 100 LP)
       ├─ 📄 "History Notes" (Note, 200 LP)
       └─ 🎴 "Chemistry Deck" (Deck, 120 LP)
   ↓
4. User taps "Biology Deck"
   ↓
5. Deck Detail Screen
   ├─ Preview: Shows first 5 flashcards (swipeable)
   ├─ Info: 50 cards, Quality: 85%, Rating: 4.5★
   ├─ Creator: John Doe (Gold Badge)
   ├─ AI-generated badge
   └─ [Unlock with 100 LP]
   ↓
6. User clicks [Unlock]
   ↓
7. Transaction:
   ├─ User: -100 LP
   ├─ Creator: +70 LP (70%)
   └─ Platform: +30 LP (30%)
   ↓
8. Deck imported to user's personal flashcard collection
   ↓
9. User can now study it (integrated with spaced repetition)
```

---

## 🔄 AUTO-GENERATION INTEGRATION

### **Publish Suggestions (AI-Powered):**

**After Document Upload:**
```
"Your document has been analyzed!
 We found 2 publishable items:
 
 📄 Note: 'Biology Chapter 3' (25 pages)
    Suggested price: 150 LP
    Estimated earnings: 105 LP per unlock
    
 �� Deck: 'Biology Flashcards' (50 cards)
    Suggested price: 100 LP
    Estimated earnings: 70 LP per unlock
    
 [Publish Both] [Customize]"
```

**After Timetable Generation:**
```
"Your weekly timetable is ready!
 We generated 3 high-quality flashcard decks:
 
 🎴 Math Calculus (40 cards, quality: 85%)
 🎴 Physics Mechanics (35 cards, quality: 90%)
 🎴 Chemistry Organic (45 cards, quality: 88%)
 
 Publish all to marketplace?
 Estimated total earnings: 420 LP per student
 
 [Publish All] [Review First]"
```

---

## ✅ IMPLEMENTATION CHECKLIST

### **Week 1: Core Implementation**
- [ ] Day 1: Create `MarketplaceItem` unified model
- [ ] Day 2: Update Firestore structure to `marketplace_items`
- [ ] Day 3: Update `MarketplaceService` with unified methods
- [ ] Day 4: Create `MarketplaceItemCard` widget
- [ ] Day 5: Update `MarketplaceHomeScreen` with type filters

### **Week 2: Integration & Polish**
- [ ] Day 6: Create unified `PublishScreen`
- [ ] Day 7: Create unified `ItemDetailScreen`
- [ ] Day 8: Update menu options and navigation
- [ ] Day 9: Integrate auto-generation hooks
- [ ] Day 10: Testing & deployment

---

## 🎯 KEY BENEFITS

### **For Users:**
- ✅ ONE place to find everything (notes + decks)
- ✅ Unified search (find what you need faster)
- ✅ Consistent experience (same UI, same flow)
- ✅ Filter by type when needed

### **For Developers:**
- ✅ Single service layer (easier to maintain)
- ✅ Unified data model (less duplication)
- ✅ Reusable components (one card widget for both)
- ✅ Scalable architecture (add more types later: quizzes, videos, etc.)

### **For the System:**
- ✅ Unified LP economy (same transactions for both)
- ✅ Unified quality scoring (same AI for both)
- ✅ Unified trending algorithm (compete fairly)
- ✅ Unified discovery (better recommendations)

---

## 🚀 MIGRATION STRATEGY

### **Phase 1: Keep Both Collections (Transition)**
```
marketplace_notes/{noteId}  ← Existing
marketplace_items/{itemId}  ← New (both notes + decks)
```

### **Phase 2: Data Migration Script**
```dart
Future<void> migrateNotesToItems() async {
  // For each note in marketplace_notes:
  //   1. Create MarketplaceItem with type=note
  //   2. Copy all fields
  //   3. Save to marketplace_items
  //   4. Keep old note doc (for rollback)
}
```

### **Phase 3: Update Service**
```dart
// Old: searchNotes() → deprecated
// New: searchItems(typeFilter: note) → active
```

### **Phase 4: Cleanup**
```
After 1 month (when stable):
- Archive marketplace_notes collection
- Remove deprecated methods
```

---

## 📊 SUCCESS METRICS

**Technical:**
- ✅ One unified marketplace collection
- ✅ Search works across both types
- ✅ Filter by type works
- ✅ Publish works for both
- ✅ Purchase works for both

**User Experience:**
- ✅ Users can find both notes + decks in one place
- ✅ Type badges clearly differentiate items
- ✅ Preview shows appropriate content
- ✅ Purchase flow is seamless

**Business:**
- ✅ More content in marketplace (notes + decks)
- ✅ More earning opportunities (creators)
- ✅ More LP circulation (economy)
- ✅ Higher engagement (more to browse)

---

**Status:** Ready to implement! 🚀

**Recommendation:** Start with Phase 1 (unified model) and work through systematically.
