# 🎴 FLASHCARD DECK MARKETPLACE - Integration Plan

**Date:** November 14, 2025  
**Purpose:** Integrate flashcard decks into existing marketplace system  
**Context:** Study & Flashcards Enterprise (P1) - Deck Marketplace Feature

---

## 🎯 CRITICAL UNDERSTANDING: EXISTING MARKETPLACE ARCHITECTURE

### **What Currently Exists (100% Complete):**

#### 1. **LP Economy System** ✅
**Purpose:** In-app currency for buying/selling content

**Files:**
- `lib/models/marketplace/lp_wallet.dart` - User LP balance
- `lib/models/marketplace/lp_transaction.dart` - Transaction history (15 types)
- `lib/models/marketplace/lp_ledger_entry.dart` - Audit trail
- `lib/services/marketplace/lp_economy_service.dart` - Transaction engine

**Features:**
- ✅ User LP balance tracking
- ✅ Earning LP (study, login, streaks, achievements, battles)
- ✅ Spending LP (purchases)
- ✅ Transaction history
- ✅ Fraud detection
- ✅ Haptic feedback + sounds + notifications

**Earning Rates:**
```dart
static const Map<String, int> earningRates = {
  'daily_login': 10,
  'first_login': 50,
  'study_session_5min': 10,
  'study_session_30min': 50,
  'study_session_60min': 100,
  'flashcard_reviewed': 2,
  'quiz_completed': 20,
  'battle_won': 30,
  'note_published': 20,
  'note_sold': 0, // 70% of price
  'achievement_bronze': 20,
  'achievement_silver': 50,
  'achievement_gold': 100,
  'achievement_platinum': 200,
  'streak_7_days': 100,
  'streak_30_days': 500,
};
```

---

#### 2. **Marketplace System** ✅
**Purpose:** Buy/sell PDF study notes with LP

**Files:**
- `lib/models/marketplace/marketplace_note.dart` - Note listing model
- `lib/services/marketplace/marketplace_service.dart` - Core marketplace logic
- `lib/services/marketplace/safety_service.dart` - AI quality checks
- `lib/screens/marketplace/marketplace_home_screen.dart` - Main marketplace UI
- `lib/screens/marketplace/note_detail_screen.dart` - Note details
- `lib/screens/marketplace/publish_note_screen.dart` - Publish note
- `lib/screens/marketplace/my_earnings_screen.dart` - Creator dashboard
- `lib/screens/marketplace/my_unlocked_notes_screen.dart` - Purchased notes

**Features:**
- ✅ Publish notes (PDF upload to Firebase Storage)
- ✅ AI quality scoring (0-1, completeness/clarity/value/uniqueness)
- ✅ AI plagiarism detection (GPT-4o-mini embeddings)
- ✅ Safety checks (content moderation)
- ✅ Buy/unlock notes with LP
- ✅ 70/30 revenue split (creator/platform)
- ✅ Search & filters (subject, price, quality)
- ✅ Rating system (1-5 stars with reviews)
- ✅ Reporting system (3 reports = auto-flag)
- ✅ Trending algorithm (most unlocked in 7 days)
- ✅ Creator earnings tracking
- ✅ Haptic feedback throughout

**Firestore Structure:**
```
marketplace_notes/{noteId}
├─ id: string
├─ creatorId: string
├─ creatorName: string
├─ title: string
├─ description: string
├─ subject: string
├─ tags: array<string>
├─ fileUrl: string (Firebase Storage)
├─ fileSize: number
├─ pageCount: number
├─ priceLP: number
├─ qualityScore: number (0-1)
├─ status: enum (pending/published/removed/suspended)
├─ unlockCount: number
├─ averageRating: number (0-5)
├─ totalRatings: number
├─ aiAnalysis: object
├─ plagiarismScore: number (0-1)
└─ publishedAt: timestamp

marketplace_unlocks/{unlockId}
├─ userId: string
├─ noteId: string
├─ creatorId: string
├─ pricePaid: number
└─ unlockedAt: timestamp

marketplace_ratings/{ratingId}
├─ userId: string
├─ noteId: string
├─ rating: number (1-5)
├─ review: string
└─ createdAt: timestamp

lp_wallets/{userId}
├─ balance: number
├─ totalEarned: number
├─ totalSpent: number
└─ lastUpdated: timestamp

lp_transactions/{txId}
├─ userId: string
├─ amount: number (positive=earn, negative=spend)
├─ type: enum (15 types)
├─ source: string
├─ relatedItemId: string
└─ timestamp: timestamp
```

