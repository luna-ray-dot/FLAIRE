# 📐 Week 2 Day 1: LaTeX & Math Rendering - Implementation Plan

**Date:** November 12, 2025  
**Status:** 🚀 **STARTING NOW**  
**Duration:** 3-4 hours  
**Goal:** Beautiful mathematical equation display in AI chat

---

## 🎯 Objectives

Transform the AI chat to display mathematical equations beautifully using LaTeX rendering, matching ChatGPT's math capabilities.

---

## 📋 Implementation Phases

### Phase 1: Package Setup (15 min)
**Goal:** Install and configure LaTeX rendering packages

#### Tasks
1. Add `flutter_math_fork` to pubspec.yaml
2. Run `flutter pub get`
3. Verify package installation
4. Test basic LaTeX rendering

#### Package Details
```yaml
dependencies:
  flutter_math_fork: ^0.7.2
```

**Why flutter_math_fork?**
- Most mature Flutter LaTeX package
- Excellent rendering quality
- Dark mode support
- Good performance
- Active maintenance

---

### Phase 2: LaTeX Detection Service (30 min)
**Goal:** Create service to detect and parse LaTeX in messages

#### File: `lib/services/latex_service.dart`

#### Features
- Detect inline LaTeX: `$...$`
- Detect block LaTeX: `$$...$$`
- Extract LaTeX expressions
- Validate LaTeX syntax
- Handle escaped delimiters
- Support alternative delimiters: `\(...\)`, `\[...\]`

#### LaTeX Patterns
```dart
// Inline: $x^2 + y^2 = r^2$
RegExp inlinePattern = RegExp(r'\$([^$]+)\$');

// Block: $$\int_0^\infty e^{-x^2} dx$$
RegExp blockPattern = RegExp(r'\$\$([^$]+)\$\$');

// Alternative inline: \(x^2\)
RegExp altInlinePattern = RegExp(r'\\\((.+?)\\\)');

// Alternative block: \[x^2\]
RegExp altBlockPattern = RegExp(r'\\\[(.+?)\\\]');
```

#### Data Structure
```dart
class LaTeXSegment {
  final String content;      // Raw LaTeX
  final bool isBlock;        // Block vs inline
  final int startIndex;      // Position in text
  final int endIndex;        // End position
}

class ParsedMessage {
  final List<MessageSegment> segments;
  
  // Segment types:
  // - TextSegment
  // - LaTeXSegment
  // - CodeSegment (future)
  // - LinkSegment (future)
}
```

#### Methods
```dart
class LaTeXService {
  // Parse message into segments
  ParsedMessage parseMessage(String text);
  
  // Extract all LaTeX
  List<LaTeXSegment> extractLaTeX(String text);
  
  // Validate LaTeX syntax
  bool isValidLaTeX(String latex);
  
  // Escape LaTeX for display
  String escapeLaTeX(String latex);
  
  // Common LaTeX templates
  String wrapInline(String latex);
  String wrapBlock(String latex);
}
```

---

### Phase 3: LaTeX Renderer Widget (45 min)
**Goal:** Create widget to render LaTeX beautifully

#### File: `lib/widgets/latex_renderer.dart`

#### Features
- Render inline LaTeX
- Render block LaTeX
- Copy LaTeX source
- Error handling with fallback
- Theme integration (light/dark)
- Loading state
- Tap to expand

#### Widget Structure
```dart
class LaTeXRenderer extends StatelessWidget {
  final String latex;          // LaTeX source
  final bool isBlock;          // Block vs inline
  final TextStyle? textStyle;  // Base text style
  final Color? backgroundColor;
  final bool showCopyButton;
  final VoidCallback? onError;
  
  @override
  Widget build(BuildContext context) {
    return Container(
      // Inline: Inline with text
      // Block: Centered, padded, larger
      child: _buildMathView(),
    );
  }
  
  Widget _buildMathView() {
    return Math.tex(
      latex,
      mathStyle: isBlock ? MathStyle.display : MathStyle.text,
      textStyle: textStyle,
      onErrorFallback: _buildErrorFallback,
    );
  }
  
  Widget _buildErrorFallback(FlutterMathException e) {
    return Container(
      child: Row([
        Icon(Icons.error_outline, color: Colors.red),
        Text('LaTeX Error: $latex'),
      ]),
    );
  }
  
  Widget _buildCopyButton() {
    return IconButton(
      icon: Icon(Icons.copy),
      onPressed: () => _copyToClipboard(latex),
    );
  }
}
```

