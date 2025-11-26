# 🎨 Quick Reference: Using Visual Content & Internet Integration

## 🚀 Quick Start

### For Exam Questions with Diagrams:
```dart
// 1. Generate exam (diagrams included automatically)
final examService = ExamGenerationService(
  claudeService: ClaudeService(),
  geminiService: GeminiService(),
  webSearchService: WebSearchService(),
);

final exam = await examService.generateWeeklyExam(userId: userId);

// 2. Display questions with diagrams
for (final question in exam['questions']) {
  // Check if diagram prompt exists
  if (question['diagramPrompt'] != null) {
    // Generate actual diagram image
    final diagramBase64 = await examService._generateQuestionDiagram(
      question['diagramPrompt']
    );
    
    // Display the diagram
    if (diagramBase64 != null) {
      Image.memory(base64Decode(diagramBase64))
    }
  }
}
```

### For Study Questions with Diagrams:
```dart
// 1. Generate questions (diagrams included automatically)
final aiService = AIService();
final questions = await aiService.generateQuestions(
  text: contentText,
  count: 10,
  difficulty: 'medium',
  subject: 'Biology',
);

// 2. Display questions with diagrams
for (final question in questions) {
  if (question['diagramPrompt'] != null) {
    final diagram = await aiService.generateDiagramForQuestion(
      question['diagramPrompt']
    );
    
    if (diagram != null) {
      Image.memory(base64Decode(diagram))
    }
  }
}
```

### For Flashcards with Diagrams:
```dart
// 1. Generate flashcards (diagram prompts included)
final adaptiveService = AdaptiveLearningService(apiKey: key);
final content = await adaptiveService.generateDailyContent(
  userId: userId,
  courseId: courseId,
);

// 2. Display flashcards with diagrams
for (final card in content.cards) {
  if (card['diagramPrompt'] != null) {
    // Use GeminiService directly
    final gemini = GeminiService();
    final result = await gemini.generateImage(
      prompt: 'Educational diagram: ${card['diagramPrompt']}',
      aspectRatio: ImageAspectRatio.landscape,
    );
    
    if (result.isSuccess) {
      Image.memory(base64Decode(result.data!.images.first.base64Data))
    }
  }
}
```

## 📊 What's Automatically Enhanced

### Content Types with Visual Support:
- ✅ **Exam Questions** - 30% have diagram prompts
- ✅ **Study Questions** - 30% have diagram prompts  
- ✅ **Flashcards** - 30-40% have diagram prompts
- ✅ **Review Materials** - Visual aids included

### Content Types with Internet Enrichment:
- ✅ **Exam Generation** - Top 3 topics searched
- ✅ **Question Generation** - All sets enriched
- ✅ **Study Materials** - Context from web
- ✅ **Flashcards** - Real-world examples

## 🎯 JSON Structure Examples

### Question with Diagram Prompt:
```json
{
  "question": "Explain the water cycle",
  "options": ["A) ...", "B) ...", "C) ...", "D) ..."],
  "correctAnswer": "B",
  "explanation": "The water cycle involves evaporation, condensation, and precipitation...",
  "hint": "Think about how water moves between Earth's surface and atmosphere",
  "difficulty": "medium",
  "diagramPrompt": "Diagram showing the water cycle with labeled processes: evaporation from ocean, cloud formation, precipitation, and water return to ocean"
}
```

### Flashcard with Diagram Prompt:
```json
{
  "cardId": "biology_001",
  "type": "concept",
  "difficulty": 3,
  "front": "What is photosynthesis?",
  "back": "Photosynthesis is the process by which plants convert light energy into chemical energy...",
  "sourcePage": "45",
  "buildsOn": ["cell_structure", "chloroplasts"],
  "diagramPrompt": "Diagram of photosynthesis showing light reactions in thylakoids and Calvin cycle in stroma, with inputs (CO2, H2O, light) and outputs (glucose, O2)"
}
```

## 🌐 Web Search Examples

### Automatic Enrichment:
```dart
// Before (just text content):
"Photosynthesis is the process plants use to create food."

// After (with web enrichment):
"Photosynthesis is the process plants use to create food.

[Real-world Context]:
Recent research from MIT shows new artificial photosynthesis 
methods could revolutionize solar energy. Studies indicate that
understanding plant photosynthesis has led to developments in
clean energy technology. Scientists have discovered that some
algae perform photosynthesis 10x more efficiently than land plants."
```

## 🔧 Services Reference

### ExamGenerationService:
```dart
// Services available
final examService = ExamGenerationService(
  claudeService: ClaudeService(),        // Question generation
  geminiService: GeminiService(),        // Diagram generation
  webSearchService: WebSearchService(),  // Internet enrichment
);

// Methods
await examService.generateWeeklyExam(userId: userId);
await examService._enrichContentWithWebSearch(topics);
await examService._generateQuestionDiagram(prompt);
```

### AIService:
```dart
// Services available
final aiService = AIService();  // Auto-includes Gemini + WebSearch

// Methods
await aiService.generateQuestions(...);
await aiService.generateDiagramForQuestion(prompt);
await aiService._enrichWithWebSearch(subject, text);
```