---

#### 3. **Marketplace UI Flow** ✅

```
Dashboard → Marketplace Button (storefront icon)
    ↓
Marketplace Home Screen
├─ Browse Tab (search, filter, sort)
├─ Trending Tab (5 most unlocked notes)
├─ LP Balance Widget (top-right)
├─ Menu:
│   ├─ Publish Note
│   ├─ My Notes
│   ├─ My Earnings
│   └─ Unlocked Notes
└─ Note Cards (title, subject, price, quality, rating)
    ↓
Note Detail Screen (tap card)
├─ Preview (first page)
├─ Details (creator, pages, file size, tags)
├─ Stats (unlocks, rating, quality badge)
├─ Ratings & Reviews
├─ AI Analysis (quality metrics)
└─ [Unlock with X LP] button
    ↓
Purchase Flow
├─ Confirm purchase dialog
├─ Deduct LP from buyer
├─ Award 70% LP to creator
├─ Platform keeps 30% LP
├─ Create unlock record
└─ Update note stats
    ↓
Unlocked! View PDF
```

---

## 🎴 FLASHCARD DECK MARKETPLACE - NEW INTEGRATION

### **Goal:** 
Enable users to publish, buy, and sell flashcard decks using the existing marketplace infrastructure.

### **Key Principle:** 
**AI-Powered & Automated** - Like everything in FLAIRE:
- AI auto-generates flashcards from documents (already exists)
- AI quality-scores decks (like notes)
- AI detects plagiarism (like notes)
- Users can publish AI-generated decks with 1-click
- Minimal manual work (1% manual, 99% automated)

---

## 📋 IMPLEMENTATION PLAN

### **Phase 1: Models & Data Structure (Week 1, Day 1-2)**

#### A. Create `MarketplaceDeck` Model

**File:** `lib/models/marketplace/marketplace_deck.dart`

Similar to `MarketplaceNote`, but for flashcard decks:

```dart
class MarketplaceDeck {
  final String id;
  final String creatorId;
  final String creatorName;
  
  // Content
  final String title;
  final String description;
  final String subject;
  final List<String> tags;
  final int cardCount;
  final List<MarketplaceFlashcard> cards; // Preview cards (first 5)
  
  // Pricing
  final int priceLP;
  final int suggestedPriceLP; // AI-suggested
  
  // Quality
  final double qualityScore; // 0-1 (AI-generated)
  final double avgRating; // 0-5 (user ratings)
  final int ratingCount;
  
  // Stats
  final int unlockCount;
  final int studySessionCount; // How many times studied
  final double avgMasteryScore; // Average user mastery
  
  // Status
  final MarketplaceDeckStatus status; // pending/published/removed
  final DateTime publishedAt;
  
  // Metadata
  final Map<String, dynamic> aiAnalysis; // Quality metrics
  final double plagiarismScore; // 0-1
  final bool isModerated;
  
  // Source tracking
  final String? sourceDocumentId; // If AI-generated from document
  final String? sourceTimetableId; // If AI-generated from timetable
  final bool isAIGenerated; // true if auto-created
}

class MarketplaceFlashcard {
  final String front;
  final String back;
  final String? hint;
  final String? imageUrl;
  final String? audioUrl;
  final FlashcardType type; // basic, cloze, multiple_choice, etc.
}

enum MarketplaceDeckStatus {
  pending,    // Awaiting moderation
  published,  // Live in marketplace
  removed,    // Removed for policy
  suspended,  // Temporarily suspended
}
```

