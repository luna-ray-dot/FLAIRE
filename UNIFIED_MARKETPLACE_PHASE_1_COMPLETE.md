# ✅ UNIFIED MARKETPLACE - Phase 1 Complete

**Date:** November 14, 2025  
**Status:** Model Created Successfully

---

## 🎯 WHAT WAS CREATED

### **File:** `lib/models/marketplace/marketplace_item.dart`

**Purpose:** Unified model for BOTH PDF notes AND flashcard decks

---

## 🔑 KEY FEATURES

### **1. Single Model for Both Types**

```dart
class MarketplaceItem {
  final MarketplaceItemType type;  // 🔑 note or deck
  
  // Common fields (both types):
  final String title;
  final String description;
  final int priceLP;
  final double qualityScore;
  final double avgRating;
  // ... etc
  
  // Note-specific (null for decks):
  final String? fileUrl;
  final int? pageCount;
  
  // Deck-specific (null for notes):
  final int? cardCount;
  final List<FlashcardPreview>? previewCards;
}
```

### **2. Type Safety**

```dart
enum MarketplaceItemType {
  note,  // PDF study note
  deck,  // Flashcard deck
}

// Helper getters:
bool get isNote => type == MarketplaceItemType.note;
bool get isDeck => type == MarketplaceItemType.deck;
```

### **3. Firestore Integration**

```dart
// Saves to: marketplace_items/{itemId}
Map<String, dynamic> toFirestore() {
  // Common fields saved for both
  // Type-specific fields only saved when relevant
}

// Loads from: marketplace_items/{itemId}
factory MarketplaceItem.fromFirestore(DocumentSnapshot doc) {
  // Automatically detects type
  // Loads appropriate fields
}
```

### **4. AI-Generated Support**

```dart
final bool isAIGenerated;  // true if auto-created by FLAIRE
final String? sourceDocumentId;  // If from document upload
final String? sourceTimetableId;  // If from timetable generation
final Map<String, dynamic> aiAnalysis;  // AI quality metrics
```

### **5. Preview System**

**For Notes:**
```dart
final String? previewUrl;  // First page image
final int? pageCount;  // Total pages
final int? fileSize;  // File size in bytes
```

**For Decks:**
```dart
final List<FlashcardPreview>? previewCards;  // First 5 cards
final int? cardCount;  // Total cards
final String? fullDeckRef;  // Path to full deck subcollection
```

### **6. Quality & Ratings**

```dart
final double qualityScore;  // 0-1 (AI-calculated)
final double avgRating;  // 0-5 (user ratings)
final int ratingCount;
final double plagiarismScore;  // 0-1 (0 = original)

// Helper:
String get qualityBadge;  // "Gold", "Silver", "Bronze", "Standard"
```

### **7. Revenue Tracking**

```dart
final int unlockCount;  // How many times purchased
final int totalRevenue;  // Total LP earned
int get creatorEarnings => (totalRevenue * 0.7).round();  // 70% to creator
```

---

## 📊 FIRESTORE STRUCTURE

### **Collection: `marketplace_items`**

```javascript
marketplace_items/{itemId}
{
  // Common fields (ALWAYS present)
  id: "abc123",
  type: "note" | "deck",  // 🔑 KEY FIELD
  creatorId: "user123",
  creatorName: "John Doe",
  title: "Calculus Notes",
  description: "Comprehensive notes...",
  subject: "Mathematics",
  tags: ["calculus", "derivatives"],
  priceLP: 150,
  qualityScore: 0.92,
  avgRating: 4.8,
  unlockCount: 45,
  status: "published",
  publishedAt: timestamp,
  isAIGenerated: true,
  
  // NOTE-SPECIFIC (only if type = "note")
  fileUrl: "gs://storage/notes/...",
  fileSize: 2400000,
  pageCount: 25,
  
  // DECK-SPECIFIC (only if type = "deck")
  cardCount: 50,
  previewCards: [
    { front: "What is...", back: "Answer..." },
    { front: "Define...", back: "Definition..." },
    // ... first 5 cards
  ],
  fullDeckRef: "marketplace_items/{deckId}/cards",
  sourceDocumentId: "doc123",
  avgMasteryScore: 0.78,
  studySessionCount: 234,
}
```

### **Subcollection (ONLY for decks): `marketplace_items/{deckId}/cards`**

```javascript
marketplace_items/{deckId}/cards/{cardId}
{
  front: "Question text",
  back: "Answer text",
  hint: "Optional hint",
  imageUrl: "Optional image",
  order: 1,
  metadata: { difficulty: "medium" }
}
```

---

## 🎨 CLASSES PROVIDED

### **1. MarketplaceItem**
Main unified model for items

### **2. MarketplaceItemType (enum)**
- `note` - PDF study note
- `deck` - Flashcard deck

### **3. MarketplaceItemStatus (enum)**
- `pending` - Awaiting moderation
- `published` - Live in marketplace
- `removed` - Removed for policy
- `suspended` - Temporarily suspended

### **4. FlashcardPreview**
Preview cards for deck items (first 5 shown to buyers)

### **5. ItemRating**
Ratings/reviews (works for both notes & decks)
- Includes `masteryAchieved` for decks
- `verified` badge for actual purchasers

---

## ✅ VALIDATION

### **For Notes:**
```dart
MarketplaceItem note = MarketplaceItem(
  type: MarketplaceItemType.note,
  title: "Calculus Notes",
  fileUrl: "gs://...",
  pageCount: 25,
  fileSize: 2400000,
  // ... other fields
);

note.isNote;  // true
note.isDeck;  // false
note.fileSizeFormatted;  // "2.3 MB"
note.typeDisplayName;  // "Note"
```

### **For Decks:**
```dart
MarketplaceItem deck = MarketplaceItem(
  type: MarketplaceItemType.deck,
  title: "Biology Flashcards",
  cardCount: 50,
  previewCards: [/* first 5 */],
  fullDeckRef: "marketplace_items/xyz/cards",
  // ... other fields
);

deck.isNote;  // false
deck.isDeck;  // true
deck.typeDisplayName;  // "Deck"
```

---

## 🔄 NEXT STEPS

**Phase 2: Update Marketplace Service**
- Add methods to handle both types
- Unified search across notes + decks
- Unified publish/unlock methods
- Type filtering support

**File to update:** `lib/services/marketplace/marketplace_service.dart`

---

**Status:** Ready for Phase 2! 🚀
