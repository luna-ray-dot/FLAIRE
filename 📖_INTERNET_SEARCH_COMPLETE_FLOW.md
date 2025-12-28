# 🌐 Internet Search Feature - Complete Flow & Routing

**Status:** ✅ Fully Connected & Production Ready  
**Last Updated:** December 25, 2025

---

## 🎯 Overview

The AI Tutor's internet search feature provides **ChatGPT-like web browsing** with real-time search, citation, and source viewing capabilities. Every UI component is fully connected to working backend services.

---

## 🔄 Complete Request Flow

### **User Journey**
```
1. User types: "search the web for quantum computing"
   ↓
2. AI Tutor detects search intent
   ↓
3. Backend performs web search + extraction + synthesis
   ↓
4. Response with inline citations [1], [2], etc.
   ↓
5. User clicks citation → scrolls to source
   ↓
6. User taps source link → opens in-app WebView reader
```

---

## 🏗️ Architecture Diagram

```
┌─────────────────────────────────────────────────────────────────┐
│                      FLUTTER CLIENT (Dart)                       │
├─────────────────────────────────────────────────────────────────┤
│                                                                   │
│  ┌────────────────────────────────────────────────────────┐    │
│  │  lib/screens/ai_tutor/unified_ai_chat_screen.dart      │    │
│  │  • Detects search triggers                             │    │
│  │  • Calls _performWebSearch()                           │    │
│  │  • Shows loading state                                 │    │
│  │  • Routes responses to WebAnswerMessageWidget          │    │
│  └─────────────────────┬──────────────────────────────────┘    │
│                        │                                         │
│                        ↓                                         │
│  ┌────────────────────────────────────────────────────────┐    │
│  │  lib/services/browse_backend_service.dart              │    │
│  │  • answer() - Full search + synthesis                  │    │
│  │  • fetch() - Get page excerpt                          │    │
│  │  • Caches responses in-memory                          │    │
│  │  • Handles rate limit errors (429)                     │    │
│  └─────────────────────┬──────────────────────────────────┘    │
│                        │                                         │
│                        │ POST /browse/answer                    │
│                        │ Authorization: Bearer {Firebase Token} │
│                        │                                         │
└────────────────────────┼─────────────────────────────────────────┘
                         │
                    HTTPS (Secure)
                         │
┌────────────────────────┼─────────────────────────────────────────┐
│                        ↓                                          │
│              FIREBASE FUNCTIONS (Node.js)                         │
├─────────────────────────────────────────────────────────────────┤
│                                                                   │
│  ┌────────────────────────────────────────────────────────┐    │
│  │  functions/src/browse/browseRouter.ts                  │    │
│  │  Express Router mounted at /api/browse/                │    │
│  │                                                         │    │
│  │  Endpoints:                                            │    │
│  │  • GET/POST /fetch - Extract single page              │    │
│  │  • POST /answer - Full search + synthesis             │    │
│  │  • GET /search - Raw search results                   │    │
│  │  • GET /health - Health check                         │    │
│  └─────────────────────┬──────────────────────────────────┘    │
│                        │                                         │
│                        ↓                                         │
│  ┌────────────────────────────────────────────────────────┐    │
│  │  Security & Rate Limiting                              │    │
│  │  • verifyFirebaseIdToken() - Auth                      │    │
│  │  • checkRateLimit() - Per-user limits                  │    │
│  │    - browse/answer: 12 req/min                         │    │
│  │    - browse/fetch: 20 req/min                          │    │
│  │    - browse/search: 30 req/min                         │    │
│  └─────────────────────┬──────────────────────────────────┘    │
│                        │                                         │
│                        ↓                                         │
│  ┌────────────────────────────────────────────────────────┐    │
│  │  Search & Extract Pipeline                             │    │
│  │                                                         │    │
│  │  1. Brave Search API                                   │    │
│  │     ↓                                                   │    │
│  │  2. fetchAndExtract() - SSRF-safe                      │    │
│  │     • DNS resolution check                             │    │
│  │     • Mozilla Readability                              │    │
│  │     ↓                                                   │    │
│  │  3. OpenAI Synthesis (GPT-5 mini)                      │    │
│  │     • Generates answer with [n] citations              │    │
│  │     • Model: BROWSE_SYNTHESIS_MODEL = 'gpt-5-mini'     │    │
│  └────────────────────────────────────────────────────────┘    │
│                                                                   │
└───────────────────────────────────────────────────────────────────┘
                         ↓
┌─────────────────────────────────────────────────────────────────┐
│                    RESPONSE TO CLIENT                            │
├─────────────────────────────────────────────────────────────────┤
│                                                                   │
│  JSON Response:                                                  │
│  {                                                               │
│    "answer": "Quantum computing uses...[1] and...[2]",          │
│    "sources": [                                                  │
│      {                                                           │
│        "id": 1,                                                  │
│        "url": "https://example.com/quantum",                     │
│        "title": "Quantum Computing Explained",                   │
│        "excerpt": "..."                                          │
│      }                                                           │
│    ],                                                            │
│    "rateLimitRemaining": 11                                      │
│  }                                                               │
│                                                                   │
└─────────────────────────────────────────────────────────────────┘
                         ↓
┌─────────────────────────────────────────────────────────────────┐
│                    UI RENDERING (Flutter)                        │
├─────────────────────────────────────────────────────────────────┤
│                                                                   │
│  ┌────────────────────────────────────────────────────────┐    │
│  │  lib/widgets/web_answer_message.dart                   │    │
│  │  WebAnswerMessageWidget                                │    │
│  │                                                         │    │
│  │  Features:                                             │    │
│  │  • Parses message: "🌐 **Web Answer**"                 │    │
│  │  • Detects inline citations [1], [2]                  │    │
│  │  • Makes citations CLICKABLE                           │    │
│  │  • Renders collapsible source list                     │    │
│  │  • Scroll-to-source with GlobalKey                     │    │
│  │  • Lazy-loads excerpts via fetch()                     │    │
│  └────────────────────────────────────────────────────────┘    │
│                        │                                         │
│                        ↓                                         │
│  ┌────────────────────────────────────────────────────────┐    │
│  │  lib/screens/ai_tutor/source_reader_screen.dart        │    │
│  │  • WebView-based in-app reader                         │    │
│  │  • Navigation controls                                 │    │
│  │  • Copy link button                                    │    │
│  └────────────────────────────────────────────────────────┘    │
│                                                                   │
└───────────────────────────────────────────────────────────────────┘
```

