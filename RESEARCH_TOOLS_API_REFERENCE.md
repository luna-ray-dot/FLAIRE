# Research Tools - Quick API Reference

## 🚀 All Services Overview

### 1. Citation Management
```dart
final service = EnterpriseResearchService();

// Search academic papers (3 APIs)
final papers = await service.searchAndAddCitations(
  query: 'machine learning',
  userId: userId,
  maxResults: 10,
);

// Import from URL
final citation = await service.importCitationFromUrl(
  url: 'https://doi.org/10.1234/example',
  userId: userId,
  citationStyle: 'APA',
);

// Add citation manually
final citation = await service.addCitation(
  userId: userId,
  title: 'Paper Title',
  author: 'Author Name',
  source: 'Journal Name',
  url: 'https://...',
  citationStyle: 'APA',
  notes: 'Important paper',
  tags: 'ML, AI, Deep Learning',
);

// Get all citations
final citations = await service.getCitations(userId);
```

### 2. Import/Export (NEW ✨)
```dart
// Import from BibTeX file
final file = File('/path/to/references.bib');
final citations = await service.importCitations(file, userId);

// Export to EndNote XML
final endnoteXml = await service.exportCitations(
  citations: citations,
  format: 'endnote',
);

// Export to RIS
final ris = await service.exportCitations(
  citations: citations,
  format: 'ris',
);

// Export to HTML (Word/Docs)
final html = await service.exportCitations(
  citations: citations,
  format: 'html',
  citationStyle: 'APA',
);
```

### 3. Multi-Language Plagiarism (NEW ✨)
```dart
// Auto-detect language
final language = service.detectLanguage(text);
// Returns: 'en', 'es', 'fr', 'de', 'zh', 'ar', 'pt', 'ru'

// Check plagiarism in any language
final report = await service.checkMultilingualPlagiarism(
  text: text,
  userId: userId,
  language: language, // Optional, auto-detected if null
  threshold: 0.3,
);

print('Similarity: ${report.overallSimilarity}%');
print('Risk: ${report.riskLevel}'); // None/Low/Medium/High
print('Matches: ${report.matches.length}');

// Get supported languages
final languages = service.getSupportedLanguages();
// Returns: ['en', 'es', 'fr', 'de', 'zh', 'ar', 'pt', 'ru']
```

### 4. Code Plagiarism (NEW ✨)
```dart
// Check code plagiarism (14 languages supported)
final report = await service.checkCodePlagiarism(
  code: sourceCode,
  language: 'python', // dart, java, python, js, ts, cpp, c, csharp, go, rust, php, ruby, swift, kotlin
  userId: userId,
  threshold: 0.4,
);

print('Similarity: ${report.overallSimilarity}%');
print('Severity: ${report.severity}'); // None/Low/Medium/High/Critical

// Analyze code complexity
final complexity = service.analyzeCodeComplexity(code, 'python');
print('Lines: ${complexity['lines']}');
print('Tokens: ${complexity['tokens']}');
print('Control Structures: ${complexity['controlStructures']}');
print('Complexity Level: ${complexity['complexityLevel']}'); // Low/Medium/High
```

### 5. Collaborative Research (NEW ✨)
```dart
// Create shared project
final projectId = await service.createSharedProject(
  name: 'Research Project',
  description: 'Collaborative bibliography',
  ownerId: currentUserId,
  ownerName: 'Dr. Smith',
  collaboratorIds: ['user1', 'user2'],
);

// Add collaborator
await service.addCollaborator(
  projectId: projectId,
  userId: 'newUser',
  userName: 'Dr. Johnson',
  permission: 'editor', // 'viewer', 'editor', 'owner'
  requesterId: currentUserId,
);

// Get user's projects (real-time)
service.getUserProjects(userId).listen((projects) {
  for (final project in projects) {
    print('${project.name}: ${project.citationCount} citations');
  }
});

// Add citation to project
await service.addCitationToProject(
  projectId: projectId,
  citation: citation,
  userId: userId,
);

// Get project citations (real-time)
service.getProjectCitations(projectId).listen((citations) {
  print('Citations: ${citations.length}');
});
```

