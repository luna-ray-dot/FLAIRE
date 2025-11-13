# 🤖 AI TUTOR UNIFICATION - Implementation Plan

**Priority:** 🔴 **P0 CRITICAL** - Highest Priority  
**Start Date:** November 11, 2025  
**Duration:** 2-3 weeks  
**Target:** ChatGPT Plus Quality  
**Status:** Ready to Begin

---

## 🎯 Executive Summary

### The Problem
FLAIRE's AI Tutor is the **main value proposition** of the app, but currently suffers from a **fragmented user experience**:
- ❌ 3+ different chat screens with inconsistent UX
- ❌ Unclear navigation between AI features
- ❌ No chat history organization or search
- ❌ Poor model selection experience
- ❌ No conversation export/share functionality
- ❌ Missing LaTeX rendering for math
- ❌ No usage/cost tracking visible to users
- ❌ Zero personalization or learning style adaptation

### The Solution
Create a **unified, world-class AI tutor experience** that:
- ✅ Consolidates all AI features into single, intuitive interface
- ✅ Provides seamless chat history with search
- ✅ Renders LaTeX for math and syntax highlighting for code
- ✅ Offers clear model selection with cost information
- ✅ Tracks usage and displays costs transparently
- ✅ Personalizes responses based on learning style
- ✅ Integrates with study materials and progress
- ✅ Matches ChatGPT Plus quality standards

---

## 📊 Current State Audit

### Existing AI Screens (7 screens)

#### 1. **`ai_tutor_main_screen.dart`** (70 lines)
**Purpose:** Main hub for AI tutor  
**Current State:**
- Simple wrapper screen
- Shows single chat interface
- Has floating journal button
- Removed duplicate tabs/history screens
**Issues:**
- Too simple, no feature access
- No model selection UI
- No conversation management
- No settings visible

#### 2. **`ai_tutor_chat_screen.dart`** (2,294 lines) ⭐ PRIMARY
**Purpose:** Main AI chat interface  
**Current State:**
- Full-featured chat with messages
- Voice input (speech-to-text)
- Text-to-speech output
- File attachment support
- Context selection (subjects, decks, documents)
- Conversation management
- Share functionality
**Issues:**
- No chat history sidebar
- No search functionality
- No LaTeX rendering
- Basic code highlighting
- No model selector visible
- No usage tracking UI
- No export options
- No suggested questions

#### 3. **`ai_tutor_chat_screen_redesigned.dart`** (Empty file)
**Purpose:** Unknown - redesigned version?  
**Current State:** Only whitespace, not in use  
**Action:** Delete this file

#### 4. **`image_analysis_screen.dart`**
**Purpose:** Analyze images with AI  
**Current State:** Separate screen for image analysis  
**Action:** Integrate into main chat as feature

#### 5. **`live_voice_chat_screen.dart`**
**Purpose:** Real-time voice conversation with AI  
**Current State:** Separate screen for voice chat  
**Action:** Integrate into main chat as toggle

#### 6. **`practice_session_screen.dart`**
**Purpose:** AI-guided practice sessions  
**Current State:** Separate screen for practice  
**Action:** Integrate into main chat or keep as separate flow

#### 7. **`problem_solving_screen.dart`**
**Purpose:** Step-by-step problem solving  
**Current State:** Separate screen for problems  
**Action:** Integrate into main chat as mode

---

### Existing AI Services (15+ services) ✅ EXCELLENT

#### Core AI Services
1. **`ai_service.dart`** - Core AI operations
2. **`advanced_ai_service.dart`** - Advanced AI features (extends ChangeNotifier)
3. **`premium_ai_service.dart`** - Premium AI capabilities
4. **`streaming_ai_service.dart`** - Streaming responses

#### Provider Integration
5. **`chatgpt_service.dart`** - ChatGPT API integration
6. **`chatgpt_service_v2.dart`** - ChatGPT V2 implementation
7. **`gemini_service.dart`** - Google Gemini integration
8. **`claude_ai_service.dart`** - Anthropic Claude integration