---

## 🎬 Step-by-Step Flow

### **1. Trigger Detection**
**File:** `lib/screens/ai_tutor/unified_ai_chat_screen.dart`

```dart
Future<bool> _handleSpecialFeatures(String text) async {
  final lowerText = text.toLowerCase();
  
  // Web Search triggers
  if (lowerText.contains('search') && 
      (lowerText.contains('web') || 
       lowerText.contains('google') || 
       lowerText.contains('internet'))) {
    await _performWebSearch(text);
    return true;
  }
  
  // Also auto-triggers for current info requests
  if (_needsWebSearch(lowerText)) {
    final query = _extractSearchQuery(text);
    final result = await _browseBackendService.answer(query: query);
    // ... augment AI response with web context
  }
  
  return false;
}
```

**Triggers:**
- "search the web for X"
- "search google for X"
- "look up X"
- "find information about X"
- Current events detection (news, stocks, weather)

---

### **2. Backend Call**
**File:** `lib/services/browse_backend_service.dart`

```dart
Future<BrowseAnswerResponse> answer({
  required String query,
  int maxSources = 5,
  int maxCharsPerSource = 10000,
}) async {
  final uri = Uri.parse('$functionsBaseUrl/browse/answer');
  final headers = await _authHeaders(); // Firebase ID token
  
  final res = await _client.post(
    uri,
    headers: headers,
    body: jsonEncode({
      'query': query,
      'maxSources': maxSources,
      'maxCharsPerSource': maxCharsPerSource,
    }),
  );
  
  // Handle 429 rate limit
  if (res.statusCode == 429) {
    throw BrowseBackendRateLimitException(...);
  }
  
  return BrowseAnswerResponse.fromJson(jsonDecode(res.body));
}
```

**Endpoint:** `https://us-central1-maxx-a1e63.cloudfunctions.net/api/browse/answer`

---

### **3. Backend Processing**
**File:** `functions/src/browse/browseRouter.ts`

