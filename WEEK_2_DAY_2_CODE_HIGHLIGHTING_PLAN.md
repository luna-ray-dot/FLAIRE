# 💻 Week 2 Day 2: Code Syntax Highlighting - Implementation Plan

**Date:** November 12, 2025  
**Status:** 🚀 **STARTING NOW**  
**Duration:** 3-4 hours  
**Goal:** Professional code display with syntax highlighting in AI chat

---

## 🎯 Objectives

Add beautiful syntax-highlighted code blocks to the AI chat interface, supporting 50+ programming languages with professional themes and copy/download functionality.

---

## 📋 Implementation Phases

### Phase 1: Package Setup (15 min)
**Goal:** Install and configure code highlighting packages

#### Tasks
1. Add `flutter_highlight` to pubspec.yaml
2. Add `highlight` (core highlighting engine)
3. Run `flutter pub get`
4. Verify package installation

#### Package Details
```yaml
dependencies:
  flutter_highlight: ^0.7.0
  highlight: ^0.7.0
```

**Why flutter_highlight?**
- Built on highlight.js (industry standard)
- 50+ language support
- Multiple themes (VS Dark, GitHub, Monokai, etc.)
- Excellent performance
- Active maintenance

---

### Phase 2: Code Detection Service (30 min)
**Goal:** Create service to detect and parse code blocks in messages

#### File: `lib/services/code_highlight_service.dart`

#### Features
- Detect fenced code blocks: ```language\ncode\n```
- Detect inline code: `code`
- Auto language detection
- Language aliases support
- Extract code segments
- Parse metadata (filename, line numbers)

#### Code Block Patterns
```dart
// Fenced code blocks
// ```python
// def hello():
//     print("Hello")
// ```

RegExp fencedPattern = RegExp(
  r'```([a-z]*)\n([\s\S]*?)\n```',
  multiLine: true,
);

// Inline code
// `const x = 42;`
RegExp inlinePattern = RegExp(r'`([^`]+)`');
```

#### Data Structure
```dart
class CodeSegment {
  final String code;          // Code content
  final String? language;     // Language (auto-detected if null)
  final bool isBlock;         // Block vs inline
  final int startIndex;       // Position in text
  final int endIndex;         // End position
  final String? filename;     // Optional filename
  final int? startLine;       // Optional start line number
}

class ParsedMessageWithCode {
  final List<MessageSegment> segments;
  
  // Segment types:
  // - TextSegment (plain text)
  // - CodeSegment (code block/inline)
  // - LaTeXSegment (math, from Day 1)
}
```

#### Methods
```dart
class CodeHighlightService {
  // Parse message into segments
  ParsedMessageWithCode parseMessage(String text);
  
  // Extract all code blocks
  List<CodeSegment> extractCodeBlocks(String text);
  
  // Detect language from code
  String? detectLanguage(String code);
  
  // Language aliases
  String normalizeLanguage(String lang);
  
  // Syntax highlighting themes
  Map<String, TextStyle> getTheme(String themeName);
}
```

---

### Phase 3: Code Block Widget (60 min)
**Goal:** Create widget to display code with syntax highlighting

#### File: `lib/widgets/code_block_widget.dart`

#### Features
- Syntax highlighting with themes
- Language badge
- Copy code button
- Line numbers (toggle)
- Word wrap (toggle)
- Horizontal scroll for long lines
- Filename display (if provided)
- Download code as file
- Theme selection

#### Widget Structure
```dart
class CodeBlockWidget extends StatefulWidget {
  final String code;
  final String? language;
  final String? filename;
  final bool showLineNumbers;
  final bool enableWordWrap;
  final String theme;          // 'vs-dark', 'github', 'monokai'
  final VoidCallback? onCopy;
  
  @override
  Widget build(BuildContext context) {
    return Container(
      child: Column([
        _buildToolbar(),      // Language + actions
        _buildCodeView(),     // Highlighted code
      ]),
    );
  }
  
  Widget _buildToolbar() {
    return Row([
      _buildLanguageBadge(),
      Spacer(),
      _buildLineNumbersToggle(),
      _buildWrapToggle(),
      _buildCopyButton(),
      _buildDownloadButton(),
    ]);
  }
  