#### Styling
```dart
// Inline Math
TextStyle inlineStyle = TextStyle(
  fontSize: 16,
  color: Theme.of(context).textTheme.bodyLarge?.color,
);

// Block Math
TextStyle blockStyle = TextStyle(
  fontSize: 20,
  color: Theme.of(context).textTheme.bodyLarge?.color,
);

// Block Container
Container blockContainer = Container(
  padding: EdgeInsets.symmetric(vertical: 16, horizontal: 24),
  margin: EdgeInsets.symmetric(vertical: 8),
  decoration: BoxDecoration(
    color: Theme.of(context).cardColor.withOpacity(0.5),
    borderRadius: BorderRadius.circular(8),
    border: Border.all(
      color: Colors.white.withOpacity(0.1),
    ),
  ),
  child: Center(child: mathWidget),
);
```

---

### Phase 4: Message Bubble Integration (60 min)
**Goal:** Integrate LaTeX rendering into message display

#### File: `lib/screens/ai_tutor/unified_ai_chat_screen.dart`

#### Changes Needed

1. **Import LaTeX Service & Widget**
```dart
import '../../services/latex_service.dart';
import '../../widgets/latex_renderer.dart';
```

2. **Add LaTeX Service Instance**
```dart
final LaTeXService _latexService = LaTeXService();
```

3. **Update Message Rendering Method**
```dart
Widget _buildMessageContent(String content) {
  final parsedMessage = _latexService.parseMessage(content);
  
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: parsedMessage.segments.map((segment) {
      if (segment is LaTeXSegment) {
        return LaTeXRenderer(
          latex: segment.content,
          isBlock: segment.isBlock,
          textStyle: _getMessageTextStyle(),
        );
      } else if (segment is TextSegment) {
        return Text(segment.content);
      }
      return SizedBox.shrink();
    }).toList(),
  );
}
```

4. **Add LaTeX Copy Action**
```dart
void _copyLaTeX(String latex) {
  Clipboard.setData(ClipboardData(text: latex));
  _showSnackBar('LaTeX copied to clipboard');
}
```

---

### Phase 5: Testing & Polish (30 min)
**Goal:** Test all LaTeX features and polish UX

#### Test Cases

##### Basic Rendering
- [ ] Inline: `$x^2 + y^2 = r^2$`
- [ ] Block: `$$E = mc^2$$`
- [ ] Superscript: `$x^{2n+1}$`
- [ ] Subscript: `$a_i$`
- [ ] Fractions: `$\frac{a}{b}$`
- [ ] Square root: `$\sqrt{x}$`
- [ ] Sum: `$\sum_{i=1}^{n} i$`
- [ ] Integral: `$\int_0^\infty e^{-x} dx$`

##### Advanced Math
- [ ] Matrix: `$$\begin{pmatrix} a & b \\ c & d \end{pmatrix}$$`
- [ ] Greek letters: `$\alpha, \beta, \gamma$`
- [ ] Limits: `$\lim_{x \to \infty} f(x)$`
- [ ] Derivatives: `$\frac{df}{dx}$`
- [ ] Partial derivatives: `$\frac{\partial f}{\partial x}$`
- [ ] Multiple lines: `$$\begin{aligned} x &= 1 \\ y &= 2 \end{aligned}$$`

##### Chemistry
- [ ] Chemical equation: `$\ce{H2O}$`
- [ ] Reaction: `$\ce{2H2 + O2 -> 2H2O}$`

##### Physics
- [ ] Vector: `$\vec{F} = m\vec{a}$`
- [ ] Unit vector: `$\hat{n}$`
- [ ] Tensor: `$T^{\mu\nu}$`

##### Edge Cases
- [ ] Empty LaTeX: `$$`
- [ ] Invalid syntax: `$\frac{a}{$`
- [ ] Escaped delimiters: `\$100`
- [ ] Multiple equations: `$x^2$ and $y^2$`
- [ ] Mixed content: `The area is $\pi r^2$ square units.`

##### UI/UX
- [ ] Copy button appears on hover
- [ ] Copy button works correctly
- [ ] Error fallback displays properly
- [ ] Theme changes (light/dark) work
- [ ] Block math centered
- [ ] Inline math flows with text
- [ ] Performance with many equations

---

## 📊 UI Specifications

### Inline LaTeX
- **Position:** Inline with text, baseline-aligned
- **Size:** Same as surrounding text (16px default)
- **Color:** Matches text color
- **Padding:** 2px horizontal
- **Background:** None (transparent)

### Block LaTeX
- **Position:** Centered, own line
- **Size:** 20px (larger than text)
- **Color:** Matches text color
- **Padding:** 16px vertical, 24px horizontal
- **Background:** Card color with 50% opacity
- **Border:** 1px white with 10% opacity
- **Radius:** 8px
- **Margin:** 8px vertical