```typescript
router.post('/answer', async (req, res) => {
  // 1. Verify Firebase auth
  const uid = await verifyFirebaseIdToken(req.header('authorization'));
  
  // 2. Check rate limit (12 requests/minute)
  const rate = await checkRateLimit(uid, 'answer', { 
    maxRequests: 12, 
    windowMs: 60_000 
  });
  if (!rate.allowed) return res.status(429).json({...});
  
  const { query, maxSources, maxCharsPerSource } = req.body;
  
  // 3. Search with Brave API
  const rawResults = await braveSearch(query, maxSources);
  
  // 4. Dedupe by URL
  const dedupedResults = dedupeByUrl(rawResults);
  
  // 5. Fetch & extract content (SSRF-safe)
  const fetched = await Promise.all(
    dedupedResults.map(async ({ id, r }) => {
      const page = await fetchAndExtract(r.url, maxCharsPerSource);
      return { id, r, page };
    })
  );
  
  // 6. Build sources array (stable IDs)
  const sources = fetched.map(({ id, page, r }) => ({
    id,
    url: page.url || r.url,
    title: page.title || r.title,
    excerpt: page.excerpt || r.snippet,
  }));
  
  // 7. Stitch content for AI
  const stitched = fetched
    .map(({ id, page, r }) => 
      `SOURCE [${id}]\nURL: ${page.url}\nTITLE: ${page.title}\nCONTENT:\n${page.text}`
    )
    .join('\n\n');
  
  // 8. Synthesize answer with OpenAI (GPT-5 mini)
  const completion = await openai.chat.completions.create({
    model: BROWSE_SYNTHESIS_MODEL, // 'gpt-5-mini'
    messages: [{ 
      role: 'user', 
      content: `QUESTION: ${query}\n\n${stitched}` 
    }],
    temperature: 0.2,
  });
  
  const rawAnswer = completion.choices[0]?.message?.content || '';
  
  // 9. Sanitize citations (only valid source IDs)
  const answer = sanitizeInlineCitations(rawAnswer, allowedIds);
  
  // 10. Return response
  return res.json({ answer, sources, rateLimitRemaining: rate.remaining });
});
```

---

### **4. Response Formatting**
**File:** `lib/screens/ai_tutor/unified_ai_chat_screen.dart`

```dart
Future<void> _performWebSearch(String query) async {
  // ... extract search query ...
  
  final backend = await _browseBackendService.answer(
    query: searchQuery,
    maxSources: 5,
  );
  
  // Format message
  final buffer = StringBuffer();
  buffer.writeln('🌐 **Web Answer**');
  buffer.writeln('_Search: ${searchQuery}_\n');
  buffer.writeln(backend.answer.trim());
  
  if (backend.sources.isNotEmpty) {
    buffer.writeln('\n\n📚 **Sources**');
    for (final s in backend.sources) {
      final title = s.title ?? 'Source ${s.id}';
      buffer.writeln('[${s.id}. $title](${s.url})');
    }
    buffer.writeln('\n💡 _Tap a source to open it_');
  }
  
  // Add to chat
  final resultMessage = ChatMessage(
    content: buffer.toString(),
    sender: MessageSender.ai,
    // ...
  );
  provider.addMessageDirect(resultMessage);
}
```

**Message Format:**
```markdown
🌐 **Web Answer**
_Search: quantum computing_

Quantum computing uses quantum bits or qubits[1] which can exist in superposition[2]...

📚 **Sources**
[1. Introduction to Quantum Computing](https://example.com/quantum)
[2. Quantum Superposition Explained](https://example.com/superposition)

💡 _Tap a source to open it_

_Real-time web browsing • 2025-12-25 10:30_
```

---

### **5. UI Rendering**
**File:** `lib/widgets/web_answer_message.dart`

```dart
class WebAnswerMessageWidget extends StatefulWidget {
  final WebAnswerData data;
  final Future<void> Function(WebAnswerSource)? onOpenSource;
  final Future<void> Function(WebAnswerSource)? onOpenSourceInApp;
  
  // Parses "🌐 **Web Answer**" messages
  // Extracts:
  // - Search query
  // - Answer text with [n] citations
  // - Source list with URLs
}

class _WebAnswerMessageWidgetState extends State<WebAnswerMessageWidget> {
  // Makes [n] citations clickable
  Widget _buildAnswerWithCitations(String answer) {
    // Replace [1], [2] with GestureDetector widgets
    // On tap → scroll to source using GlobalKey
  }
  
  // Renders collapsible source list
  Widget _buildSourcesList() {
    return ExpansionTile(
      title: Text('📚 Sources (${sources.length})'),
      children: sources.map((s) => 
        ListTile(
          title: Text(s.title),
          subtitle: Text(s.url),
          onTap: () => widget.onOpenSourceInApp?.call(s), // In-app WebView
          trailing: IconButton(
            icon: Icon(Icons.open_in_new),
            onTap: () => widget.onOpenSource?.call(s), // External browser
          ),
        )
      ).toList(),
    );
  }
  
  // Lazy-loads excerpt on source expand
  Future<void> _ensureExcerptLoaded(WebAnswerSource source) async {
    if (source.excerpt != null) return;
    
    final fetch = await BrowseBackendService().fetch(url: source.url);
    setState(() {
      source.excerpt = fetch.excerpt ?? fetch.text.substring(0, 300);
    });
  }
}
```