#### Specialized Services
9. **`contextual_ai_service.dart`** - Context management
10. **`socratic_tutoring_service.dart`** - Socratic method
11. **`tutoring_helpers_service.dart`** - Helper functions
12. **`ai_context_memory_service.dart`** - Context tracking
13. **`ai_content_cache_service.dart`** - Response caching
14. **`ai_file_analysis_service.dart`** - File analysis
15. **`ai_translation_service.dart`** - Translation support

#### Supporting Services
- **`ai_router.dart`** - Model routing logic
- **`ai_scheduler_integration_service.dart`** - Schedule integration
- **`ai_timetable_service.dart`** - Timetable AI

**Assessment:** ✅ Service layer is EXCELLENT - well-structured and comprehensive

---

### Existing Provider
**`ai_tutor_provider.dart`** - State management for AI tutor  
**Assessment:** Likely needs enhancement for new features

---

### Existing Models
**`ai_tutoring.dart`** - Data models for AI tutoring  
**Assessment:** Review and enhance as needed

---

## 🎨 Target UX Design

### Unified Interface Layout

```
┌─────────────────────────────────────────────────────────────────┐
│  AI Assistant                        [⚙️ Settings] [👤 Profile] │
├─────────────────┬───────────────────────────────────────────────┤
│                 │                                               │
│  💬 Chats       │  Chat: "Help with Calculus"                  │
│  ─────────      │  ──────────────────────────────               │
│                 │                                               │
│  [🔍 Search]    │  📋 Context: Calculus 101                    │
│                 │  🤖 Model: GPT-4 Turbo  💰 $0.03/1k tokens   │
│  📁 Recent      │  ─────────────────────────────────────────── │
│  • Calculus     │                                               │
│  • Chemistry    │  [User message]                               │
│  • Physics      │  What is the derivative of x²?                │
│                 │                                               │
│  📅 Yesterday   │  [AI response with LaTeX]                     │
│  • Algebra      │  The derivative of x² is 2x                   │
│  • Biology      │  Explanation: d/dx(x²) = 2x¹ = 2x            │
│                 │                                               │
│  📅 Last Week   │  [Suggested Questions]                        │
│  • History      │  • What about x³?                             │
│  • Literature   │  • Show me the chain rule                     │
│                 │                                               │
│  ───────────    │  ─────────────────────────────────────────── │
│                 │                                               │
│  [➕ New Chat]  │  [Type message...] [📎] [🎤] [➡️]            │
│                 │                                               │
└─────────────────┴───────────────────────────────────────────────┘

Bottom Bar:
[Model Selector ▼] [Voice Mode 🎙️] [Export 📤] [Usage: 1.2K tokens]
```

---

## 📋 Week-by-Week Implementation Plan

### **WEEK 1: Consolidation & Core UX** (Nov 11-17)

#### **Day 1-2: Audit & Design (Nov 11-12)**

**Tasks:**
1. ✅ Complete current state audit (DONE)
2. Review all AI service capabilities
3. Design unified screen layout
4. Create wireframes for key features
5. Plan data migration strategy
6. Define conversation schema

**Deliverables:**
- This implementation plan (DONE)
- Wireframes for unified interface
- Database schema for conversations
- Migration plan document

---

#### **Day 3-4: Screen Consolidation (Nov 13-14)**

**Tasks:**
1. **Create New Unified Screen**
   - File: `lib/screens/ai_tutor/unified_ai_chat_screen.dart`
   - Combine best elements from existing screens
   - Keep `ai_tutor_chat_screen.dart` as reference

2. **Implement Sidebar Navigation**
   ```dart
   Widget _buildSidebar() {
     return Container(
       width: 280,
       child: Column(
         children: [
           _buildSearchBar(),
           _buildConversationList(),
           _buildNewChatButton(),
         ],
       ),
     );
   }
   ```