**Firestore Structure:**
```
marketplace_decks/{deckId}
├─ id: string
├─ creatorId: string
├─ creatorName: string
├─ title: string
├─ description: string
├─ subject: string
├─ tags: array<string>
├─ cardCount: number
├─ previewCards: array (first 5 cards)
├─ fullDeckRef: string (path to full deck in subcollection)
├─ priceLP: number
├─ qualityScore: number (0-1)
├─ status: enum (pending/published/removed)
├─ unlockCount: number
├─ avgRating: number (0-5)
├─ aiAnalysis: object
├─ plagiarismScore: number
├─ isAIGenerated: boolean
├─ sourceDocumentId: string (optional)
└─ publishedAt: timestamp

marketplace_decks/{deckId}/cards/{cardId}
├─ front: string
├─ back: string
├─ hint: string (optional)
├─ imageUrl: string (optional)
├─ audioUrl: string (optional)
├─ type: enum (basic/cloze/multiple_choice/etc)
├─ difficulty: string (easy/medium/hard)
├─ order: number
└─ metadata: object

marketplace_deck_unlocks/{unlockId}
├─ userId: string
├─ deckId: string
├─ creatorId: string
├─ pricePaid: number
├─ unlockedAt: timestamp
└─ importedToDeckId: string (user's personal deck)

marketplace_deck_ratings/{ratingId}
├─ userId: string
├─ deckId: string
├─ rating: number (1-5)
├─ review: string
├─ masteryAchieved: boolean (did they master it?)
└─ createdAt: timestamp
```

---

### **Phase 2: Marketplace Deck Service (Week 1, Day 2-3)**

#### B. Create `MarketplaceDeckService`

**File:** `lib/services/marketplace/marketplace_deck_service.dart`

**Methods to Implement:**

```dart
class MarketplaceDeckService {
  // Publish deck to marketplace
  Future<MarketplaceDeck> publishDeck({
    required String creatorId,
    required String title,
    required String description,
    required String subject,
    required List<MarketplaceFlashcard> cards,
    required int priceLp,
    List<String>? tags,
    String? sourceDocumentId,
    bool isAIGenerated = false,
  });
  
  // Unlock deck (purchase with LP)
  Future<String> unlockDeck({
    required String buyerId,
    required String deckId,
  }); // Returns importedDeckId
  
  // Search decks
  Future<List<MarketplaceDeck>> searchDecks({
    String? query,
    String? subject,
    int? maxPrice,
    double? minQuality,
    int limit = 20,
  });
  
  // Get trending decks
  Future<List<MarketplaceDeck>> getTrendingDecks({int limit = 10});
  
  // Get user's unlocked decks
  Future<List<MarketplaceDeck>> getUnlockedDecks(String userId);
  
  // Get user's published decks
  Future<List<MarketplaceDeck>> getMyDecks(String creatorId);
  
  // Rate deck
  Future<void> rateDeck({
    required String userId,
    required String deckId,
    required double rating,
    String? review,
    bool masteryAchieved = false,
  });
  
  // Report deck
  Future<void> reportDeck({
    required String reporterId,
    required String deckId,
    required String reason,
  });
  
  // Check unlock status
  Future<bool> hasUnlockedDeck(String userId, String deckId);
  
  // Get creator earnings
  Future<Map<String, dynamic>> getCreatorDeckEarnings(String creatorId);
  
  // AI Quality Scoring (reuse SafetyService)
  Future<Map<String, dynamic>> _calculateDeckQuality(
    String title,
    String description,
    List<MarketplaceFlashcard> cards,
  );
  
  // AI Plagiarism Detection (reuse SafetyService)
  Future<Map<String, dynamic>> _checkDeckPlagiarism(
    String title,
    String description,
    List<MarketplaceFlashcard> cards,
  );
}
```

**Key Implementation Details:**

1. **Publishing Flow:**
   ```dart
   publishDeck() {
     // 1. Calculate AI quality score (card variety, clarity, educational value)
     // 2. Check plagiarism (compare with existing decks using embeddings)
     // 3. Store preview cards (first 5) in main doc
     // 4. Store full deck in subcollection (cards/{cardId})
     // 5. Determine status (published/pending/removed)
     // 6. Award 20 LP for publishing
     // 7. Haptic feedback
   }
   ```

2. **Unlocking Flow:**
   ```dart
   unlockDeck() {
     // 1. Check if already unlocked
     // 2. Check if buying own deck
     // 3. Deduct LP from buyer
     // 4. Award 70% LP to creator
     // 5. Platform keeps 30% LP
     // 6. Create unlock record
     // 7. IMPORT deck to user's personal flashcard collection
     // 8. Update deck stats
     // 9. Haptic feedback
     // Returns: New personal deck ID
   }
   ```

3. **AI Quality Scoring:**
   ```dart
   _calculateDeckQuality() {
     // Metrics:
     // - Card variety (0-1): Different types used?
     // - Clarity (0-1): Clear questions/answers?
     // - Educational value (0-1): Meaningful content?
     // - Difficulty balance (0-1): Mix of easy/medium/hard?
     // - Completeness (0-1): All fields filled?
     // Overall = weighted average
   }
   ```