**Rendered UI:**
```
┌────────────────────────────────────────┐
│ 🌐 Web Answer                          │
│ Search: quantum computing              │
│                                        │
│ Quantum computing uses quantum         │
│ bits or qubits[1] which can exist     │ ← [1] is clickable
│ in superposition[2]...                │    ← [2] is clickable
│                                        │
│ ▼ 📚 Sources (2)                       │ ← Expandable
│   ┌──────────────────────────────┐   │
│   │ 1. Introduction to Quantum... │   │
│   │    https://example.com/...    │   │
│   │                    [↗]  [📖] │   │ ← External / In-app
│   └──────────────────────────────┘   │
│   ┌──────────────────────────────┐   │
│   │ 2. Quantum Superposition...  │   │
│   │    Quantum superposition is   │   │ ← Excerpt shown
│   │    a fundamental principle... │   │
│   │                    [↗]  [📖] │   │
│   └──────────────────────────────┘   │
│                                        │
│ 💡 Tap a source to open it            │
│ Real-time web browsing • 2025-12-25   │
└────────────────────────────────────────┘
```

---

### **6. In-App Source Reader**
**File:** `lib/screens/ai_tutor/source_reader_screen.dart`

```dart
class SourceReaderScreen extends StatelessWidget {
  final String url;
  final String? title;
  
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title ?? 'Source'),
        actions: [
          IconButton(
            icon: Icon(Icons.copy),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: url));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Link copied!')),
              );
            },
          ),
        ],
      ),
      body: WebViewWidget(
        controller: WebViewController()
          ..setJavaScriptMode(JavaScriptMode.unrestricted)
          ..loadRequest(Uri.parse(url)),
      ),
    );
  }
}
```

**Navigation:**
```dart
// From unified_ai_chat_screen.dart
Future<void> _openSourceReader(String url, {String? title}) async {
  await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => SourceReaderScreen(url: url, title: title),
    ),
  );
}
```

---

## ✅ Routing Verification Checklist

### **Client → Backend Connection**
- ✅ `BrowseBackendService` properly configured with Functions URL
- ✅ Firebase ID token attached to all requests
- ✅ POST method matches backend `/answer` endpoint
- ✅ GET+POST support for `/fetch` endpoint
- ✅ Error handling for 401 (auth), 429 (rate limit), 500 (server)

### **Backend → External APIs**
- ✅ Brave Search API key configured in Functions secrets
- ✅ OpenAI API key configured in Functions secrets
- ✅ SSRF protection prevents internal network access
- ✅ DNS resolution check blocks DNS rebinding attacks

### **Response → UI Pipeline**
- ✅ `_performWebSearch()` calls `BrowseBackendService.answer()`
- ✅ Response formatted with `🌐 **Web Answer**` marker
- ✅ `_buildMessageContent()` detects web answer marker
- ✅ Routes to `WebAnswerMessageWidget` for rendering
- ✅ Citations made clickable and scroll to sources
- ✅ Sources expandable with excerpt loading
- ✅ In-app reader opens via `SourceReaderScreen`

### **Security & Performance**
- ✅ Rate limiting enforced per-user (Firestore `rate_limits` collection)
- ✅ Firestore rules deny client read/write to `rate_limits`
- ✅ In-memory caching in `BrowseBackendService`
- ✅ Citation sanitization prevents invalid source references
- ✅ Stable source IDs maintained through deduplication

---

## 🎨 UI Component Connections

### **Message Rendering Pipeline**
```
ChatMessage.content
    ↓
_buildMessageContent()
    ↓
WebAnswerMessageParser.tryParse()
    ↓ (if web answer detected)
WebAnswerMessageWidget
    ↓ (user interaction)
onOpenSourceInApp() → SourceReaderScreen
onOpenSource() → External browser
```