3. **Conversation List Component**
   ```dart
   Widget _buildConversationList() {
     return Expanded(
       child: ListView(
         children: [
           _buildDateSection('Today'),
           _buildConversationTile(conversation),
           _buildDateSection('Yesterday'),
           // ...
         ],
       ),
     );
   }
   ```

4. **Update Main Hub**
   - Modify `ai_tutor_main_screen.dart` to use new unified screen
   - Remove references to old screens

**Deliverables:**
- New unified screen (base structure)
- Sidebar with conversation list
- Navigation between conversations
- Updated main hub

---

#### **Day 5-6: Chat History & Organization (Nov 15-16)**

**Tasks:**
1. **Firestore Schema for Conversations**
   ```
   users/{userId}/ai_conversations/{conversationId}
   ├─ id: string
   ├─ title: string (auto-generated or user-edited)
   ├─ createdAt: timestamp
   ├─ updatedAt: timestamp
   ├─ messageCount: number
   ├─ context: {type, id, name}
   ├─ model: string (gpt-4, gemini-pro, etc.)
   ├─ tokens: number (total tokens used)
   ├─ cost: number (estimated cost)
   └─ tags: string[] (for organization)
   
   users/{userId}/ai_conversations/{conversationId}/messages/{messageId}
   ├─ id: string
   ├─ role: string (user/assistant/system)
   ├─ content: string
   ├─ timestamp: timestamp
   ├─ model: string (which model generated response)
   ├─ tokens: {prompt, completion, total}
   ├─ attachments: object[] (files, images)
   └─ metadata: object (code blocks, latex, etc.)
   ```

2. **Conversation Service**
   - File: `lib/services/ai_conversation_service.dart`
   ```dart
   class AIConversationService {
     // CRUD operations
     Future<String> createConversation(String userId, {String? title});
     Future<void> updateConversationTitle(String conversationId, String title);
     Future<void> deleteConversation(String conversationId);
     Future<Conversation> getConversation(String conversationId);
     
     // List & Filter
     Future<List<Conversation>> getUserConversations(String userId);
     Stream<List<Conversation>> watchUserConversations(String userId);
     Future<List<Conversation>> searchConversations(String userId, String query);
     
     // Messages
     Future<void> addMessage(String conversationId, ChatMessage message);
     Future<List<ChatMessage>> getMessages(String conversationId, {int limit = 50});
     Stream<List<ChatMessage>> watchMessages(String conversationId);
     
     // Analytics
     Future<Map<String, dynamic>> getConversationStats(String userId);
     Future<double> getTotalCost(String userId);
     Future<int> getTotalTokens(String userId);
   }
   ```

3. **Implement Auto-Title Generation**
   ```dart
   Future<String> _generateConversationTitle(String firstMessage) async {
     // Use AI to generate title from first message
     final title = await _aiService.generateTitle(firstMessage);
     return title ?? 'Untitled Chat';
   }
   ```

4. **Conversation List with Real Data**
   - Connect sidebar to Firestore
   - Display conversations grouped by date
   - Show last message preview
   - Display token/cost info

**Deliverables:**
- Conversation service (full CRUD)
- Firestore schema implemented
- Auto-title generation
- Real-time conversation list
- Working navigation between chats

---

#### **Day 7: Search Functionality (Nov 17)**

**Tasks:**
1. **Search Implementation**
   ```dart
   Future<List<Conversation>> searchConversations(String query) async {
     // Search in conversation titles
     final titleResults = await _firestore
       .collection('users/$userId/ai_conversations')
       .where('title', isGreaterThanOrEqualTo: query)
       .get();
     
     // Search in message content (for displayed conversations only)
     // Full-text search requires Algolia or similar
     
     return results;
   }
   ```