4. **Integration with LP Economy:**
   - Reuse existing `LPEconomyService` for transactions
   - Add new transaction type: `LPTransactionType.deckPublished`
   - Add new transaction type: `LPTransactionType.deckSold`
   - Add new transaction type: `LPTransactionType.deckPurchased`
   - Earning rate: `deck_published: 20` LP
   - Revenue split: 70% creator, 30% platform (same as notes)

---

### **Phase 3: UI Integration (Week 1, Day 4-5)**

#### C. Update Marketplace Home Screen

**File:** `lib/screens/marketplace/marketplace_home_screen.dart`

**Changes:**
1. Add new tab: "Decks" (alongside "Browse" and "Trending")
2. Tab controller: 3 tabs instead of 2
3. Load trending decks
4. Search decks (reuse existing search bar)
5. Filter by subject (reuse existing dropdown)
6. Sort by recent/popular/price/quality (reuse existing sort)

**UI Flow:**
```
Marketplace Home
├─ Tab 1: Notes (existing)
├─ Tab 2: Decks (NEW)
│   ├─ Trending Decks (5 cards)
│   ├─ Search & Filters
│   └─ Deck Grid (DeckCard widget)
└─ Tab 3: Trending (both notes & decks)
```

---

#### D. Create Deck UI Widgets

**Files to Create:**

1. **`lib/widgets/marketplace/deck_card.dart`**
   - Similar to `note_card.dart`
   - Shows: title, subject, card count, price, quality badge, rating
   - Tap → Navigate to `DeckDetailScreen`

2. **`lib/screens/marketplace/deck_detail_screen.dart`**
   - Preview cards (first 5 visible)
   - Details: creator, card count, tags, AI quality
   - Stats: unlocks, rating, study sessions
   - Ratings & reviews
   - [Unlock with X LP] button
   - After unlock: [Import to My Decks] button

3. **`lib/screens/marketplace/publish_deck_screen.dart`**
   - Select deck from user's collection
   - Edit title/description
   - Set price (AI suggests price based on card count/quality)
   - Add tags
   - Preview before publishing
   - [Publish to Marketplace] button

4. **`lib/screens/marketplace/my_decks_screen.dart`**
   - List user's published decks
   - Stats per deck (unlocks, earnings, rating)
   - [Edit] [Unpublish] buttons

---

#### E. Integration Points

**Where to Add Deck Marketplace Access:**

1. **Dashboard → Marketplace Button** (already exists)
   - Opens `MarketplaceHomeScreen`
   - See "Decks" tab

2. **Flashcard List Screen → Menu**
   - Add "Publish to Marketplace" option
   - Opens `PublishDeckScreen` with selected deck

3. **Study Session Complete Screen**
   - If deck performed well (mastery > 0.7):
   - Show suggestion: "This deck is great! Publish to marketplace?"

4. **AI Timetable Generation Complete**
   - After generating weekly timetable with flashcards:
   - Show suggestion: "Your AI-generated flashcards are ready! Publish to marketplace?"

---

### **Phase 4: Auto-Generation Integration (Week 2, Day 1-2)**

#### F. AI-Powered Deck Publishing

**Goal:** Make publishing decks 1-click (99% automated)

**Integration with Existing Auto-Generation:**

1. **After Document Upload:**
   ```dart
   // In document_processing_service.dart
   analyzeDocument(File file) {
     // ... existing code ...
     
     // After AI generates preview flashcards:
     if (flashcardPreview.length >= 10) {
       // Show suggestion dialog:
       "Your document has been analyzed! 
        We generated ${flashcardPreview.length} flashcards.
        Would you like to:
        1. Keep them private
        2. Publish to marketplace (earn LP!)"
     }
   }
   ```

2. **After Timetable Generation:**
   ```dart
   // In timetable_study_service.dart
   completeTimetableGeneration() {
     // ... existing code ...
     
     // After generating all daily lessons with flashcards:
     "Your weekly study plan is ready!
      We generated ${totalFlashcards} flashcards.
      Publish high-quality decks to marketplace? (1-click)"
   }
   ```

3. **After Study Session:**
   ```dart
   // In timetable_study_service.dart
   completeSession() {
     // ... existing code ...
     
     // If session quality > 0.7 (good deck):
     "You've mastered this deck! (${masteryScore}% mastery)
      Share it with others on marketplace?
      Estimated earnings: ${suggestedPrice * 0.7} LP per unlock"
   }
   ```