### **Source Interaction Flow**
```
User taps [1] citation
    ↓
_openById(1)
    ↓
_scrollToSource(source)
    ↓
Scrollable.ensureVisible(sourceKey)
    ↓
Source tile highlighted
    ↓
User taps source
    ↓
_openSourceReader(url)
    ↓
SourceReaderScreen (WebView)
```

---

## 🔐 Security Features

### **Authentication**
- Every backend request requires valid Firebase ID token
- Token verified server-side before processing
- Unauthenticated requests return 401

### **Rate Limiting**
- Per-user, per-endpoint limits stored in Firestore
- `/answer`: 12 requests/minute
- `/fetch`: 20 requests/minute
- `/search`: 30 requests/minute
- Rate limit data not accessible to clients

### **SSRF Protection**
- DNS resolution check before fetch
- Blocks private IPs (10.x, 192.168.x, 127.x, etc.)
- Prevents DNS rebinding attacks
- Validates URL format

### **Input Sanitization**
- Query limited to 800 characters
- URL limited to 2000 characters
- Content extraction limited to 20,000 characters per page
- Citations sanitized to only valid source IDs

---

## 📊 Performance Optimizations

### **Client-Side**
- In-memory response cache (per app run)
- Lazy excerpt loading (only on source expand)
- Debounced scroll-to-source
- Minimal rebuilds using GlobalKey

### **Server-Side**
- Parallel fetch of multiple sources
- Early deduplication by normalized URL
- Content extraction timeout (30s per page)
- Connection pooling for HTTP requests

---

## 🧪 Testing Examples

### **Example 1: Basic Web Search**
```
User: "search the web for latest AI news"

Flow:
1. _handleSpecialFeatures() detects "search the web"
2. _performWebSearch("latest AI news") called
3. BrowseBackendService.answer() → POST /browse/answer
4. Backend: Brave Search → Fetch → GPT-5 mini synthesis
5. Response: "🌐 **Web Answer**\n_Search: latest AI news_\n\n..."
6. WebAnswerMessageWidget renders with clickable [1][2][3]
7. User taps [1] → scrolls to source
8. User taps source → SourceReaderScreen opens
```

### **Example 2: Automatic Context Enhancement**
```
User: "What happened in the stock market today?"

Flow:
1. _needsWebSearch() detects current info request
2. _browseBackendService.answer("stock market today") (silent)
3. Result appended to AI context
4. AI response: "Based on latest data... [Web Search Context included]"
5. Standard message rendering (no special UI)
```

### **Example 3: Rate Limit Handling**
```
User sends 13th web search request in 1 minute

Flow:
1. POST /browse/answer → 429 Too Many Requests
2. Response: { "error": "rate_limited", "resetAt": 1735142400000 }
3. BrowseBackendService throws BrowseBackendRateLimitException
4. Fallback to client-side search (if available)
5. Error message shown: "Backend browse service is rate-limited (try again in ~45s)"
```

---

## 🚀 Production Status

### **All Components Live**
- ✅ Flutter UI fully implemented
- ✅ Backend APIs deployed to Functions
- ✅ Firestore rules deployed
- ✅ Rate limiting active
- ✅ SSRF protection enabled
- ✅ GPT-5 mini model configured

### **Quality Gates Passed**
- ✅ Flutter analyze: No issues
- ✅ Functions TypeScript build: Success
- ✅ Firestore rules compilation: Success
- ✅ Manual testing: All flows working

---

## 📝 Summary

### **Complete Routing:**
```
User Input
    ↓
unified_ai_chat_screen.dart (trigger detection)
    ↓
BrowseBackendService (client)
    ↓
HTTPS POST to /api/browse/answer
    ↓
browseRouter.ts (backend)
    ↓
Brave Search + fetchAndExtract + OpenAI GPT-5 mini
    ↓
JSON Response with answer + sources
    ↓
WebAnswerMessageWidget (UI rendering)
    ↓
SourceReaderScreen (WebView)
```

### **Every Layer Connected:**
- ✅ UI triggers properly detect search intent
- ✅ Client service correctly calls backend endpoints
- ✅ Backend properly authenticates and rate limits
- ✅ External APIs integrated (Brave + OpenAI)
- ✅ Responses correctly formatted for UI
- ✅ UI components render citations and sources
- ✅ Navigation flows to in-app reader

**Result:** Production-ready ChatGPT-like web browsing! 🎉
