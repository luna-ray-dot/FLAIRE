# 🔄 Claude → OpenAI Migration Plan
**Date:** January 25, 2026  
**Strategy:** Keep all file names unchanged, replace API implementation internally

---

## 📋 **Migration Overview**

### **What We're Doing:**
✅ **Keep all file names** with "claude" in them (no renaming)  
✅ **Switch from Anthropic Claude API** to **OpenAI API**  
✅ **Use GPT-4o/GPT-4o-mini** instead of Claude models  
✅ **Update request/response formats** to match OpenAI  
✅ **Preserve all existing functionality** and interfaces  

### **Why Keep File Names:**
- **No breaking changes** - All imports remain valid
- **Backward compatibility** - Existing code continues to work
- **Faster migration** - No need to refactor all references
- **Clear documentation** - Comments explain the actual API used

---

## 📁 **Files to Modify**

### **1. Primary Service Files:**

#### **✅ COMPLETED: `lib/services/claude_ai_service.dart` (466 lines)**
- **Purpose:** Question generation from documents
- **Changes:**
  - ✅ API endpoint: Anthropic → OpenAI `/chat/completions`
  - ✅ Model: `claude-sonnet-4-20250514` → `gpt-4o`
  - ✅ Request format: Claude messages → OpenAI chat format
  - ✅ Response parsing: `response['content'][0]['text']` → `response['choices'][0]['message']['content']`
  - ✅ Added `response_format: json_object` for structured output
  - ✅ Cost tracking: Updated to GPT-4o pricing ($2.50/$10.00 per 1M tokens)
  - ✅ Headers: `x-api-key` → `Authorization: Bearer`
  - ✅ Usage tracking: `input_tokens/output_tokens` → `prompt_tokens/completion_tokens`

---

#### **🔄 IN PROGRESS: `lib/services/ai/claude_service.dart` (2,557 lines)**
- **Purpose:** Main AI service for:
  - Chat conversations with streaming
  - Document analysis & course generation
  - Exam question generation
  - Daily lesson planning
  - Timetable generation
  
- **Key Methods to Update:**
  - `chatWithStreaming()` - Convert to OpenAI streaming format
  - `analyzeDocument()` - Update prompt format
  - `generateExamQuestions()` - Use GPT-4o
  - `generateDailyLessonPlan()` - Update API calls
  - `generateTimetable()` - Convert to OpenAI format
  
- **API Changes Needed:**
  ```dart
  // OLD (Claude)
  POST https://api.anthropic.com/v1/messages
  Headers: {
    'x-api-key': AIConfig.claudeAPIKey,
    'anthropic-version': '2023-06-01'
  }
  Body: {
    'model': 'claude-sonnet-4-20250514',
    'system': systemPrompt,
    'messages': [...]
  }
  
  // NEW (OpenAI)
  POST https://api.openai.com/v1/chat/completions
  Headers: {
    'Authorization': 'Bearer ${AIConfig.openAIKey}'
  }
  Body: {
    'model': 'gpt-4o',
    'messages': [
      {'role': 'system', 'content': systemPrompt},
      {'role': 'user', 'content': userMessage}
    ]
  }
  ```

---

#### **🔄 TODO: `lib/services/ai/cached_claude_service.dart` (584 lines)**
- **Purpose:** Caching layer for Claude API calls
- **Changes:**
  - Update API endpoints to OpenAI
  - Maintain cache key structure
  - Update cost calculations

---

#### **🔄 TODO: `lib/services/ai/claude_backend.dart` (178 lines)**
- **Purpose:** Backend abstraction for Claude API
- **Changes:**
  - Implement OpenAI API calls
  - Update response parsing
  - Maintain interface compatibility

---

### **2. Configuration Files:**

#### **✅ `lib/config/ai_config.dart`**
- **Already Has OpenAI Config:**
  ```dart
  static String get openAIKey => dotenv.env['OPENAI_API_KEY'] ?? '';
  static const String openAIModel = 'gpt-4o';
  static const String openAIBaseUrl = 'https://api.openai.com/v1';
  ```
- **No changes needed** - Already configured!

---

### **3. Environment Files:**

#### **📝 `.env` / `.env.development` / `.env.production`**
- **Ensure OpenAI API key is set:**
  ```bash
  OPENAI_API_KEY=sk-proj-xxxxxxxxxxxxxxxxxxxxx
  ```
- **Claude key can be removed** (or kept for reference)

---

## 🔧 **Technical Changes Required**

### **1. API Request Format**

#### **Claude (OLD):**
```dart
final response = await http.post(
  Uri.parse('${AIConfig.claudeBaseUrl}/messages'),
  headers: {
    'Content-Type': 'application/json',
    'x-api-key': AIConfig.claudeAPIKey,
    'anthropic-version': '2023-06-01',
  },
  body: jsonEncode({
    'model': 'claude-sonnet-4-20250514',
    'max_tokens': 4096,
    'system': systemPrompt,
    'messages': [
      {'role': 'user', 'content': userMessage}
    ],
  }),
);
```