2. **Search UI**
   ```dart
   Widget _buildSearchBar() {
     return TextField(
       controller: _searchController,
       decoration: InputDecoration(
         hintText: 'Search conversations...',
         prefixIcon: Icon(Icons.search),
         suffixIcon: _searchQuery.isNotEmpty
           ? IconButton(
               icon: Icon(Icons.clear),
               onPressed: _clearSearch,
             )
           : null,
       ),
       onChanged: _onSearchChanged,
     );
   }
   ```

3. **Search Results UI**
   - Highlight matching text
   - Show relevant context
   - Quick navigation to message

**Deliverables:**
- Working search functionality
- Search results display
- Highlighted matches
- Quick navigation

---

### **WEEK 2: Advanced Features** (Nov 18-24)

#### **Day 1-2: LaTeX & Code Rendering (Nov 18-19)**

**Tasks:**
1. **Add Dependencies**
   ```yaml
   # pubspec.yaml
   dependencies:
     flutter_math_fork: ^0.7.1  # LaTeX rendering
     flutter_highlight: ^0.7.0   # Code syntax highlighting
     markdown: ^7.1.1            # Markdown support
   ```

2. **LaTeX Rendering Component**
   ```dart
   import 'package:flutter_math_fork/flutter_math.dart';
   
   Widget _renderLatex(String latex) {
     try {
       return Math.tex(
         latex,
         textStyle: TextStyle(fontSize: 16),
       );
     } catch (e) {
       return Text(latex); // Fallback to plain text
     }
   }
   ```

3. **Code Block Component**
   ```dart
   import 'package:flutter_highlight/flutter_highlight.dart';
   import 'package:flutter_highlight/themes/github.dart';
   
   Widget _renderCodeBlock(String code, String language) {
     return Container(
       padding: EdgeInsets.all(12),
       decoration: BoxDecoration(
         color: Colors.grey[900],
         borderRadius: BorderRadius.circular(8),
       ),
       child: Column(
         crossAxisAlignment: CrossAxisAlignment.start,
         children: [
           Row(
             mainAxisAlignment: MainAxisAlignment.spaceBetween,
             children: [
               Text(language, style: TextStyle(color: Colors.grey)),
               IconButton(
                 icon: Icon(Icons.copy, size: 16),
                 onPressed: () => _copyCode(code),
               ),
             ],
           ),
           HighlightView(
             code,
             language: language,
             theme: githubTheme,
             padding: EdgeInsets.all(8),
             textStyle: TextStyle(fontSize: 14),
           ),
         ],
       ),
     );
   }
   ```

4. **Message Parser**
   ```dart
   List<Widget> _parseMessage(String content) {
     final List<Widget> widgets = [];
     
     // Parse LaTeX: $...$$ or \[...\]
     final latexRegex = RegExp(r'\$\$(.+?)\$\$|\\\[(.+?)\\\]');
     
     // Parse code blocks: ```language\ncode\n```
     final codeRegex = RegExp(r'```(\w+)?\n([\s\S]+?)```');
     
     // Split content and render appropriate widgets
     int lastIndex = 0;
     
     for (final match in codeRegex.allMatches(content)) {
       // Add text before code block
       if (match.start > lastIndex) {
         widgets.add(_renderText(content.substring(lastIndex, match.start)));
       }
       
       // Add code block
       final language = match.group(1) ?? 'text';
       final code = match.group(2) ?? '';
       widgets.add(_renderCodeBlock(code, language));
       
       lastIndex = match.end;
     }
     
     // Add remaining text
     if (lastIndex < content.length) {
       widgets.add(_renderText(content.substring(lastIndex)));
     }
     
     return widgets;
   }
   ```

**Deliverables:**
- LaTeX rendering working
- Code syntax highlighting
- Copy code functionality
- Markdown support
- Message parsing system

---

#### **Day 3: Export & Share (Nov 20)**

