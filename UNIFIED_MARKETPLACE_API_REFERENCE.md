# 🏪 Unified Marketplace API Reference

Quick reference for the unified marketplace system that handles BOTH notes and flashcard decks.

---

## 📚 Import

```dart
import 'package:flaire/services/marketplace/marketplace_service.dart';
import 'package:flaire/models/marketplace/marketplace_item.dart';
```

---

## 🆕 Publishing

### Publish a Note (PDF)

```dart
final marketplaceService = MarketplaceService();

final item = await marketplaceService.publishItem(
  type: MarketplaceItemType.note,
  creatorId: userId,
  title: "Advanced Calculus Notes",
  description: "Comprehensive notes covering derivatives and integrals",
  subject: "Mathematics",
  priceLp: 150,
  tags: ["calculus", "mathematics", "university"],
  
  // Note-specific
  file: File('/path/to/calculus.pdf'),
  level: "University", // Optional
);

// Returns MarketplaceItem with:
// - id, fileUrl, pageCount, fileSize
// - qualityScore (AI-generated)
// - status (published/pending/removed)
```

### Publish a Deck (Flashcards)

```dart
final flashcards = [
  Flashcard(
    front: "What is the derivative of x²?",
    back: "2x",
    hint: "Use the power rule",
    // ... other fields
  ),
  // ... more cards
];

final item = await marketplaceService.publishItem(
  type: MarketplaceItemType.deck,
  creatorId: userId,
  title: "Calculus Derivatives Deck",
  description: "100 practice questions on derivatives",
  subject: "Mathematics",
  priceLp: 100,
  tags: ["calculus", "derivatives", "practice"],
  
  // Deck-specific
  cards: flashcards,
  isAIGenerated: true, // Optional - if auto-generated
  sourceDocumentId: docId, // Optional - reference to source
);

// Returns MarketplaceItem with:
// - id, cardCount, previewCards (first 5)
// - fullDeckRef (Firestore path to all cards)
// - qualityScore (AI-generated)
```

**LP Rewards:**
- Both types: +20 LP for publishing
- Transaction type: `LPTransactionType.notePublished` or `deckPublished`

---

## 🔍 Searching

### Search All Items (Notes + Decks)

```dart
final items = await marketplaceService.searchItems(
  query: "calculus",
  subject: "Mathematics",
  maxPrice: 200,
  minQuality: 0.7,
  limit: 20,
);

// Returns List<MarketplaceItem> with mixed types
// User sees BOTH notes and decks matching "calculus"
```

### Search Only Notes

```dart
final notes = await marketplaceService.searchItems(
  query: "calculus",
  typeFilter: MarketplaceItemType.note, // 📄 Notes only
  subject: "Mathematics",
  limit: 20,
);
```

### Search Only Decks

```dart
final decks = await marketplaceService.searchItems(
  query: "calculus",
  typeFilter: MarketplaceItemType.deck, // 🎴 Decks only
  subject: "Mathematics",
  limit: 20,
);
```

---

## 🔥 Trending Items

### Get All Trending (Mixed)

```dart
final trending = await marketplaceService.getTrendingItems(
  limit: 10,
);

// Returns top 10 items (notes + decks) most unlocked in last 7 days
```

### Get Trending Notes Only

```dart
final trendingNotes = await marketplaceService.getTrendingItems(
  typeFilter: MarketplaceItemType.note,
  limit: 10,
);
```

### Get Trending Decks Only

```dart
final trendingDecks = await marketplaceService.getTrendingItems(
  typeFilter: MarketplaceItemType.deck,
  limit: 10,
);
```

---

## 💰 Unlocking (Purchasing)

### Unlock Any Item (Note or Deck)

```dart
try {
  await marketplaceService.unlockItem(
    buyerId: userId,
    itemId: item.id,
  );
  
  // Success!
  // - LP deducted from buyer (-150 LP)
  // - Creator receives 70% (+105 LP)
  // - Platform keeps 30% (45 LP)
  // - If deck: Auto-imported to user's flashcard collection ✨
  
} catch (e) {
  // Handle errors:
  // - "Item not found"
  // - "Item already unlocked"
  // - "Cannot purchase your own item"
  // - "Insufficient LP balance"
}
```

**What Happens for Decks:**
1. LP transaction processed (70/30 split)
2. Unlock record created
3. **Deck auto-imported** to `users/{userId}/flashcard_decks`
4. All cards copied to user's collection
5. User can immediately start studying!

**LP Transactions:**
- Buyer: `-priceLP` (`LPTransactionType.notePurchased` or `deckPurchased`)
- Creator: `+priceLP * 0.70` (`LPTransactionType.noteSold` or `deckSold`)