  Widget _buildCodeView() {
    return HighlightView(
      code,
      language: language ?? 'plaintext',
      theme: _getHighlightTheme(theme),
      padding: EdgeInsets.all(16),
      textStyle: TextStyle(
        fontFamily: 'monospace',
        fontSize: 13,
      ),
    );
  }
}
```

#### Supported Languages
```
- JavaScript / TypeScript
- Python
- Java / Kotlin
- C / C++ / C#
- Swift / Objective-C
- Go / Rust
- Ruby / PHP
- SQL
- HTML / CSS / SCSS
- JSON / YAML / XML
- Bash / Shell
- Dart / Flutter
- React / Vue
- And 40+ more...
```

#### Themes
```dart
// Available themes
- vs-dark (VS Code Dark) - Default
- github (GitHub Light)
- monokai (Sublime Text)
- atom-one-dark
- dracula
- solarized-dark
- solarized-light
```

---

### Phase 4: Message Integration (45 min)
**Goal:** Integrate code highlighting into message display

#### File: `lib/screens/ai_tutor/unified_ai_chat_screen.dart`

#### Changes Needed

1. **Import Code Service & Widget**
```dart
import '../../services/code_highlight_service.dart';
import '../../widgets/code_block_widget.dart';
```

2. **Add Code Service Instance**
```dart
final CodeHighlightService _codeService = CodeHighlightService();
```

3. **Update Message Rendering Method**
```dart
Widget _buildMessageContent(String content) {
  // Parse with both LaTeX and Code services
  final parsedLaTeX = _latexService.parseMessage(content);
  final parsedCode = _codeService.parseMessage(content);
  
  // Combine and render segments
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: _buildCombinedSegments(parsedLaTeX, parsedCode),
  );
}

List<Widget> _buildCombinedSegments(
  ParsedMessage latex,
  ParsedMessageWithCode code,
) {
  // Smart merging of segments
  // Priority: Code blocks > LaTeX > Text
  final widgets = <Widget>[];
  
  for (final segment in code.segments) {
    if (segment is CodeSegment && segment.isBlock) {
      widgets.add(CodeBlockWidget(
        code: segment.code,
        language: segment.language,
        filename: segment.filename,
        theme: 'vs-dark',
      ));
    } else if (segment is CodeSegment && !segment.isBlock) {
      widgets.add(_buildInlineCode(segment.code));
    } else if (segment is LaTeXSegment) {
      widgets.add(LaTeXRenderer(
        latex: segment.content,
        isBlock: segment.isBlock,
      ));
    } else if (segment is TextSegment) {
      widgets.add(Text(segment.content));
    }
  }
  
  return widgets;
}

Widget _buildInlineCode(String code) {
  return Container(
    padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
    decoration: BoxDecoration(
      color: Colors.black.withOpacity(0.3),
      borderRadius: BorderRadius.circular(3),
    ),
    child: Text(
      code,
      style: TextStyle(
        fontFamily: 'monospace',
        fontSize: 13,
        color: Colors.lightGreen[300],
      ),
    ),
  );
}
```

4. **Add Code Actions**
```dart
void _copyCode(String code) {
  Clipboard.setData(ClipboardData(text: code));
  _showSnackBar('Code copied to clipboard');
}

void _downloadCode(String code, String language) async {
  final extension = _getFileExtension(language);
  final filename = 'code_${DateTime.now().millisecondsSinceEpoch}.$extension';
  
  // Save to downloads or share
  final directory = await getApplicationDocumentsDirectory();
  final file = File('${directory.path}/$filename');
  await file.writeAsString(code);
  
  await Share.shareXFiles([XFile(file.path)]);
}
```

---

### Phase 5: Testing & Polish (30 min)
**Goal:** Test all code highlighting features and polish UX

#### Test Cases

##### Basic Highlighting
- [ ] JavaScript: `console.log('Hello')`
- [ ] Python: `print("Hello")`
- [ ] Java: `System.out.println("Hello");`
- [ ] Dart: `print('Hello');`
- [ ] HTML: `<div>Hello</div>`
- [ ] CSS: `.class { color: red; }`
- [ ] SQL: `SELECT * FROM users;`
- [ ] JSON: `{"key": "value"}`

##### Code Block Detection
- [ ] Fenced blocks with language
- [ ] Fenced blocks without language
- [ ] Multiple code blocks in message
- [ ] Code + text + LaTeX mixed
- [ ] Inline code: `const x = 42;`

##### Features
- [ ] Language badge displays correctly
- [ ] Copy button works
- [ ] Line numbers toggle
- [ ] Word wrap toggle
- [ ] Theme selection
- [ ] Horizontal scroll works
- [ ] Mobile responsive

##### Auto-detection
- [ ] Detects JavaScript from syntax
- [ ] Detects Python from syntax
- [ ] Detects HTML from tags
- [ ] Defaults to plaintext if uncertain

##### Edge Cases
- [ ] Empty code block
- [ ] Very long lines (> 200 chars)
- [ ] Special characters
- [ ] Unicode in code
- [ ] Multiple languages in one message

---

## 📊 UI Specifications

### Code Block Container
- **Background:** Black with 95% opacity
- **Border:** 1px white with 10% opacity
- **Border Radius:** 8px
- **Margin:** 12px vertical
- **Padding:** 0 (toolbar + code have own padding)

### Toolbar
- **Height:** 40px
- **Background:** Slightly lighter than code area
- **Padding:** 8px horizontal
- **Border Bottom:** 1px white with 5% opacity

### Language Badge
- **Background:** Primary gradient
- **Padding:** 4px 8px
- **Border Radius:** 4px
- **Font:** 11px, bold, uppercase
- **Examples:** "PYTHON", "JAVASCRIPT", "DART"

### Action Buttons
- **Size:** 28x28px
- **Icon Size:** 16px
- **Color:** White with 70% opacity
- **Hover:** White with 100% opacity
- **Spacing:** 8px between buttons

### Code Area
- **Background:** Darker than container
- **Padding:** 16px
- **Font:** Monospace, 13px
- **Line Height:** 1.5
- **Horizontal Scroll:** Auto (when wrap off)
- **Max Height:** None (full content)

### Line Numbers
- **Width:** 40px (fixed)
- **Color:** White with 30% opacity
- **Font:** Monospace, 12px
- **Align:** Right
- **Padding:** 0 8px 0 0

### Inline Code
- **Background:** Black with 30% opacity
- **Padding:** 2px 4px
- **Border Radius:** 3px
- **Font:** Monospace, 13px
- **Color:** Light green (#90EE90)

---

## 🎨 Example Layouts

### Code Block with Toolbar
```
┌──────────────────────────────────────┐
│ [PYTHON] ▭ ⊟ 📋 ⬇         │ <- Toolbar
├──────────────────────────────────────┤
│ def hello_world():              │
│     """Greet the world"""       │
│     print("Hello, World!")      │
│                                  │
└──────────────────────────────────────┘
```

### Inline Code in Text
```
The function `console.log()` prints to console.
             └─────────────┘
            Inline code style