### 6. Citation Annotations (NEW ✨)
```dart
// Add annotation
final annotationId = await service.addAnnotation(
  projectId: projectId,
  citationId: citationId,
  userId: userId,
  userName: 'Dr. Smith',
  content: 'This is a key reference for our methodology',
  type: 'comment', // 'comment', 'highlight', 'question'
);

// Reply to annotation
await service.replyToAnnotation(
  projectId: projectId,
  citationId: citationId,
  annotationId: annotationId,
  userId: userId,
  userName: 'Dr. Johnson',
  content: 'I agree, excellent paper',
);

// Get annotations (real-time)
service.getCitationAnnotations(
  projectId: projectId,
  citationId: citationId,
).listen((annotations) {
  for (final ann in annotations) {
    print('${ann.userName}: ${ann.content}');
    print('  Type: ${ann.type}');
    print('  Likes: ${ann.likes.length}');
    print('  Replies: ${ann.replies.length}');
  }
});
```

### 7. Traditional Plagiarism (English)
```dart
final result = await service.checkPlagiarism(
  text: 'Your essay text...',
  userId: userId,
  checkAgainstSources: true,
  checkAgainstWeb: true,
);

print('Similarity: ${result.overallSimilarity}%');
print('Risk: ${result.riskLevel}');
```

### 8. Source Verification
```dart
final source = await service.addResearchSource(
  userId: userId,
  title: 'Source Title',
  url: 'https://example.com',
  sourceType: 'article',
  notes: 'Important source',
);

// Verify source credibility
await service.verifyResearchSource(
  sourceId: source.id,
  userId: userId,
);
```

### 9. Bibliography Generation
```dart
final entries = await service.generateBibliography(
  userId: userId,
  citationStyle: 'APA',
  sortBy: 'author', // 'author', 'date', 'title'
);

for (final entry in entries) {
  print(entry.formattedCitation);
}
```

### 10. Research Settings
```dart
// Save settings
await service.saveResearchSettings(
  userId: userId,
  settings: ResearchSettings(
    defaultCitationStyle: 'APA',
    autoSaveEnabled: true,
    plagiarismThreshold: 0.3,
    enableRealTimeSync: true,
  ),
);

// Get settings
final settings = await service.getResearchSettings(userId);

// Watch settings (real-time)
service.watchResearchSettings(userId).listen((settings) {
  print('Citation Style: ${settings?.defaultCitationStyle}');
});
```

## 📊 Supported Formats

### Citation Styles
- APA (American Psychological Association)
- MLA (Modern Language Association)
- Chicago (Chicago Manual of Style)
- Harvard
- IEEE
- Vancouver

### Import Formats
- BibTeX (.bib, .bibtex)
- RIS (.ris)

### Export Formats
- BibTeX
- RIS
- EndNote XML (.xml)
- HTML (Word/Google Docs)

### Languages (Plagiarism)
- English (en)
- Spanish (es)
- French (fr)
- German (de)
- Chinese (zh)
- Arabic (ar)
- Portuguese (pt)
- Russian (ru)

### Programming Languages (Code Plagiarism)
- Dart
- Java
- Python
- JavaScript
- TypeScript
- C++
- C
- C#
- Go
- Rust
- PHP
- Ruby
- Swift
- Kotlin

## 🔥 Real-Time Streams

All these methods return real-time Firestore streams:

```dart
// Citations
service.watchCitations(userId)

// Sources
service.watchResearchSources(userId)

// Bibliography
service.watchBibliographyEntries(userId, citationStyle)

// Settings
service.watchResearchSettings(userId)

// Shared Projects
service.getUserProjects(userId)

// Project Citations
service.getProjectCitations(projectId)

// Annotations
service.getCitationAnnotations(projectId, citationId)

// Activity
service.getProjectActivity(projectId)
```

## 🎯 Quick Start Examples

### Example 1: Complete Research Workflow
```dart
final service = EnterpriseResearchService();

// 1. Search for papers
final papers = await service.searchAndAddCitations(
  query: 'neural networks',
  userId: userId,
  maxResults: 5,
);

// 2. Import additional citations
final file = File('references.bib');
final imported = await service.importCitations(file, userId);

// 3. Check essay for plagiarism
final essay = 'Your essay text...';
final plagReport = await service.checkMultilingualPlagiarism(
  text: essay,
  userId: userId,
);

if (plagReport.riskLevel == 'High') {
  print('Warning: High plagiarism risk!');
}

// 4. Generate bibliography
final bibliography = await service.generateBibliography(
  userId: userId,
  citationStyle: 'APA',
  sortBy: 'author',
);

// 5. Export to Word
final html = await service.exportCitations(
  citations: await service.getCitations(userId),
  format: 'html',
  citationStyle: 'APA',
);

// Save or share the HTML
```

