# 🎨 Intelligent Diagram Caching Architecture

## System Overview

```
┌─────────────────────────────────────────────────────────────────────┐
│                         FLAIRE Application                          │
├─────────────────────────────────────────────────────────────────────┤
│                                                                     │
│  ┌────────────────┐  ┌────────────────┐  ┌────────────────┐      │
│  │ Exam Generation│  │   AI Service   │  │ Adaptive Learn │      │
│  │    Service     │  │  (Questions)   │  │  (Flashcards)  │      │
│  └───────┬────────┘  └───────┬────────┘  └───────┬────────┘      │
│          │                    │                    │                │
│          └────────────────────┼────────────────────┘                │
│                               │                                     │
│                    ┌──────────▼──────────┐                         │
│                    │   CacheService      │                         │
│                    │  (Singleton)        │                         │
│                    └──────────┬──────────┘                         │
│                               │                                     │
│          ┌────────────────────┼────────────────────┐               │
│          │                    │                    │               │
│    ┌─────▼─────┐        ┌────▼────┐        ┌─────▼──────┐        │
│    │ Memory    │        │  Hive   │        │ Usage      │        │
│    │ Cache     │◄──────►│ (Disk)  │◄──────►│ Tracking   │        │
│    │ (Fast)    │        │ Storage │        │ (LRU)      │        │
│    └───────────┘        └─────────┘        └────────────┘        │
│                                                                     │
└─────────────────────────────────────────────────────────────────────┘
```

---

## Cache Flow Diagram

### 1. First Request (Cache Miss)

```
User generates content with diagrams
    │
    ▼
┌────────────────────────┐
│ Service extracts       │
│ diagramPrompt          │
└───────┬────────────────┘
        │
        ▼
┌────────────────────────┐
│ getCachedDiagram()     │
│ Hash: abc123...        │
└───────┬────────────────┘
        │
        ▼
    ❌ NOT FOUND
        │
        ▼
┌────────────────────────┐
│ Generate via           │
│ Gemini Imagen 3 API    │
│ ⏱️  3-5 seconds        │
│ 💰 $0.15 cost          │
└───────┬────────────────┘
        │
        ▼
┌────────────────────────┐
│ cacheDiagram()         │
│ - Store base64 data    │
│ - Save metadata        │
│ - Set TTL: 30 days     │
│ - Usage count: 1       │
└───────┬────────────────┘
        │
        ▼
┌────────────────────────┐
│ Return diagram to user │
│ Log: "Generated"       │
└────────────────────────┘
```

### 2. Second Request (Cache Hit)

```
User generates same content
    │
    ▼
┌────────────────────────┐
│ Service extracts       │
│ SAME diagramPrompt     │
└───────┬────────────────┘
        │
        ▼
┌────────────────────────┐
│ getCachedDiagram()     │
│ Hash: abc123...        │
└───────┬────────────────┘
        │
        ▼
    ✅ FOUND!
        │
        ▼
┌────────────────────────┐
│ Retrieve from cache    │
│ ⚡ <50ms               │
│ 💰 $0 cost             │
└───────┬────────────────┘
        │
        ▼
┌────────────────────────┐
│ Update usage tracking  │
│ - Increment count      │
│ - Update last accessed │
└───────┬────────────────┘
        │
        ▼
┌────────────────────────┐
│ Return diagram to user │
│ Log: "✨ Cache HIT"    │
└────────────────────────┘
```

---

## Cache Storage Structure

```
Hive Box: "app_cache"
│
├── cache_diagram_abc123...
│   ├── base64: "iVBORw0KGgo..."
│   ├── mimeType: "image/png"
│   ├── hash: "abc123..."
│   ├── subject: "Biology"
│   ├── topic: "Cell Division"
│   └── timestamp: 1703001234567
│
├── cache_diagram_def456...
│   ├── base64: "iVBORw0KGgo..."
│   ├── mimeType: "image/png"
│   ├── hash: "def456..."
│   ├── subject: "Chemistry"
│   ├── topic: "Periodic Table"
│   └── timestamp: 1703002345678
│
└── ... (up to 500 diagrams)

Usage Tracking (in-memory):
│
├── _usageCount
│   ├── "abc123...": 15
│   ├── "def456...": 8
│   └── ...
│
└── _lastAccessed
    ├── "abc123...": DateTime(2024-12-15)
    ├── "def456...": DateTime(2024-12-10)
    └── ...
```

