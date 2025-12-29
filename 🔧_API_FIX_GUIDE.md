# 🔧 API SIGNATURE FIX GUIDE

## Critical Fixes Needed

### 1. **EnhancedChunkingService**
**❌ Current:** `_chunking.chunkDocuments(documents, documentNames)`
**✅ Correct:** Loop and call `chunkDocument` for each document
```dart
final allChunks = <DocumentChunk>[];
for (int i = 0; i < extractedTexts.length; i++) {
  final chunks = await _chunking.chunkDocument(
    text: extractedTexts[i],
    documentName: documentNames[i],
  );
  allChunks.addAll(chunks);
}
```

### 2. **KnowledgeExtractionService**
**❌ Current:** `extractKnowledge(documents)`
**✅ Correct:** `buildKnowledgeGraph(documents, documentNames)`
```dart
final knowledge = await _knowledgeExtraction.buildKnowledgeGraph(
  documents: extractedTexts,
  documentNames: documentNames,
);
```

### 3. **EmbeddingCacheService**
**❌ Current:** `getEmbeddingsWithCache(texts)`
**✅ Correct:** `generateEmbeddingsBatch(texts)`
```dart
final chunkTexts = allChunks.map((c) => c.text).toList();
final embeddings = await _embeddingCache.generateEmbeddingsBatch(
  texts: chunkTexts,
);
```

### 4. **VectorStoreService**
**❌ Current:** `upsertChunks(chunks, embeddings, namespace)`
**✅ Correct:** `upsertVectors` with proper metadata
```dart
await _vectorStore.upsertVectors(
  namespace: namespace,
  vectors: List.generate(
    allChunks.length,
    (i) => VectorRecord(
      id: '${documentNames[i]}_chunk_$i',
      values: embeddings[i],
      metadata: {
        'text': allChunks[i].text,
        'documentName': documentNames[i],
        'chunkIndex': i,
      },
    ),
  ),
);
```

**❌ Current:** `search(query, namespace, topK)`
**✅ Correct:** `query` requires embedding
```dart
// First generate query embedding
final queryEmbedding = await _embeddingCache.generateEmbeddingsBatch(
  texts: [query],
);

// Then query
final searchResults = await _vectorStore.query(
  queryVector: queryEmbedding.first,
  namespace: namespace,
  topK: 50,
);
```

### 5. **RerankingService**
**❌ Current:** `rerank(query, results, topK)`
**✅ Correct:** `rerank(query, candidates, topN)`
```dart
// Convert VectorMatch to ChunkWithScore
final candidates = searchResults.map((match) => 
  ChunkWithScore(
    chunk: DocumentChunk(
      text: match.metadata['text'] as String,
      documentName: match.metadata['documentName'] as String,
      chunkIndex: match.metadata['chunkIndex'] as int,
      tokens: 300,
    ),
    score: match.score,
  )
).toList();

final rerankedResults = await _reranking.rerank(
  query: query,
  candidates: candidates,
  topN: 20,
);
```

### 6. **RAGScriptGenerationService**
**❌ Current:** `generateScriptWithRAG(query, ragResults, knowledgeGraph, style, duration)`
**✅ Correct:** `generateScript(sessionId, userId, focus, style, targetDuration)`
```dart
final script = await _ragScriptGen.generateScript(
  sessionId: sessionId,
  userId: _auth.currentUser?.uid ?? 'anonymous',
  focus: query,
  style: _mapToP odcastStyle(preferences.voiceStyle),
  targetDuration: Duration(minutes: length),
);
```

### 7. **EnhancedTTSService**
**❌ Current:** `enhanceScriptWithSSML(script, voices)`
**✅ Correct:** `enhanceScriptWithSSML(script, hostAProfile, hostBProfile)`
```dart
final enhancedScript = await _enhancedTTS.enhanceScriptWithSSML(
  script: script, // PodcastScript type
  hostAProfile: _mapToVoiceProfile(preferences.host1Voice),
  hostBProfile: _mapToVoiceProfile(preferences.host2Voice),
);
```

### 8. **SSMLScript Access**
**❌ Current:** `enhancedScript['segments']`
**✅ Correct:** `enhancedScript.exchanges`
```dart
// Convert SSMLExchange to old format for audio synthesis
final segments = enhancedScript.exchanges.map((exchange) => {
  'speaker': exchange.host == 'A' ? 'host1' : 'host2',
  'text': exchange.text,
  'ssml': exchange.ssml,
  'emotion': exchange.emotion,
}).toList();
```

### 9. **Humanization Integration**
The humanization service expects `Map<String, dynamic>` but we now have `PodcastScript`.
**Options:**
1. Skip humanization (already in SSML)
2. Convert PodcastScript → Map → humanize → convert back
3. Update humanization to work with PodcastScript

**Recommendation:** Skip humanization since SSML already has prosody

---

## Helper Methods Needed

### **_mapToPodcastStyle()**
```dart
PodcastStyle _mapToPodcastStyle(VoiceStyle style) {
  switch (style) {
    case VoiceStyle.conversational:
      return PodcastStyle.conversational;
    case VoiceStyle.educational:
      return PodcastStyle.educational;
    case VoiceStyle.entertaining:
      return PodcastStyle.entertaining;
    case VoiceStyle.professional:
      return PodcastStyle.professional;
    default:
      return PodcastStyle.conversational;
  }
}
```

### **_mapToVoiceProfile()**
```dart
VoiceProfile _mapToVoiceProfile(String voiceId) {
  // Map voice IDs to profiles
  // This is a simplified version
  return VoiceProfile(
    baseRate: '100%',
    basePitch: '+0Hz',
    baseVolume: '+0dB',
    speakingStyle: SpeakingStyle.conversational,
  );
}
```

---

## Simplified Alternative: Use Existing Pipeline

**Option:** Keep the new helper methods but use the existing script generation temporarily, then gradually integrate new services.

This would allow us to:
1. ✅ Use new extraction methods (OCR, transcription, scraping)  
2. ✅ Keep existing script generation working
3. ⏳ Gradually integrate RAG services one at a time

**Trade-off:** Less disruptive but slower full integration

---

## Recommendation

**Phase 13 Part 3A:** Fix extraction pipeline only
- Use `_extractAllDocuments()` for 7 input types
- Keep existing RAG/script generation
- Test thoroughly

**Phase 13 Part 3B:** Integrate new RAG services
- Replace RAG pipeline with full 11-stage process
- Add all API fixes above
- Create helper mappers

**Estimated Time:**
- Part 3A: 30 minutes
- Part 3B: 2-3 hours