**Tasks:**
1. **Export Service**
   ```dart
   class ConversationExportService {
     // Export to Markdown
     Future<String> exportToMarkdown(Conversation conversation) async {
       final messages = await _getMessages(conversation.id);
       final buffer = StringBuffer();
       
       buffer.writeln('# ${conversation.title}');
       buffer.writeln('\nDate: ${_formatDate(conversation.createdAt)}');
       buffer.writeln('\n---\n');
       
       for (final message in messages) {
         buffer.writeln('\n### ${message.role == 'user' ? 'You' : 'AI'}');
         buffer.writeln(message.content);
         buffer.writeln();
       }
       
       return buffer.toString();
     }
     
     // Export to PDF
     Future<File> exportToPDF(Conversation conversation) async {
       // Use pdf package to generate PDF
       final pdf = pw.Document();
       // ... PDF generation logic
       return file;
     }
     
     // Export to plain text
     Future<String> exportToText(Conversation conversation) async {
       // Simple text export
       return plainText;
     }
   }
   ```

2. **Export UI**
   ```dart
   void _showExportDialog(Conversation conversation) {
     showDialog(
       context: context,
       builder: (context) => AlertDialog(
         title: Text('Export Conversation'),
         content: Column(
           mainAxisSize: MainAxisSize.min,
           children: [
             ListTile(
               leading: Icon(Icons.description),
               title: Text('Markdown (.md)'),
               onTap: () => _exportAs(conversation, 'markdown'),
             ),
             ListTile(
               leading: Icon(Icons.picture_as_pdf),
               title: Text('PDF Document'),
               onTap: () => _exportAs(conversation, 'pdf'),
             ),
             ListTile(
               leading: Icon(Icons.text_snippet),
               title: Text('Plain Text (.txt)'),
               onTap: () => _exportAs(conversation, 'text'),
             ),
           ],
         ),
       ),
     );
   }
   ```

3. **Share Functionality**
   ```dart
   Future<void> _shareConversation(Conversation conversation) async {
     final markdown = await _exportService.exportToMarkdown(conversation);
     final file = await _saveToTempFile(markdown, '${conversation.title}.md');
     
     await Share.shareXFiles(
       [XFile(file.path)],
       subject: conversation.title,
       text: 'Shared from FLAIRE AI Assistant',
     );
   }
   ```

**Deliverables:**
- Export to Markdown/PDF/Text
- Share functionality
- Save to device storage
- Export dialog UI

---

#### **Day 4: Model Selection UI (Nov 21)**

**Tasks:**
1. **Model Selector Component**
   ```dart
   class ModelSelectorWidget extends StatelessWidget {
     final String currentModel;
     final Function(String) onModelChanged;
     
     @override
     Widget build(BuildContext context) {
       return PopupMenuButton<String>(
         initialValue: currentModel,
         onSelected: onModelChanged,
         child: Container(
           padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
           decoration: BoxDecoration(
             color: Colors.blue.withOpacity(0.1),
             borderRadius: BorderRadius.circular(20),
           ),
           child: Row(
             mainAxisSize: MainAxisSize.min,
             children: [
               _getModelIcon(currentModel),
               SizedBox(width: 8),
               Text(_getModelName(currentModel)),
               Icon(Icons.arrow_drop_down, size: 20),
             ],
           ),
         ),
         itemBuilder: (context) => [
           _buildModelOption('gpt-4-turbo', 'GPT-4 Turbo', 
             'Most capable, best for complex tasks', '\$0.01/1k tokens'),
           _buildModelOption('gpt-4', 'GPT-4', 
             'Very capable, slower', '\$0.03/1k tokens'),
           _buildModelOption('gpt-3.5-turbo', 'GPT-3.5 Turbo', 
             'Fast and efficient', '\$0.001/1k tokens'),
           _buildModelOption('gemini-pro', 'Gemini Pro', 
             'Google\'s latest model', '\$0.002/1k tokens'),
           _buildModelOption('claude-3', 'Claude 3', 
             'Excellent for analysis', '\$0.015/1k tokens'),
         ],
       );
     }
     
     PopupMenuItem<String> _buildModelOption(
       String id, String name, String description, String cost) {
       return PopupMenuItem(
         value: id,
         child: Column(
           crossAxisAlignment: CrossAxisAlignment.start,
           children: [
             Text(name, style: TextStyle(fontWeight: FontWeight.bold)),
             Text(description, style: TextStyle(fontSize: 12, color: Colors.grey)),
             Text(cost, style: TextStyle(fontSize: 11, color: Colors.blue)),
           ],
         ),
       );
     }
   }
   ```