---

## LRU Cleanup Process

```
┌────────────────────────────────────────┐
│ Cache reaches 500 diagrams             │
└───────────┬────────────────────────────┘
            │
            ▼
┌────────────────────────────────────────┐
│ cleanUnusedDiagrams() triggered        │
└───────────┬────────────────────────────┘
            │
            ▼
┌────────────────────────────────────────┐
│ Collect all diagrams with stats:      │
│ - diagram_abc: usage=25, last=Dec-15   │
│ - diagram_def: usage=18, last=Dec-14   │
│ - diagram_ghi: usage=2, last=Nov-20    │
│ - ... (500 total)                      │
└───────────┬────────────────────────────┘
            │
            ▼
┌────────────────────────────────────────┐
│ Sort by usage (descending):            │
│ 1. diagram_abc: usage=25 ⭐⭐⭐⭐⭐     │
│ 2. diagram_def: usage=18 ⭐⭐⭐⭐       │
│ ...                                    │
│ 200. diagram_xyz: usage=5 ⭐           │
│ 201. diagram_ghi: usage=2 ❌ DELETE    │
│ ...                                    │
│ 500. diagram_zzz: usage=1 ❌ DELETE    │
└───────────┬────────────────────────────┘
            │
            ▼
┌────────────────────────────────────────┐
│ Keep top 200 (most used)               │
│ Remove bottom 300 (least used)         │
└───────────┬────────────────────────────┘
            │
            ▼
┌────────────────────────────────────────┐
│ Cache now: 200 diagrams                │
│ Storage freed: ~60MB                   │
│ Most popular content preserved ✅      │
└────────────────────────────────────────┘
```

---

## Service Integration Pattern

```
┌─────────────────────────────────────────────────────────────┐
│ Any Service (Exam/AI/Adaptive)                              │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│  _autoGenerateDiagramsFor___() {                           │
│                                                             │
│    // 1. Initialize cache                                  │
│    if (!_cacheService.isInitialized) {                     │
│      await _cacheService.initialize();                     │
│    }                                                        │
│                                                             │
│    for (item in items) {                                   │
│      // 2. Try cache first                                 │
│      final cached = await _cacheService                    │
│        .getCachedDiagram(prompt);                          │
│                                                             │
│      if (cached != null) {                                 │
│        // ✅ Cache hit - instant load                      │
│        item['diagramData'] = cached['base64'];             │
│        item['fromCache'] = true;                           │
│        continue;                                           │
│      }                                                      │
│                                                             │
│      // 3. Cache miss - generate new                       │
│      final result = await _geminiService                   │
│        .generateImage(prompt);                             │
│                                                             │
│      // 4. Cache for future use                            │
│      await _cacheService.cacheDiagram(                     │
│        prompt: prompt,                                     │
│        base64Data: result.data,                            │
│        subject: subject,                                   │
│        topic: topic,                                       │
│      );                                                     │
│                                                             │
│      item['diagramData'] = result.data;                    │
│      item['fromCache'] = false;                            │
│    }                                                        │
│                                                             │
│    // 5. Log cache statistics                              │
│    final hitRate = (hits / total * 100)                    │
│      .toStringAsFixed(1);                                  │
│    Logger.info('Cache hit rate: $hitRate%');               │
│  }                                                          │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

---

## Cache Analytics Dashboard (Conceptual)

```
┌─────────────────────────────────────────────────────────────┐
│               Diagram Cache Statistics                      │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│  Total Cached Diagrams:  247                                │
│  Total Storage Size:     52.3 MB                            │
│  Average Usage:          3.8 accesses/diagram               │
│  Cache Hit Rate:         93.2% ⭐⭐⭐⭐⭐                     │
│                                                             │
│  ┌─────────────────────────────────────────────┐           │
│  │ Hit Rate Over Time                          │           │
│  │  100% ┤                            ████████ │           │
│  │   75% ┤                    ████████         │           │
│  │   50% ┤            ████████                 │           │
│  │   25% ┤    ████████                         │           │
│  │    0% └────────────────────────────────────►│           │
│  │         Week1  Week2  Week3  Week4          │           │
│  └─────────────────────────────────────────────┘           │
│                                                             │
│  Subjects Covered:                                          │
│  • Biology     (89 diagrams)  ████████████████             │
│  • Chemistry   (67 diagrams)  ████████████                 │
│  • Physics     (54 diagrams)  █████████                    │
│  • Math        (37 diagrams)  ██████                       │
│                                                             │
│  Top Topics:                                                │
│  1. Cell Division (15 diagrams, 47 accesses)               │
│  2. Chemical Bonds (12 diagrams, 39 accesses)              │
│  3. Newton's Laws (10 diagrams, 35 accesses)               │
│  4. Algebra Graphs (8 diagrams, 28 accesses)               │
│                                                             │
│  Cost Savings:                                              │
│  • API Calls Saved: 1,890                                  │
│  • Money Saved: $283.50                                    │
│  • Time Saved: 2.6 hours                                   │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