---

## 📂 User's Library

### Get All Unlocked Items

```dart
final unlocked = await marketplaceService.getUnlockedItems(userId);

// Returns all purchased notes + decks
```

### Get Only Unlocked Notes

```dart
final unlockedNotes = await marketplaceService.getUnlockedItems(
  userId,
  typeFilter: MarketplaceItemType.note,
);
```

### Get Only Unlocked Decks

```dart
final unlockedDecks = await marketplaceService.getUnlockedItems(
  userId,
  typeFilter: MarketplaceItemType.deck,
);
```

---

## 👤 Creator Dashboard

### Get All Published Items

```dart
final myItems = await marketplaceService.getMyItems(creatorId);

// Returns all published notes + decks by this creator
// Includes all statuses: pending, published, removed
```

### Get Only Published Notes

```dart
final myNotes = await marketplaceService.getMyItems(
  creatorId,
  typeFilter: MarketplaceItemType.note,
);
```

### Get Only Published Decks

```dart
final myDecks = await marketplaceService.getMyItems(
  creatorId,
  typeFilter: MarketplaceItemType.deck,
);
```

---

## 🏷️ Type Checking

```dart
if (item.isNote) {
  // It's a PDF note
  final url = item.fileUrl!;
  final pages = item.pageCount!;
  final size = item.fileSizeFormatted; // "2.5 MB"
}

if (item.isDeck) {
  // It's a flashcard deck
  final cards = item.cardCount!;
  final preview = item.previewCards!; // First 5 cards
  final deckRef = item.fullDeckRef!; // Firestore path
}
```

---

## 🎨 Display Helpers

```dart
// Type display name
print(item.typeDisplayName); // "Note" or "Deck"

// Quality badge
print(item.qualityBadge); // "Gold" (0.8-1.0)
                          // "Silver" (0.6-0.8)
                          // "Bronze" (0.4-0.6)
                          // "Standard" (<0.4)

// File size (notes only)
if (item.isNote) {
  print(item.fileSizeFormatted); // "2.5 MB"
}

// Creator earnings (70% of total revenue)
print(item.creatorEarnings); // 70% of (priceLP * unlockCount)
```

---

## 🗄️ Firestore Structure

### marketplace_items (Unified Collection)

```
marketplace_items/{itemId}
├─ type: "note" | "deck"  🔑 KEY FIELD
├─ creatorId: "user123"
├─ title: "Advanced Calculus"
├─ description: "..."
├─ subject: "Mathematics"
├─ tags: ["calculus", "math"]
├─ priceLP: 150
├─ qualityScore: 0.85
├─ avgRating: 4.5
├─ unlockCount: 42
├─ status: "published"
├─ publishedAt: Timestamp
│
├─ (IF NOTE)
│   ├─ fileUrl: "gs://..."
│   ├─ pageCount: 20
│   └─ fileSize: 2500000
│
└─ (IF DECK)
    ├─ cardCount: 100
    ├─ previewCards: [...]  (first 5)
    ├─ fullDeckRef: "deck_abc123"
    └─ isAIGenerated: true
```

### marketplace_decks (Full Deck Storage)

```
marketplace_decks/{deckId}/cards/{cardId}
├─ front: "What is...?"
├─ back: "Answer"
├─ hint: "Think about..."
├─ order: 0
└─ (Full Flashcard data)
```

### marketplace_unlocks (Purchase Records)

```
marketplace_unlocks/{unlockId}
├─ userId: "buyer123"
├─ itemId: "item_abc"
├─ itemType: "note" | "deck"  🆕
├─ creatorId: "creator456"
├─ pricePaid: 150
└─ unlockedAt: Timestamp
```

### users/{userId}/flashcard_decks (Purchased Decks)

```
users/{userId}/flashcard_decks/{deckId}
├─ title: "Calculus Derivatives"
├─ isPurchased: true  🆕
├─ marketplaceItemId: "item_abc"  🆕
└─ cards/{cardId} (imported from marketplace)
```

---

## 🔄 Migration from Old API

### Old (Notes Only):

```dart
// ❌ OLD API
await marketplaceService.publishNote(
  file: pdf,
  title: "Notes",
  // ...
);

final notes = await marketplaceService.searchNotes(
  query: "math",
);

await marketplaceService.unlockNote(
  buyerId: uid,
  noteId: id,
);
```

### New (Unified):