### Example 2: Team Research Project
```dart
// Create shared project
final projectId = await service.createSharedProject(
  name: 'AI Ethics Research',
  description: 'Team research on ethical AI',
  ownerId: userId,
  ownerName: 'Prof. Smith',
  collaboratorIds: ['student1', 'student2', 'student3'],
);

// Everyone adds citations
await service.addCitationToProject(
  projectId: projectId,
  citation: myCitation,
  userId: userId,
);

// Team members annotate
await service.addAnnotation(
  projectId: projectId,
  citationId: citationId,
  userId: userId,
  userName: 'Prof. Smith',
  content: 'Excellent source for introduction',
  type: 'highlight',
);

// Export final bibliography
final exportedBib = await service.exportProjectBibliography(
  projectId: projectId,
  format: 'endnote',
  citationStyle: 'APA',
);
```

### Example 3: Code Assignment Checking
```dart
final studentCode = '''
public class BubbleSort {
    public static void sort(int[] arr) {
        int n = arr.length;
        for (int i = 0; i < n-1; i++) {
            for (int j = 0; j < n-i-1; j++) {
                if (arr[j] > arr[j+1]) {
                    int temp = arr[j];
                    arr[j] = arr[j+1];
                    arr[j+1] = temp;
                }
            }
        }
    }
}
''';

final report = await service.checkCodePlagiarism(
  code: studentCode,
  language: 'java',
  userId: studentId,
);

if (report.severity == 'High' || report.severity == 'Critical') {
  print('Potential code plagiarism detected!');
  print('Similarity: ${report.overallSimilarity}%');
  
  for (final match in report.matches) {
    print('Match: ${match.sourceName} (${match.similarityScore}%)');
  }
}
```

## 📱 UI Integration Tips

### Show Real-Time Updates
```dart
StreamBuilder<List<Citation>>(
  stream: service.getProjectCitations(projectId),
  builder: (context, snapshot) {
    if (!snapshot.hasData) return CircularProgressIndicator();
    
    final citations = snapshot.data!;
    return ListView.builder(
      itemCount: citations.length,
      itemBuilder: (context, index) {
        return CitationTile(citation: citations[index]);
      },
    );
  },
)
```

### Handle File Import
```dart
import 'package:file_picker/file_picker.dart';

final result = await FilePicker.platform.pickFiles(
  type: FileType.custom,
  allowedExtensions: ['bib', 'bibtex', 'ris'],
);

if (result != null) {
  final file = File(result.files.single.path!);
  final citations = await service.importCitations(file, userId);
  
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('Imported ${citations.length} citations')),
  );
}
```

### Export and Share
```dart
final citations = await service.getCitations(userId);
final html = await service.exportCitations(
  citations: citations,
  format: 'html',
  citationStyle: 'APA',
);

// Save to file
final file = File('/path/to/bibliography.html');
await file.writeAsString(html);

// Or share using share_plus package
await Share.share(html, subject: 'My Bibliography');
```

## 🎓 Best Practices

1. **Always use real-time streams for collaborative features**
   ```dart
   service.getUserProjects(userId).listen((projects) {
     // UI updates automatically
   });
   ```

2. **Handle errors gracefully**
   ```dart
   try {
     await service.addCitation(...);
   } catch (e) {
     print('Error: $e');
     // Show user-friendly error message
   }
   ```

3. **Check permissions before actions**
   ```dart
   // The service handles permission checks internally
   // Just catch exceptions for UI feedback
   ```

4. **Use appropriate thresholds**
   ```dart
   // Text plagiarism: 0.3 (30%)
   // Code plagiarism: 0.4 (40%)
   ```

5. **Batch operations when possible**
   ```dart
   final ioService = CitationIOService();
   final allCitations = await ioService.importBatch([file1, file2, file3]);
   ```

---

**All features are production-ready with zero mock data!** 🎉