---

## Prompt Hash Generation

```
Input: "Explain the process of photosynthesis in plants"
    │
    ▼
┌────────────────────────┐
│ Normalize:             │
│ - trim()               │
│ - toLowerCase()        │
└───────┬────────────────┘
        │
        ▼
"explain the process of photosynthesis in plants"
        │
        ▼
┌────────────────────────┐
│ Generate hash:         │
│ - hashCode()           │
│ - abs()                │
│ - toString()           │
└───────┬────────────────┘
        │
        ▼
Hash: "1234567890"
        │
        ▼
Cache Key: "cache_diagram_1234567890"

Same prompt = Same hash = Same cache entry ✅
```

---

## Pre-Generation Workflow (Enhancement #3 Preview)

```
┌────────────────────────────────────────────────────────┐
│ Nightly Background Job (23:00)                         │
└───────────┬────────────────────────────────────────────┘
            │
            ▼
┌────────────────────────────────────────────────────────┐
│ Query upcoming content for next 7 days                 │
└───────────┬────────────────────────────────────────────┘
            │
            ▼
┌────────────────────────────────────────────────────────┐
│ Extract diagram prompts:                               │
│ - "Diagram of DNA replication"                         │
│ - "Cell mitosis phases"                                │
│ - "Periodic table groups"                              │
│ - ... (50 prompts)                                     │
└───────────┬────────────────────────────────────────────┘
            │
            ▼
┌────────────────────────────────────────────────────────┐
│ Check cache for each prompt                            │
│ - 15 already cached ✅ Skip                            │
│ - 35 not cached ❌ Generate                            │
└───────────┬────────────────────────────────────────────┘
            │
            ▼
┌────────────────────────────────────────────────────────┐
│ Generate 35 diagrams (with rate limiting)              │
│ Total time: ~5 minutes                                 │
└───────────┬────────────────────────────────────────────┘
            │
            ▼
┌────────────────────────────────────────────────────────┐
│ Morning (08:00):                                       │
│ Students open app → All diagrams already cached!       │
│ Result: Instant loads, happy students 🎉              │
└────────────────────────────────────────────────────────┘
```

---

## Error Handling & Graceful Degradation