**Key Features:**
- ✅ AI suggests deck price based on:
  - Card count (more cards = higher price)
  - Quality score (higher quality = higher price)
  - Subject (some subjects command premium)
  - Complexity (advanced content = higher price)
- ✅ AI pre-fills title/description
- ✅ AI suggests tags
- ✅ User reviews and clicks "Publish" (1-click!)

---

### **Phase 5: Enhanced Features (Week 2, Day 3-5)**

#### G. Deck Variants & Personalization

**Allow buyers to customize purchased decks:**

1. **After Unlocking:**
   - Deck imported to user's personal collection
   - User can edit/add/remove cards
   - User can change difficulty levels
   - Original creator still gets credit

2. **Deck Forking:**
   - User creates variant of purchased deck
   - Can publish variant with attribution
   - Original creator gets 10% of variant sales

3. **Collaborative Decks:**
   - Multiple users contribute cards
   - Revenue split among contributors
   - AI moderates submissions

---

#### H. Discovery & Recommendations

**AI-Powered Deck Discovery:**

1. **Personalized Recommendations:**
   ```dart
   // Based on user's:
   - Current timetable subjects
   - Weak spots from spaced repetition
   - Study history
   - Purchased decks
   
   // Suggest decks that:
   - Match their subjects
   - Target their weak spots
   - Similar users found helpful
   ```

2. **Smart Search:**
   - Semantic search (not just keyword)
   - "Find decks about photosynthesis for beginners"
   - AI understands intent and suggests best matches

3. **Trending by Subject:**
   - "Trending in Mathematics"
   - "Trending in Computer Science"
   - Weekly/monthly trending

---

#### I. Quality Assurance

**Ensure high-quality marketplace:**

1. **Auto-Moderation:**
   - AI flags low-quality decks (quality < 0.5)
   - AI detects plagiarism (similarity > 0.8)
   - AI checks for inappropriate content
   - 3 reports = auto-flag for review

2. **Creator Reputation:**
   - Track creator stats:
     - Total decks published
     - Average quality score
     - Average user rating
     - Total earnings
   - Badge system: Bronze/Silver/Gold/Platinum
   - Top creators featured on homepage

3. **Verified Purchases:**
   - Only buyers can rate decks
   - "Verified Purchase" badge on reviews
   - Mastery-based ratings (did they actually study it?)

---

## 🔄 INTEGRATION WITH EXISTING SYSTEMS

### **1. Flashcard Service Integration**

**File:** `lib/services/flashcards_service.dart`

**Add Methods:**
```dart
// Export deck to marketplace format
Future<MarketplaceDeck> exportDeckToMarketplace(String deckId);

// Import purchased deck
Future<String> importDeckFromMarketplace(MarketplaceDeck deck, String userId);

// Get publishable decks (quality > 0.5, card count > 10)
Future<List<FlashcardDeck>> getPublishableDecks(String userId);
```

---

### **2. Timetable Integration**

**File:** `lib/services/timetable_study_service.dart`

**Add Hooks:**
```dart
// After timetable generation
completeGeneration() {
  // ... existing code ...
  
  // Check if any generated decks are high-quality
  for (var lesson in lessons) {
    if (lesson.flashcards.qualityScore > 0.7) {
      // Show publish suggestion
    }
  }
}
```

---

### **3. Document Processing Integration**

**File:** `lib/services/document_processing_service.dart`

**Add Hooks:**
```dart
// After flashcard preview generation
_generateFlashcardsForPreview() {
  // ... existing code ...
  
  // After generating flashcards:
  if (flashcards.length >= 10) {
    // Calculate estimated marketplace value
    int suggestedPrice = _calculateSuggestedPrice(flashcards);
    
    // Show publish option
    return {
      'flashcards': flashcards,
      'publishable': true,
      'suggestedPrice': suggestedPrice,
      'estimatedEarnings': suggestedPrice * 0.7,
    };
  }
}
```

---

### **4. LP Economy Integration**

**File:** `lib/services/marketplace/lp_economy_service.dart`