### GeminiService:
```dart
final gemini = GeminiService();

// Image generation
final result = await gemini.generateImage(
  prompt: 'Educational diagram: ...',
  aspectRatio: ImageAspectRatio.landscape,
  numberOfImages: 1,
);

// Video generation
final video = await gemini.generateVideo(
  prompt: 'Educational video: ...',
  duration: VideoDuration.short,
);
```

### WebSearchService:
```dart
final webSearch = WebSearchService();

// Search
final result = await webSearch.search('topic name');

// News search
final news = await webSearch.searchNews('topic name');

// Get page content
final content = await webSearch.getPageContent('url');
```

## 📱 UI Integration

### Display Question with Diagram:
```dart
Widget buildQuestion(Map<String, dynamic> question) {
  return Column(
    children: [
      // Question text
      Text(question['question']),
      
      // Diagram (if available)
      if (question['diagramPrompt'] != null)
        FutureBuilder<String?>(
          future: _generateDiagram(question['diagramPrompt']),
          builder: (context, snapshot) {
            if (snapshot.hasData && snapshot.data != null) {
              return Image.memory(
                base64Decode(snapshot.data!),
                height: 200,
              );
            }
            return SizedBox.shrink();
          },
        ),
      
      // Options
      ...question['options'].map((opt) => 
        RadioListTile(title: Text(opt), ...)
      ),
    ],
  );
}
```

### Display Flashcard with Diagram:
```dart
Widget buildFlashcard(Map<String, dynamic> card) {
  return FlipCard(
    front: Column(
      children: [
        Text(card['front']),
        if (card['diagramPrompt'] != null)
          _buildDiagramWidget(card['diagramPrompt']),
      ],
    ),
    back: Text(card['back']),
  );
}
```

## ⚡ Performance Tips

### 1. Cache Diagrams:
```dart
final Map<String, String> _diagramCache = {};

Future<String?> getCachedDiagram(String prompt) async {
  if (_diagramCache.containsKey(prompt)) {
    return _diagramCache[prompt];
  }
  
  final diagram = await generateDiagram(prompt);
  if (diagram != null) {
    _diagramCache[prompt] = diagram;
  }
  return diagram;
}
```

### 2. Lazy Load Diagrams:
```dart
// Don't generate all diagrams at once
// Generate on-demand when user views the question/card
FutureBuilder(
  future: generateDiagramOnDemand(),
  builder: (context, snapshot) { ... },
)
```

### 3. Batch Web Searches:
```dart
// Already implemented in services
// Top 3 topics only to minimize API calls
```

## 🎓 Educational Use Cases

### 1. Visual Learners:
- Students who learn better with diagrams
- Complex processes need visual representation
- Spatial relationships require images

### 2. Concept Understanding:
- Abstract concepts made concrete with visuals
- Process flows easier to understand
- Comparisons clearer with side-by-side diagrams

### 3. Real-World Context:
- Current applications from internet
- Recent discoveries and research
- Practical examples from web

## 🔍 Troubleshooting

### No Diagram Generated:
```dart
// Check if API key is set
if (geminiApiKey.isEmpty) {
  print('⚠️ GEMINI_API_KEY not configured');
}

// Check result
final result = await gemini.generateImage(...);
if (result.isError) {
  print('Error: ${result.errorMessage}');
}
```

### No Web Results:
```dart
// Web search may fail, check result
final searchResult = await webSearch.search(query);
if (searchResult.answer.contains('No results found')) {
  // Use content without web enrichment
}
```

### Diagram Prompt Missing:
```dart
// Not all questions have diagrams (only 30%)
// Check before attempting to generate
if (question['diagramPrompt'] == null) {
  // Display without diagram
}
```

## 📚 Examples by Subject

### Biology:
```
Diagram Prompts:
- "Labeled diagram of cell structure"
- "Process flow of photosynthesis"
- "Human digestive system with organs"
```

### Chemistry:
```
Diagram Prompts:
- "Molecular structure of water"
- "Periodic table sections"
- "Chemical reaction diagram"
```

### Physics:
```
Diagram Prompts:
- "Force diagram showing vectors"
- "Circuit diagram with components"
- "Wave properties illustration"
```

### Math:
```
Diagram Prompts:
- "Graph of quadratic function"
- "Geometric proof illustration"
- "Number line showing inequalities"
```

## ✨ Summary

**Everything works automatically!**
- Just generate content normally
- Diagrams prompts are included (30-40%)
- Web enrichment happens automatically
- UI just needs to display the diagrams

**No complex setup needed:**
- Services auto-inject dependencies
- Error handling built-in
- Fallbacks implemented
- Performance optimized

**Rich learning experience:**
- Visual + Text + Context
- Multiple learning styles
- Current, relevant information
- Enhanced understanding

---

## 📞 Quick Help

**Want diagrams in content?**
→ Already included! Check `diagramPrompt` field

**Want internet context?**
→ Already included! Content auto-enriched

**How to display diagrams?**
→ Use examples above, call generate methods

**Performance concerns?**
→ Use caching and lazy loading tips

---

**You're all set! 🎉**
All study content now includes visual aids and internet-sourced information automatically!