```dart
// ✅ NEW API
await marketplaceService.publishItem(
  type: MarketplaceItemType.note,
  file: pdf,
  title: "Notes",
  // ...
);

final items = await marketplaceService.searchItems(
  query: "math",
  typeFilter: MarketplaceItemType.note, // Optional
);

await marketplaceService.unlockItem(
  buyerId: uid,
  itemId: id, // Works for both notes & decks!
);
```

---

## 💡 Best Practices

### 1. Always Check Type Before Accessing Type-Specific Fields

```dart
if (item.isNote && item.fileUrl != null) {
  openPdf(item.fileUrl!);
}

if (item.isDeck && item.previewCards != null) {
  showCardPreview(item.previewCards!);
}
```

### 2. Use Type Filters in UI

```dart
// User clicks [Notes] filter
final notes = await searchItems(
  query: searchQuery,
  typeFilter: MarketplaceItemType.note,
);

// User clicks [All] filter
final all = await searchItems(
  query: searchQuery,
  typeFilter: null, // Shows both
);
```

### 3. Handle Auto-Import for Decks

```dart
// After unlocking, if deck:
if (item.isDeck) {
  // Deck is auto-imported! Show success message:
  showSnackbar("Deck added to your collection! Start studying now.");
  
  // Navigate to study screen
  navigateToFlashcards();
}
```

### 4. Display Type Badges

```dart
Widget buildItemCard(MarketplaceItem item) {
  return Card(
    child: Column(
      children: [
        // Type badge
        Chip(
          label: Text(item.isNote ? "📄 NOTE" : "🎴 DECK"),
        ),
        
        Text(item.title),
        Text("${item.priceLP} LP"),
        
        // Quality badge
        Chip(
          label: Text(item.qualityBadge),
          backgroundColor: _getQualityColor(item.qualityScore),
        ),
      ],
    ),
  );
}
```

---

## 🧪 Example: Full Publishing Flow

```dart
Future<void> publishMyDeck() async {
  final service = MarketplaceService();
  
  // 1. Prepare flashcards
  final cards = await generateFlashcardsFromDocument(docId);
  
  // 2. Publish to marketplace
  try {
    final item = await service.publishItem(
      type: MarketplaceItemType.deck,
      creatorId: FirebaseAuth.instance.currentUser!.uid,
      title: "My Study Deck",
      description: "100 practice questions",
      subject: "Computer Science",
      priceLp: 100,
      tags: ["algorithms", "data structures"],
      cards: cards,
      isAIGenerated: true,
      sourceDocumentId: docId,
    );
    
    // 3. Success!
    print("Published! Item ID: ${item.id}");
    print("Quality Score: ${item.qualityScore}");
    print("Status: ${item.status}");
    print("You earned +20 LP!");
    
    if (item.status == MarketplaceItemStatus.published) {
      showSnackbar("✅ Deck published successfully!");
    } else if (item.status == MarketplaceItemStatus.pending) {
      showSnackbar("⏳ Deck pending review (flagged by AI)");
    }
    
  } catch (e) {
    showSnackbar("❌ Failed to publish: $e");
  }
}
```

---

## 📊 Analytics

### Creator Dashboard Example

```dart
Future<void> showCreatorStats(String creatorId) async {
  final service = MarketplaceService();
  
  // Get all published items
  final myNotes = await service.getMyItems(
    creatorId,
    typeFilter: MarketplaceItemType.note,
  );
  final myDecks = await service.getMyItems(
    creatorId,
    typeFilter: MarketplaceItemType.deck,
  );
  
  // Calculate totals
  int totalNotes = myNotes.length;
  int totalDecks = myDecks.length;
  
  int totalEarnings = 0;
  int totalUnlocks = 0;
  
  for (final item in [...myNotes, ...myDecks]) {
    totalEarnings += item.creatorEarnings;
    totalUnlocks += item.unlockCount;
  }
  
  print("📄 Notes: $totalNotes");
  print("🎴 Decks: $totalDecks");
  print("💰 Total Earnings: $totalEarnings LP");
  print("🔓 Total Unlocks: $totalUnlocks");
}
```

---

## 🚀 Quick Start Checklist

- [x] Import MarketplaceService
- [x] Import MarketplaceItem & MarketplaceItemType
- [ ] Update UI to show type filters: [All] [Notes] [Decks]
- [ ] Use `searchItems()` instead of `searchNotes()`
- [ ] Use `unlockItem()` for both types
- [ ] Handle deck auto-import after purchase
- [ ] Display type badges in item cards
- [ ] Test publishing both notes & decks
- [ ] Test filtering by type
- [ ] Test unified search

---

**Last Updated:** November 14, 2025  
**API Version:** 2.0 (Unified Marketplace)  
**Status:** Production Ready ✅
