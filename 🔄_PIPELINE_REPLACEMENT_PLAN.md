# 🔄 PHASE 13 PART 3: RAG PIPELINE REPLACEMENT PLAN

## 🎯 Objective
Replace lines 400-475 in `podcast_generation_service.dart` with the new 11-stage NotebookLM pipeline using all Phase 1-10 services.

---

## 📍 Current Code (Lines 400-475)

### **OLD PIPELINE (To Be Replaced):**

```dart
// Step 1: Extract text from all documents (0-15%)
for (var i = 0; i < documentUrls.length; i++) {
  final text = await _extractDocumentText(documentUrls[i], documentNames[i]);
  allDocumentTexts.add(text);
}

// Step 1.5: RAG Processing (15-20%) 
final ragContext = await _ragService.processDocumentsWithRAG(
  documents: allDocumentTexts,
  documentNames: documentNames,
  sessionId: sessionId,
);

// Step 1.6: Content Analysis (20-25%)
final analysisResult = await _analysisService.analyzeDocuments(
  documents: allDocumentTexts,
  documentNames: documentNames,
);

// Step 1.7: Document Synthesis (25-30%)
String combinedText;
if (documentUrls.length > 1) {
  final synthesisResult = await _synthesisService.synthesizeDocuments(...);
  combinedText = synthesisResult.unifiedNarrative;
} else {
  combinedText = ragContext;
}
```

**Issues with old pipeline:**
- Uses Firestore-based `RAGService` (slow, expensive)
- Doesn't support 7 input types
- No chunking strategy
- No knowledge extraction
- No reranking
- No embedding cache
- No vector search

---

## 🆕 NEW PIPELINE (11 Stages)

### **Stage 1: Input Detection (0-5%)**
```dart
await _updateProgressDetailed(
  podcastId,
  3,
  '🔍 Detecting input types...',
  stage: 'detection',
);
```

### **Stage 2: Smart Text Extraction (5-15%)**
```dart
await _updateProgressDetailed(
  podcastId,
  8,
  '📄 Extracting text with OCR/Transcription/Scraping...',
  stage: 'extraction',
);

final extractedTexts = await _extractAllDocuments(
  documentUrls: documentUrls,
  documentNames: documentNames,
  podcastId: podcastId,
);
```

### **Stage 3: Enhanced Chunking (15-20%)**
```dart
await _updateProgressDetailed(
  podcastId,
  18,
  '✂️ Creating smart 300-token chunks...',
  stage: 'chunking',
);

final chunks = await _chunking.chunkDocuments(
  documents: extractedTexts,
  documentNames: documentNames,
);
```

### **Stage 4: Knowledge Extraction (20-25%)**
```dart
await _updateProgressDetailed(
  podcastId,
  23,
  '🧠 Extracting entities and relationships...',
  stage: 'knowledge',
);

final knowledge = await _knowledgeExtraction.extractKnowledge(
  documents: extractedTexts,
);
```

### **Stage 5: Embedding Generation with Cache (25-30%)**
```dart
await _updateProgressDetailed(
  podcastId,
  27,
  '🔢 Generating embeddings with 76% cache savings...',
  stage: 'embedding',
);

final chunkTexts = chunks.map((c) => c['text'] as String).toList();
final embeddings = await _embeddingCache.getEmbeddingsWithCache(
  texts: chunkTexts,
);
```

### **Stage 6: Vector Store (Pinecone) (30-35%)**
```dart
await _updateProgressDetailed(
  podcastId,
  33,
  '☁️ Storing in Pinecone vector database...',
  stage: 'storage',
);

final namespace = 'podcast_$podcastId';
await _vectorStore.upsertChunks(
  chunks: chunks,
  embeddings: embeddings,
  namespace: namespace,
);
```

### **Stage 7: Semantic Search (35-40%)**
```dart
await _updateProgressDetailed(
  podcastId,
  38,
  '🔎 Searching 50 most relevant chunks...',
  stage: 'search',
);

final query = 'Generate comprehensive podcast about ${documentNames.join(", ")}';
final searchResults = await _vectorStore.search(
  query: query,
  namespace: namespace,
  topK: 50,
);
```

### **Stage 8: Reranking (40-45%)**
```dart
await _updateProgressDetailed(
  podcastId,
  43,
  '🎯 Reranking to top 20 most relevant chunks...',
  stage: 'reranking',
);

final rerankedResults = await _reranking.rerank(
  query: query,
  results: searchResults,
  topK: 20,
);
```