**Add Transaction Types:**
```dart
enum LPTransactionType {
  // ... existing types ...
  deckPublished,   // +20 LP (one-time)
  deckSold,        // +70% of price (per unlock)
  deckPurchased,   // -price (one-time)
}

// Update earning rates
static const Map<String, int> earningRates = {
  // ... existing rates ...
  'deck_published': 20,
  // Note: deck_sold is dynamic (70% of price)
};
```

---

## 📊 FIRESTORE QUERIES & INDEXES

### **Required Indexes:**

1. **Trending Decks Query:**
   ```
   Collection: marketplace_decks
   Fields: status (ASC), publishedAt (ASC), unlockCount (DESC)
   ```

2. **Search by Subject:**
   ```
   Collection: marketplace_decks
   Fields: status (ASC), subject (ASC), publishedAt (DESC)
   ```

3. **Quality Filter:**
   ```
   Collection: marketplace_decks
   Fields: status (ASC), qualityScore (DESC), publishedAt (DESC)
   ```

4. **Price Filter:**
   ```
   Collection: marketplace_decks
   Fields: status (ASC), priceLP (ASC), publishedAt (DESC)
   ```

---

## 🎨 UI/UX DESIGN PRINCIPLES

### **1. Consistency with Existing Marketplace:**
- Reuse `NoteCard` widget design for `DeckCard`
- Reuse search/filter/sort components
- Reuse LP economy widgets
- Reuse haptic feedback patterns

### **2. AI-First Experience:**
- Default to AI-suggested prices
- Auto-fill titles/descriptions
- Pre-select relevant tags
- Show estimated earnings upfront

### **3. 1-Click Publishing:**
```
Select Deck → [Publish to Marketplace]
    ↓
AI analyzes quality
    ↓
Shows suggestion:
  "Your deck looks great! (Quality: 85%)
   Suggested price: 150 LP
   Estimated earnings: 105 LP per unlock
   
   [Publish Now] [Customize]"
    ↓
User clicks [Publish Now]
    ↓
Done! Deck is live
```

---

## 🚀 IMPLEMENTATION TIMELINE

### **Week 1: Core Implementation**
- **Day 1-2:** Models & Firestore structure
- **Day 3-4:** `MarketplaceDeckService` implementation
- **Day 5:** UI screens (deck card, detail screen)

### **Week 2: Integration & Polish**
- **Day 1-2:** Auto-generation integration
- **Day 3-4:** Discovery & recommendations
- **Day 5:** Testing & deployment

**Total Estimate:** 10 days (2 weeks)

---

## ✅ SUCCESS CRITERIA

### **MVP Features:**
1. ✅ Publish flashcard deck to marketplace
2. ✅ Buy flashcard deck with LP
3. ✅ 70/30 revenue split
4. ✅ AI quality scoring
5. ✅ Search & filters
6. ✅ Rating & reviews
7. ✅ Trending decks
8. ✅ Import purchased deck to personal collection

### **AI-Powered Features:**
9. ✅ 1-click publishing from AI-generated decks
10. ✅ Auto-suggested pricing
11. ✅ Quality auto-scoring
12. ✅ Plagiarism detection

### **Integration Points:**
13. ✅ Seamless with existing marketplace
14. ✅ Integrated with timetable generation
15. ✅ Integrated with document upload
16. ✅ Integrated with study sessions

---

## 🎯 KEY ARCHITECTURAL DECISIONS

### **1. Reuse Existing Marketplace Infrastructure** ✅
- Same LP economy
- Same Firebase collections pattern
- Same service layer pattern
- Same UI/UX patterns

### **2. AI-Powered Everything** ✅
- AI quality scoring (like notes)
- AI pricing suggestions (new)
- AI plagiarism detection (like notes)
- AI-generated decks publishable (new)

### **3. Seamless User Experience** ✅
- 1-click publishing
- Auto-import on purchase
- Integrated into existing flows
- Minimal manual work

### **4. Revenue Model** ✅
- Same 70/30 split as notes
- +20 LP for publishing
- Dynamic earnings based on sales
- Platform sustainability

---

## 📝 NEXT STEPS

1. **Read existing marketplace code** (DONE via this analysis ✅)
2. **Create `MarketplaceDeck` model**
3. **Create `MarketplaceDeckService`**
4. **Create deck UI widgets**
5. **Integrate with auto-generation**
6. **Test end-to-end flow**
7. **Deploy to production**

---

**Status:** Ready to implement! 🚀

**Recommendation:** Start with Phase 1 (Models) and Phase 2 (Service), then move to UI integration.