#### **OpenAI (NEW):**
```dart
final response = await http.post(
  Uri.parse('${AIConfig.openAIBaseUrl}/chat/completions'),
  headers: {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer ${AIConfig.openAIKey}',
  },
  body: jsonEncode({
    'model': AIConfig.openAIModel, // 'gpt-4o'
    'max_tokens': 4096,
    'temperature': 0.7,
    'messages': [
      {'role': 'system', 'content': systemPrompt},
      {'role': 'user', 'content': userMessage}
    ],
  }),
);
```

---

### **2. Response Parsing**

#### **Claude (OLD):**
```dart
final content = response['content'][0]['text'];
final inputTokens = response['usage']['input_tokens'];
final outputTokens = response['usage']['output_tokens'];
```

#### **OpenAI (NEW):**
```dart
final content = response['choices'][0]['message']['content'];
final inputTokens = response['usage']['prompt_tokens'];
final outputTokens = response['usage']['completion_tokens'];
```

---

### **3. Streaming Format**

#### **Claude (OLD):**
```dart
Stream<String> chatWithStreaming() async* {
  // Server-Sent Events (SSE)
  // event: message_start
  // event: content_block_delta
  // data: {"delta": {"text": "..."}}
}
```

#### **OpenAI (NEW):**
```dart
Stream<String> chatWithStreaming() async* {
  // Server-Sent Events (SSE)
  // data: {"choices": [{"delta": {"content": "..."}}]}
}
```

---

### **4. Cost Tracking**

#### **Claude Sonnet 4.5 Pricing:**
- Input: $3.00 per 1M tokens
- Output: $15.00 per 1M tokens

#### **GPT-4o Pricing:**
- Input: $2.50 per 1M tokens
- Output: $10.00 per 1M tokens

**💰 OpenAI is cheaper!**

---

## 📝 **Migration Checklist**

### **Phase 1: Core Service (COMPLETED ✅)**
- [x] `lib/services/claude_ai_service.dart`
  - [x] Update API endpoint to OpenAI
  - [x] Change model to GPT-4o
  - [x] Update request format
  - [x] Update response parsing
  - [x] Update cost calculations
  - [x] Update logging messages

---

### **Phase 2: Main Service (IN PROGRESS 🔄)**
- [ ] `lib/services/ai/claude_service.dart`
  - [ ] Update all API calls to OpenAI
  - [ ] Convert streaming format
  - [ ] Update response parsing
  - [ ] Test chat functionality
  - [ ] Test document analysis
  - [ ] Test question generation

---

### **Phase 3: Backend & Cache (TODO 📋)**
- [ ] `lib/services/ai/claude_backend.dart`
  - [ ] Implement OpenAI backend
  - [ ] Update interface
  
- [ ] `lib/services/ai/cached_claude_service.dart`
  - [ ] Update API calls
  - [ ] Maintain cache compatibility

---

### **Phase 4: Testing & Validation (TODO 📋)**
- [ ] Test question generation from documents
- [ ] Test chat conversations
- [ ] Test streaming responses
- [ ] Verify cost tracking
- [ ] Check error handling
- [ ] Validate JSON parsing

---

## 🎯 **Next Steps**

1. **Continue with `lib/services/ai/claude_service.dart`** (2,557 lines)
   - This is the main AI service used throughout the app
   - Most critical for functionality
   
2. **Update backend abstractions**
   - `claude_backend.dart`
   - `cached_claude_service.dart`
   
3. **Test everything thoroughly**
   - Upload a test document
   - Generate questions
   - Test chat functionality
   
4. **Update documentation**
   - Add comments explaining OpenAI usage
   - Update API key setup instructions

---

## ⚠️ **Important Notes**

### **File Names Stay the Same:**
```
✅ lib/services/claude_ai_service.dart (keep name)
✅ lib/services/ai/claude_service.dart (keep name)
✅ lib/services/ai/claude_backend.dart (keep name)
✅ lib/services/ai/cached_claude_service.dart (keep name)
```

### **But Code Uses OpenAI:**
```dart
// File: claude_ai_service.dart
// Note: Uses OpenAI API internally for compatibility
```

### **API Key Required:**
```bash
# Add to .env
OPENAI_API_KEY=sk-proj-xxxxxxxxxxxxxxxxxxxxx
```

---

## 📊 **Progress Summary**

| File | Lines | Status | Priority |
|------|-------|--------|----------|
| `claude_ai_service.dart` | 466 | ✅ DONE | HIGH |
| `claude_service.dart` | 2,557 | 🔄 IN PROGRESS | HIGH |
| `claude_backend.dart` | 178 | 📋 TODO | MEDIUM |
| `cached_claude_service.dart` | 584 | 📋 TODO | MEDIUM |

**Total Lines to Update:** ~3,785 lines

---

## 🚀 **Ready to Continue?**

Next file to update: **`lib/services/ai/claude_service.dart`** (2,557 lines)

This is the main AI service used throughout the app. Let me know when you're ready to proceed!