2. **Model Configuration**
   ```dart
   class AIModelConfig {
     final String id;
     final String name;
     final String description;
     final double costPer1kTokens;
     final List<String> capabilities;
     final int maxTokens;
     
     static final List<AIModelConfig> availableModels = [
       AIModelConfig(
         id: 'gpt-4-turbo',
         name: 'GPT-4 Turbo',
         description: 'Most capable model for complex tasks',
         costPer1kTokens: 0.01,
         capabilities: ['chat', 'code', 'analysis', 'vision'],
         maxTokens: 128000,
       ),
       // ... other models
     ];
   }
   ```

**Deliverables:**
- Model selector dropdown
- Model information display
- Cost information per model
- Model capability descriptions
- Per-conversation model persistence

---

#### **Day 5: Premium Features Integration (Nov 22)**

**Tasks:**
1. **Gmail Integration** (Already implemented - just integrate into UI)
   ```dart
   // Use existing GmailService from lib/services/gmail_service.dart
   class GmailIntegration {
     final GmailService _gmailService = GmailService();
     
     Future<void> sendEmail({
       required String to,
       required String subject,
       required String body,
     }) async {
       final initialized = await _gmailService.initialize();
       if (!initialized) {
         throw Exception('Gmail authentication failed');
       }
       
       await _gmailService.sendEmail(
         to: to,
         subject: subject,
         body: body,
       );
     }
     
     Future<List<GmailMessage>> getInbox() async {
       return await _gmailService.getInboxMessages(maxResults: 20);
     }
   }
   ```

2. **Image Generation** (Already implemented - integrate into chat)
   ```dart
   // Use existing GeminiService from lib/services/gemini_service.dart
   Future<void> generateImage(String prompt) async {
     final geminiService = GeminiService();
     
     final result = await geminiService.generateImage(
       prompt: prompt,
       aspectRatio: ImageAspectRatio.square,
       numberOfImages: 1,
     );
     
     if (result.isSuccess) {
       // Display generated image in chat
       final imageData = result.data!.images.first.base64Data;
       _displayGeneratedImage(imageData);
       
       // Send notification
       await NotificationService.notifyImageGenerated(imagePath);
     }
   }
   ```

3. **Video Generation** (Already implemented - integrate into chat)
   ```dart
   // Use existing GeminiService with Veo 2 model
   Future<void> generateVideo(String prompt) async {
     final geminiService = GeminiService();
     
     // Show progress indicator
     _showProgressDialog('Generating video... This may take 2-5 minutes');
     
     final result = await geminiService.generateVideo(
       prompt: prompt,
       durationSeconds: 5,
       aspectRatio: VideoAspectRatio.landscape,
       onProgress: (progress) {
         _updateProgress(progress);
       },
     );
     
     if (result.isSuccess) {
       // Save video and display in chat
       final videoPath = await _saveVideo(result.data!.videoData);
       _displayGeneratedVideo(videoPath);
       
       // Send notification
       await NotificationService.notifyVideoGenerated(videoPath);
     }
   }
   ```

4. **Quick Action Buttons**
   ```dart
   Widget _buildQuickActions() {
     return Wrap(
       spacing: 8,
       children: [
         ActionChip(
           avatar: Icon(Icons.image, size: 16),
           label: Text('Generate Image'),
           onPressed: _showImagePromptDialog,
         ),
         ActionChip(
           avatar: Icon(Icons.videocam, size: 16),
           label: Text('Generate Video'),
           onPressed: _showVideoPromptDialog,
         ),
         ActionChip(
           avatar: Icon(Icons.email, size: 16),
           label: Text('Send Email'),
           onPressed: _showGmailDialog,
         ),
       ],
     );
   }
   ```