### **Stage 9: RAG Script Generation (45-60%)**
```dart
await _updateProgressDetailed(
  podcastId,
  50,
  '✍️ Generating RAG-enhanced script with citations...',
  stage: 'generation',
);

final script = await _ragScriptGen.generateScriptWithRAG(
  query: query,
  ragResults: rerankedResults,
  knowledgeGraph: knowledge,
  style: preferences.voiceStyle.name,
  duration: length,
);
```

### **Stage 10: Humanization (60-65%)**
```dart
await _updateProgressDetailed(
  podcastId,
  63,
  '🎙️ Adding natural speech patterns (um, are you sure?, laughs)...',
  stage: 'humanization',
);

final humanizedScript = _humanizationService.humanizeScript(script);
```

### **Stage 11: SSML Enhancement (65-70%)**
```dart
await _updateProgressDetailed(
  podcastId,
  68,
  '🔊 Enhancing with SSML prosody and emotions...',
  stage: 'ssml',
);

final ssmlScript = await _enhancedTTS.enhanceScriptWithSSML(
  script: humanizedScript,
  voices: [preferences.host1Voice, preferences.host2Voice],
);
```

---

## 🔄 Variables to Update

### **REMOVE:**
```dart
final ragContext = ...
final analysisResult = ...
final synthesisResult = ...
String combinedText = ...
```

### **ADD:**
```dart
final extractedTexts = ...  // From _extractAllDocuments()
final chunks = ...           // From _chunking
final knowledge = ...        // From _knowledgeExtraction
final embeddings = ...       // From _embeddingCache
final namespace = ...        // For Pinecone
final searchResults = ...    // From _vectorStore.search()
final rerankedResults = ...  // From _reranking
final script = ...           // From _ragScriptGen
final humanizedScript = ...  // From _humanizationService
final ssmlScript = ...       // From _enhancedTTS
```

### **KEEP (Update Usage):**
```dart
final sessionId = _uuid.v4();
final audioSegments = await _synthesizeEnhancedSpeech(
  segments: ssmlScript['segments'], // Changed from humanizedScript
  ...
);
```

---

## 📊 Progress Tracking Updates

### **OLD Progress Points:**
- 5%: Extracting documents
- 15%: RAG processing
- 20%: Content analysis
- 25%: Document synthesis
- 30%: Script generation

### **NEW Progress Points (11 Stages):**
- 3%: Input detection
- 8-15%: Text extraction
- 18%: Chunking
- 23%: Knowledge extraction
- 27%: Embedding generation
- 33%: Pinecone storage
- 38%: Semantic search
- 43%: Reranking
- 50%: Script generation
- 63%: Humanization
- 68%: SSML enhancement
- 70%+: Audio synthesis (existing)

---

## ⚠️ Critical Points

### **1. Error Handling:**
All new service calls should have try-catch blocks

### **2. Progress Updates:**
Use `_updateProgressDetailed()` helper for consistency

### **3. Variable Flow:**
```
documentUrls 
  → extractedTexts 
  → chunks 
  → embeddings 
  → searchResults 
  → rerankedResults 
  → script 
  → humanizedScript 
  → ssmlScript 
  → audioSegments
```

### **4. Backward Compatibility:**
Keep old services initialized but unused (for now)

### **5. Session ID:**
Use the same `sessionId` for Pinecone namespace uniqueness

---

## 🧪 Testing Checklist

After implementation:
- [ ] Test with single PDF
- [ ] Test with multiple PDFs
- [ ] Test with YouTube URL
- [ ] Test with image (OCR)
- [ ] Test with web URL
- [ ] Verify progress updates show all 11 stages
- [ ] Check humanization appears in output
- [ ] Validate citations in script
- [ ] Confirm cache hit rate > 60%
- [ ] Verify Pinecone storage/search works

---

## 📁 File to Modify

**lib/services/podcast/podcast_generation_service.dart**
- **Lines to Replace:** 400-475 (75 lines)
- **New Code:** ~150 lines (11 stages)
- **Net Change:** +75 lines

---

## ⏱️ Implementation Time

- **Careful Review:** 15 minutes
- **Code Replacement:** 30 minutes
- **Error Handling:** 15 minutes
- **Testing:** 30 minutes
- **Total:** ~1.5 hours

---

## 🚀 Next Action

Replace lines 400-475 with the new 11-stage pipeline code, ensuring:
1. All 11 stages are implemented
2. Progress tracking is detailed
3. Error handling is comprehensive
4. Variable flow is correct
5. SSML script feeds into audio synthesis

**Ready to proceed with replacement!**

