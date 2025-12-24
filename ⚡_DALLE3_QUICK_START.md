# ⚡ DALL-E 3 Quick Start Guide

## 🚀 Immediate Setup (60 seconds)

### 1. Add OpenAI API Key

```bash
# Edit .env.development file
echo "OPENAI_API_KEY=sk-proj-YOUR_KEY_HERE" >> .env.development
```

**Get your API key**: https://platform.openai.com/api-keys

### 2. Restart App (Required!)

```bash
flutter clean
flutter pub get
flutter run
```

**⚠️ Hot reload will NOT work** - You must do a full restart to load the new .env variable.

---

## 🎨 How to Use Subject-Aware Image Generation

### Example 1: Biology Image

```dart
final imagePath = await ImageGenerationService().generateImage(
  prompt: 'Cross-section of a mitochondria showing cristae and matrix',
  subject: 'biology',  // ✨ Applies biology-specific styling
  width: 1024,
  height: 1024,
  quality: 'standard',
);
```

**What happens:**
- Prompt is automatically enhanced with: "Clean medical textbook illustration, vector style, accurate anatomical details"
- White background enforced
- No photorealism
- Crisp outlines optimized for mobile
- Exam-appropriate style

### Example 2: Chemistry Image

```dart
final imagePath = await ImageGenerationService().generateImage(
  prompt: 'Molecular structure of glucose with all carbon atoms numbered',
  subject: 'chemistry',  // ✨ Applies chemistry-specific styling
  width: 1024,
  height: 1024,
  quality: 'hd',  // High quality for detailed molecular structures
);
```

**What happens:**
- Prompt enhanced with: "Scientific diagram style, molecular structures, clear bonds and atoms"
- Neutral background
- High contrast for bond visibility
- Clear labels

### Example 3: Physics Image

```dart
final imagePath = await ImageGenerationService().generateImage(
  prompt: 'Free body diagram of a block on an inclined plane with forces labeled',
  subject: 'physics',
  width: 1792,  // Landscape format
  height: 1024,
  quality: 'standard',
);
```

**What happens:**
- Prompt enhanced with: "Technical diagram with precise geometry, clear force vectors and measurements"
- Clean lines and arrows
- Accurate geometry
- Educational clarity

---

## 📐 Supported Sizes

DALL-E 3 supports **3 aspect ratios**:

| Aspect Ratio | Dimensions | Best For |
|--------------|------------|----------|
| **Square** | 1024×1024 | General diagrams, molecules, concepts |
| **Landscape** | 1792×1024 | Timelines, wide diagrams, maps |
| **Portrait** | 1024×1792 | Tall structures, vertical processes |

**The system automatically maps your requested dimensions to the closest DALL-E 3 size!**

---

## 🎯 All 7 Subject Profiles

| Subject | When to Use | Style Applied |
|---------|-------------|---------------|
| **biology** | Anatomy, cells, organisms | Medical textbook, vector style, anatomical accuracy |
| **chemistry** | Molecules, reactions, lab equipment | Scientific diagrams, clear bonds/atoms |
| **physics** | Forces, motion, circuits | Technical diagrams, vectors, measurements |
| **geography** | Maps, landforms, climate | Clean map style, terrain features |
| **mathematics** | Graphs, shapes, equations | Geometric precision, coordinate systems |
| **history** | Historical events, artifacts | Historical accuracy, period details |
| **default** | General educational content | Clean illustration, professional |

---

## 💎 Quality Options

```dart
quality: 'standard'  // Fast, $0.04 per image
quality: 'hd'        // Slower, $0.08 per image, more detail
```

**When to use HD:**
- Print materials
- Detailed molecular structures
- Complex diagrams with many labels
- High-resolution mobile displays

**When to use Standard:**
- Quick learning content
- Digital-only materials
- Simple concepts
- Cost-sensitive applications

---

## 🔧 Integration Examples

### Via GeminiService

```dart
final result = await GeminiService().generateImage(
  prompt: 'Diagram of photosynthesis process with labels',
  aspectRatio: ImageAspectRatio.landscape,
  subject: 'biology',  // ✨ NEW parameter
);
```

### Via PremiumAIService

```dart
final imagePath = await PremiumAIService().generateImage(
  'Water cycle diagram showing evaporation, condensation, precipitation',
  subject: 'geography',
  quality: 'hd',
);
```

### Via AIProxyService

```dart
final response = await AIProxyService().generateImage(
  prompt: 'Double helix DNA structure with base pairs visible',
  aspectRatio: '1:1',
  subject: 'biology',
  quality: 'standard',
);
```

---

## 🐛 Quick Troubleshooting

### Error: "OpenAI API key not configured"

```bash
# 1. Check .env file exists
cat .env.development

# 2. Verify key is set
grep OPENAI_API_KEY .env.development

# 3. Do FULL RESTART (not hot reload)
flutter clean && flutter pub get && flutter run
```

### Error: "Rate limit exceeded"

**Solution**: Wait 60 seconds. DALL-E 3 free tier = 5 images/minute.

### Error: "Content policy violation"

**Solution**: Rephrase prompt with more educational context:
- ❌ "person being dissected"
- ✅ "anatomical diagram of human body systems"

### Image Not Appearing

```dart
// Check if path is valid
print('Image path: $imagePath');
final exists = await File(imagePath!).exists();
print('File exists: $exists');
```

---

## 📊 Cost Tracking

```dart
// Track costs in your app
final costPerImage = quality == 'hd' ? 0.08 : 0.04;
final totalCost = numberOfImagesGenerated * costPerImage;

print('Total DALL-E 3 cost: \$$totalCost');
```

---

## 🎓 Best Practices

### ✅ DO

- Use `subject` parameter for educational content
- Provide clear, specific prompts
- Let the system enhance prompts automatically
- Use standard quality for most cases
- Cache generated images to reduce costs

### ❌ DON'T

- Don't add "photorealistic" to prompts (blocked automatically)
- Don't request explicit medical imagery (use anatomical diagrams)
- Don't bypass subject parameter (you'll lose optimization)
- Don't use HD for simple concepts (wastes money)
- Don't generate images in tight loops (rate limits)

---

## 🧪 Test Command

Run this to verify everything works:

```dart
// In your app's debug console or test file
final testPath = await ImageGenerationService().generateImage(
  prompt: 'Simple diagram of a plant cell with nucleus, chloroplasts, and cell wall labeled',
  subject: 'biology',
  width: 1024,
  height: 1024,
  quality: 'standard',
);

print('✅ Test image generated: $testPath');
```

---

## 📚 Advanced Usage

### Custom Prompt Enhancement

```dart
// The system does this automatically:
// Your prompt: "mitochondria"
// Enhanced: "Clean medical textbook illustration of mitochondria, vector style, 
//            accurate anatomical details, white background, crisp outlines,
//            exam-appropriate, no photorealism, mobile-optimized"
```

### Override Subject (Advanced)

```dart
// Use 'default' to skip subject-specific styling
final imagePath = await ImageGenerationService().generateImage(
  prompt: 'Creative abstract art for motivation poster',
  subject: 'default',  // Generic educational style
  quality: 'hd',
);
```

---

## 🎉 You're Ready!

Your app now has **state-of-the-art educational image generation** with:

✅ Subject-aware styling (7 subjects)  
✅ Automatic prompt optimization  
✅ Educational constraints (exam-appropriate)  
✅ Mobile-optimized output  
✅ Consistent, high-quality results  

**Happy generating!** 🚀

---

**Need help?** Check `✅_DALLE3_MIGRATION_COMPLETE.md` for detailed technical documentation.