**Deliverables:**
- Gmail integration with send/read capabilities
- Image generation with Imagen 3 (displays in chat)
- Video generation with Veo 2 (background processing)
- Quick action buttons for premium features
- Progress indicators for long-running tasks
- Generated media displayed inline in chat

---

#### **Day 6: Personalization (Nov 23)**

**Tasks:**
1. **Learning Profile Service**
   ```dart
   class LearningProfileService {
     Future<LearningProfile> getUserProfile(String userId) async {
       final doc = await _firestore
         .collection('users')
         .doc(userId)
         .collection('learning_profile')
         .doc('profile')
         .get();
       
       return LearningProfile.fromMap(doc.data() ?? {});
     }
     
     Future<void> updateLearningStyle(String userId, LearningStyle style) async {
       await _firestore
         .collection('users')
         .doc(userId)
         .collection('learning_profile')
         .doc('profile')
         .set({'learning_style': style.name}, SetOptions(merge: true));
     }
     
     Future<void> trackPreferences(String userId, Map<String, dynamic> preferences) async {
       // Track user preferences based on interactions
       // - Preferred response length
       // - Preferred explanation style
       // - Subject interests
       // - Difficulty level
     }
   }
   ```

2. **Learning Style Selection**
   ```dart
   enum LearningStyle {
     visual,      // Prefers diagrams, charts, visual aids
     auditory,    // Prefers verbal explanations
     reading,     // Prefers text-based explanations
     kinesthetic, // Prefers examples and practice
     balanced,    // Mix of all styles
   }
   
   class LearningStyleSelector extends StatelessWidget {
     @override
     Widget build(BuildContext context) {
       return Column(
         children: [
           Text('How do you learn best?'),
           RadioListTile(
             title: Text('Visual (diagrams & charts)'),
             value: LearningStyle.visual,
             // ...
           ),
           // ... other options
         ],
       );
     }
   }
   ```

3. **Adaptive AI Prompts**
   ```dart
   class AdaptivePromptBuilder {
     String buildSystemPrompt(LearningProfile profile) {
       final basePrompt = 'You are a helpful AI tutor...';
       
       switch (profile.learningStyle) {
         case LearningStyle.visual:
           return '$basePrompt Use visual descriptions, suggest diagrams, '
                  'and provide step-by-step visual breakdowns.';
         case LearningStyle.auditory:
           return '$basePrompt Provide clear verbal explanations, '
                  'use analogies, and explain concepts as if speaking aloud.';
         case LearningStyle.reading:
           return '$basePrompt Provide detailed written explanations, '
                  'use bullet points, and include references for further reading.';
         case LearningStyle.kinesthetic:
           return '$basePrompt Provide hands-on examples, practice problems, '
                  'and step-by-step exercises.';
         default:
           return '$basePrompt Use a balanced mix of explanations.';
       }
     }
   }
   ```

**Deliverables:**
- Learning profile service
- Learning style selection UI
- Adaptive prompt generation
- Preference tracking
- Personalized responses

---

#### **Day 7: Analytics Dashboard (Nov 24)**

**Tasks:**
1. **Analytics Service**
   ```dart
   class AIAnalyticsService {
     Future<Map<String, dynamic>> getConversationAnalytics(String userId) async {
       // Analyze conversations for insights
       return {
         'total_conversations': count,
         'topics_covered': topics,
         'learning_progress': progress,
         'weak_areas': weakAreas,
         'strong_areas': strongAreas,
         'study_time': duration,
       };
     }
     
     Future<List<String>> getTopTopics(String userId) async {
       // Extract most discussed topics
     }
     
     Future<Map<String, int>> getSubjectBreakdown(String userId) async {
       // Breakdown by subject
     }
   }
   ```