```
┌────────────────────────┐
│ Request diagram        │
└───────┬────────────────┘
        │
        ▼
┌────────────────────────┐
│ Try getCachedDiagram() │
└───────┬────────────────┘
        │
        ├──► Cache initialized? ─► No ──┐
        │                                │
        └──► Yes                         │
              │                          │
              ▼                          │
        ┌────────────────┐              │
        │ Check cache    │              │
        └───┬────────────┘              │
            │                            │
     Found? No ────┐                    │
            │      │                    │
         Yes       │                    │
            │      │                    │
            ▼      ▼                    ▼
       ┌────────────────────────────────────┐
       │ Generate via Gemini API            │
       └────────┬───────────────────────────┘
                │
         Success? ───► No ──┐
                │           │
             Yes            │
                │           │
                ▼           ▼
       ┌────────────────────────┐
       │ Return diagram or null │
       │ App continues working  │
       └────────────────────────┘

Key: Diagram generation failure doesn't crash app!
Users see content without diagrams instead.
```

---

## Memory & Storage Management

```
┌─────────────────────────────────────────────────────┐
│ Memory (RAM)                                        │
├─────────────────────────────────────────────────────┤
│                                                     │
│  _usageCount Map:       ~5KB                        │
│  _lastAccessed Map:     ~5KB                        │
│  Recently accessed:     ~10MB (hot cache)           │
│                                                     │
│  Total RAM Usage:       ~10MB                       │
│                                                     │
└─────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────┐
│ Disk Storage (Hive)                                 │
├─────────────────────────────────────────────────────┤
│                                                     │
│  Diagram 1 (base64):    ~200KB                      │
│  Diagram 2 (base64):    ~250KB                      │
│  ...                                                │
│  Diagram 200 (base64):  ~180KB                      │
│                                                     │
│  Average per diagram:   ~220KB                      │
│  Total for 200:         ~44MB                       │
│  Max for 500:           ~110MB                      │
│                                                     │
│  LRU keeps at:          ~44MB (200 diagrams)        │
│                                                     │
└─────────────────────────────────────────────────────┘

Storage Strategy:
- Keep frequently used in memory (fast access)
- Persist all to disk (offline support)
- LRU cleanup prevents unlimited growth
- 44-110MB is acceptable for modern devices
```

---

## Performance Benchmarks (Expected)

```
┌──────────────────────────────────────────────────────┐
│ Diagram Load Times                                   │
├──────────────────────────────────────────────────────┤
│                                                      │
│  Cache MISS (Generate):                              │
│  ████████████████████████████████████  3,500ms      │
│                                                      │
│  Cache HIT (Memory):                                 │
│  ██  30ms                                            │
│                                                      │
│  Cache HIT (Disk):                                   │
│  ███  45ms                                           │
│                                                      │
│  Improvement: 98.7% faster 🚀                       │
│                                                      │
└──────────────────────────────────────────────────────┘

┌──────────────────────────────────────────────────────┐
│ API Call Reduction                                   │
├──────────────────────────────────────────────────────┤
│                                                      │
│  Week 1: ████████████████████████████████████ 100%  │
│  Week 2: ██████████████████  50%                    │
│  Week 3: ██████████  30%                            │
│  Week 4: ████  15%                                  │
│  Week 5+: ██  5-10%                                 │
│                                                      │
│  Average Reduction: 80% 💰                          │
│                                                      │
└──────────────────────────────────────────────────────┘
```

---

## Integration with Future Enhancements

```
Current (Enhancement #1):
┌────────────────────────────────────┐
│ cacheDiagram(                      │
│   prompt,                          │
│   base64Data,                      │
│   subject,                         │
│   topic                            │
│ )                                  │
└────────────────────────────────────┘

Future (Enhancement #2 - Preferences):
┌────────────────────────────────────┐
│ cacheDiagram(                      │
│   prompt,                          │
│   base64Data,                      │
│   subject,                         │
│   topic,                           │
│   style: "colorful",     ← NEW     │
│   complexity: "moderate" ← NEW     │
│ )                                  │
└────────────────────────────────────┘

Cache Key Strategy:
- Current: hash(prompt)
- Future: hash(prompt + style + complexity)
- Result: Style-specific caching ✅
```

---

*Architecture documentation for Enhancement #1*  
*FLAIRE Development Team - December 2024*