```

### Mixed Content
```
To calculate area, use the formula $A = \pi r^2$:

┌──────────────────────────────────────┐
│ [PYTHON]                📋 ⬇         │
├──────────────────────────────────────┤
│ import math                      │
│                                  │
│ def area(radius):                │
│     return math.pi * radius ** 2 │
└──────────────────────────────────────┘

This gives you the area in square units.
```

---

## 🚀 Implementation Order

1. ✅ **Phase 1:** Install packages (15 min)
2. ✅ **Phase 2:** Create code service (30 min)
3. ✅ **Phase 3:** Build code widget (60 min)
4. ✅ **Phase 4:** Integrate into messages (45 min)
5. ✅ **Phase 5:** Test & polish (30 min)

**Total:** ~180 minutes (3 hours)

---

## ✅ Completion Checklist

### Phase 1: Setup
- [ ] Add `flutter_highlight` to pubspec.yaml
- [ ] Add `highlight` to pubspec.yaml
- [ ] Run `flutter pub get`
- [ ] Verify no conflicts

### Phase 2: Service
- [ ] Create `CodeHighlightService` class
- [ ] Implement regex patterns
- [ ] Parse message into segments
- [ ] Extract code blocks
- [ ] Auto-detect language
- [ ] Handle edge cases

### Phase 3: Widget
- [ ] Create `CodeBlockWidget` widget
- [ ] Build toolbar with actions
- [ ] Integrate `flutter_highlight`
- [ ] Add language badge
- [ ] Copy button
- [ ] Download button
- [ ] Line numbers toggle
- [ ] Word wrap toggle
- [ ] Theme selection
- [ ] Styling complete

### Phase 4: Integration
- [ ] Import service & widget
- [ ] Add service instance
- [ ] Update message rendering
- [ ] Combine LaTeX + Code segments
- [ ] Add inline code styling
- [ ] Add copy/download actions
- [ ] Test in unified screen

### Phase 5: Testing
- [ ] Test 10+ languages
- [ ] Verify syntax highlighting
- [ ] Test copy functionality
- [ ] Test line numbers
- [ ] Test word wrap
- [ ] Check performance
- [ ] Mobile responsive
- [ ] Theme switching

---

## 🎯 Success Criteria

### Functionality ✅
- Code blocks highlight correctly
- 50+ languages supported
- Copy/download works
- Line numbers toggle
- Word wrap toggle
- Auto-detection accurate

### Code Quality ✅
- Service layer separation
- Widget composition
- Error handling
- Type safety
- Code comments

### User Experience ✅
- Beautiful syntax colors
- Professional themes
- Clear action buttons
- Fast performance
- Mobile friendly

---

## 📈 Expected Outcome

After Day 2, the AI chat will:
- 💻 Display beautifully highlighted code
- 🎨 Support 50+ programming languages
- 📋 Allow copying code easily
- ⬇️ Download code as files
- 🎯 Auto-detect languages
- ⚡ Perform smoothly with large code blocks

**Ready to make code beautiful! 🚀**

---

*Created: November 12, 2025*  
*Status: Ready to implement*  
*Next: Phase 1 - Package Setup* ✨