2. **Analytics Dashboard UI**
   ```dart
   class AIAnalyticsDashboard extends StatelessWidget {
     @override
     Widget build(BuildContext context) {
       return SingleChildScrollView(
         padding: EdgeInsets.all(16),
         child: Column(
           children: [
             _buildUsageCard(),
             _buildTopicsCard(),
             _buildProgressCard(),
             _buildRecommendationsCard(),
           ],
         ),
       );
     }
     
     Widget _buildUsageCard() {
       return Card(
         child: Padding(
           padding: EdgeInsets.all(16),
           child: Column(
             crossAxisAlignment: CrossAxisAlignment.start,
             children: [
               Text('AI Usage', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
               SizedBox(height: 16),
               Row(
                 mainAxisAlignment: MainAxisAlignment.spaceAround,
                 children: [
                   _buildStatColumn('Conversations', '${stats.conversationCount}'),
                   _buildStatColumn('Messages', '${stats.messageCount}'),
                   _buildStatColumn('Study Time', '${stats.studyTime}h'),
                 ],
               ),
             ],
           ),
         ),
       );
     }
   }
   ```

**Deliverables:**
- Analytics service
- Dashboard UI
- Topic analysis
- Progress tracking
- Learning recommendations
- Study time tracking

---

## ✅ Implementation Checklist

### Week 1: Consolidation & Core UX
- [ ] Complete current state audit
- [ ] Design unified interface
- [ ] Create unified chat screen
- [ ] Implement sidebar navigation
- [ ] Build conversation list
- [ ] Set up Firestore schema
- [ ] Create conversation service
- [ ] Implement auto-title generation
- [ ] Add search functionality
- [ ] Update main hub

### Week 2: Advanced Features
- [ ] Add LaTeX rendering
- [ ] Implement code highlighting
- [ ] Create message parser
- [ ] Add export functionality (MD/PDF/Text)
- [ ] Implement share feature
- [ ] Build model selector UI
- [ ] Add model information display
- [ ] Implement usage tracking
- [ ] Create usage display widget
- [ ] Build learning profile service
- [ ] Add learning style selection
- [ ] Implement adaptive prompts
- [ ] Create analytics service
- [ ] Build analytics dashboard

### Week 3: Polish & Testing (Nov 25 - Dec 1)
- [ ] Comprehensive testing
- [ ] Bug fixes
- [ ] Performance optimization
- [ ] UI polish
- [ ] Documentation
- [ ] User testing
- [ ] Final adjustments

---

## 🎯 Success Metrics

### User Experience
- ✅ **Single Unified Interface:** All AI features in one place
- ✅ **Search Speed:** < 1 second for conversation search
- ✅ **Model Selection:** < 5 seconds to understand and select model
- ✅ **Export Time:** < 3 seconds to export conversation
- ✅ **LaTeX Rendering:** Perfect rendering of all math expressions
- ✅ **Code Highlighting:** Syntax highlighting for 20+ languages

### Technical Performance
- ✅ **Page Load:** < 2 seconds initial load
- ✅ **Message Send:** < 1 second for message to appear
- ✅ **Conversation Switch:** < 500ms to switch conversations
- ✅ **Search Results:** < 1 second for search results
- ✅ **Zero Errors:** 0 runtime errors in production

### User Satisfaction
- ✅ **NPS Score:** > 50 (Net Promoter Score)
- ✅ **User Rating:** > 4.5/5 stars
- ✅ **Retention:** > 80% week-over-week retention
- ✅ **Engagement:** > 10 messages per session average
- ✅ **Feature Discovery:** > 70% users discover and use advanced features

---

## 🚀 Next Steps

**Ready to begin implementation!**

1. **Today (Nov 11):** Start Day 1-2 tasks (audit & design)
2. **This Week:** Complete Week 1 (Consolidation & Core UX)
3. **Next Week:** Complete Week 2 (Advanced Features)
4. **Week 3:** Polish, testing, and launch

**Let's build the world's best AI tutor experience! 🎉**