### Copy Button
- **Position:** Top-right of block math, bottom-right of inline (on hover)
- **Size:** 18px icon
- **Color:** White with 70% opacity
- **Hover:** White with 100% opacity
- **Transition:** 200ms ease

### Error State
- **Icon:** error_outline (red)
- **Text:** "LaTeX Error: [raw latex]"
- **Background:** Red with 10% opacity
- **Action:** Show raw LaTeX, allow copy

---

## 🎨 Example Layouts

### Inline Math Example
```
User: What is the Pythagorean theorem?

AI: The Pythagorean theorem states that [x² + y² = r²], 
where x and y are the sides of a right triangle and r 
is the hypotenuse.
```

### Block Math Example
```
User: Show me the quadratic formula.

AI: The quadratic formula is:

[CENTERED, LARGE]
x = (-b ± √(b² - 4ac)) / 2a
[END CENTERED]

This gives the solutions for ax² + bx + c = 0.
```

---

## 🔧 Common LaTeX Expressions

### Algebra
```latex
x^2 + y^2 = r^2              # Pythagorean
x = \frac{-b \pm \sqrt{b^2 - 4ac}}{2a}  # Quadratic
```

### Calculus
```latex
\frac{d}{dx} x^n = nx^{n-1}  # Power rule
\int_a^b f(x) dx              # Definite integral
\lim_{x \to 0} \frac{\sin x}{x} = 1  # Limit
```

### Linear Algebra
```latex
\begin{bmatrix} a & b \\ c & d \end{bmatrix}  # Matrix
\det(A) = ad - bc             # Determinant
```

### Statistics
```latex
\mu = \frac{1}{n} \sum_{i=1}^{n} x_i  # Mean
\sigma^2 = \frac{1}{n} \sum_{i=1}^{n} (x_i - \mu)^2  # Variance
```

### Physics
```latex
E = mc^2                      # Energy
F = ma                        # Force
\nabla \cdot \vec{E} = \frac{\rho}{\epsilon_0}  # Gauss's law
```

---

## 🚀 Implementation Order

1. ✅ **Phase 1:** Install packages (15 min)
2. ✅ **Phase 2:** Create LaTeX service (30 min)
3. ✅ **Phase 3:** Build renderer widget (45 min)
4. ✅ **Phase 4:** Integrate into messages (60 min)
5. ✅ **Phase 5:** Test & polish (30 min)

**Total:** ~180 minutes (3 hours)

---

## ✅ Completion Checklist

### Phase 1: Setup
- [ ] Add `flutter_math_fork` to pubspec.yaml
- [ ] Run `flutter pub get`
- [ ] Verify no conflicts
- [ ] Test basic rendering

### Phase 2: Service
- [ ] Create `LaTeXService` class
- [ ] Implement regex patterns
- [ ] Parse message into segments
- [ ] Extract LaTeX expressions
- [ ] Validate syntax
- [ ] Handle edge cases

### Phase 3: Widget
- [ ] Create `LaTeXRenderer` widget
- [ ] Inline rendering
- [ ] Block rendering
- [ ] Copy button
- [ ] Error fallback
- [ ] Theme integration
- [ ] Styling complete

### Phase 4: Integration
- [ ] Import service & widget
- [ ] Add service instance
- [ ] Update message rendering
- [ ] Add copy action
- [ ] Test in unified screen

### Phase 5: Testing
- [ ] Test 15+ LaTeX expressions
- [ ] Verify inline rendering
- [ ] Verify block rendering
- [ ] Test copy functionality
- [ ] Test error handling
- [ ] Check performance
- [ ] Mobile responsive
- [ ] Theme switching

---

## 🎯 Success Criteria

### Functionality ✅
- LaTeX renders correctly in messages
- Inline and block modes work
- Copy button functional
- Error handling graceful
- Performance smooth

### Code Quality ✅
- Service layer separation
- Widget composition
- Error handling
- Type safety
- Code comments

### User Experience ✅
- Beautiful rendering
- Fast performance
- Clear copy action
- Helpful error messages
- Theme-aware

---

## 📈 Expected Outcome

After Day 1, the AI chat will:
- ✨ Display beautiful mathematical equations
- 📐 Support inline and block LaTeX
- 📋 Allow copying LaTeX source
- 🎨 Match app theme (light/dark)
- ⚡ Perform smoothly with many equations

**Ready to make math beautiful! 🚀**

---

*Created: November 12, 2025*  
*Status: Ready to implement*  
*Next: Phase 1 - Package Setup* ✨
