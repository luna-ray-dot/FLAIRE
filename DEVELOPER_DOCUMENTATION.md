# FLAIRE - Developer Documentation

**Version:** 1.0.0  
**Last Updated:** October 20, 2025  
**Framework:** Flutter 3.x  
**Language:** Dart 3.x  

---

## 📚 Table of Contents

1. [Architecture Overview](#architecture-overview)
2. [Project Structure](#project-structure)
3. [Screen Documentation](#screen-documentation)
4. [Service Layer](#service-layer)
5. [State Management](#state-management)
6. [Navigation](#navigation)
7. [Integration Patterns](#integration-patterns)
8. [Best Practices](#best-practices)
9. [Testing](#testing)
10. [Deployment](#deployment)

---

## Architecture Overview

FLAIRE follows a **clean 3-layer architecture**:

```
┌─────────────────────────────────────┐
│         Presentation Layer          │
│  (Screens, Widgets, UI Components)  │
└─────────────────────────────────────┘
                  ↓
┌─────────────────────────────────────┐
│         Business Logic Layer        │
│    (Providers, State Management)    │
└─────────────────────────────────────┘
                  ↓
┌─────────────────────────────────────┐
│           Data Layer                │
│    (Services, Repositories, APIs)   │
└─────────────────────────────────────┘
```

### Design Principles

1. **Separation of Concerns** - Each layer has distinct responsibilities
2. **Dependency Injection** - Services injected via Provider pattern
3. **Single Responsibility** - One class, one purpose
4. **DRY (Don't Repeat Yourself)** - Reusable widgets and utilities
5. **Testability** - All layers independently testable

---

## Project Structure

```
lib/
├── main.dart                      # App entry point
├── screens/                       # UI screens (presentation layer)
│   ├── analytics/                 # Analytics-related screens
│   │   ├── advanced_reports_generation_screen.dart
│   │   ├── automated_insights_screen.dart
│   │   ├── enhanced_performance_metrics_screen.dart
│   │   └── analytics_dashboard_screen.dart
│   ├── ai/                        # AI-powered features
│   │   ├── ai_scheduler_screen.dart
│   │   ├── predictive_interventions_screen.dart
│   │   └── contextual_study_suggestions_screen.dart
│   ├── ceat/                      # CEAT (Cognitive, Emotional, Adaptive) screens
│   │   ├── memory_graph_visualization_screen.dart
│   │   ├── motivation_profile_screen.dart
│   │   └── emotion_tracking_screen.dart
│   ├── social/                    # Social features
│   │   └── peer_comparison_dashboard.dart
│   └── insights/                  # Insights screens
│       └── automated_insights_screen.dart
├── services/                      # Business logic & data fetching (data layer)
│   ├── advanced_reports_generation_service.dart
│   ├── automated_insights_service.dart
│   ├── ai_scheduler_integration_service.dart
│   ├── predictive_intervention_service.dart
│   ├── memory_graph_service.dart
│   ├── motivation_profile_service.dart
│   ├── emotion_detection_service.dart
│   ├── competitive_leaderboard_service.dart
│   ├── global_leaderboard_service.dart
│   └── advanced_analytics_service.dart
├── providers/                     # State management (business logic layer)
│   ├── analytics_provider.dart
│   └── ceat_provider.dart
├── widgets/                       # Reusable UI components
│   ├── scheduler/
│   │   └── scheduler_widgets.dart
│   └── loading_overlay.dart
├── models/                        # Data models
│   ├── intervention.dart
│   ├── insight.dart
│   └── leaderboard_entry.dart
├── utils/                         # Utility functions
│   ├── constants.dart
│   └── helpers.dart
└── config/                        # Configuration files
    └── routes.dart
```

---

## Screen Documentation

### Priority 1 Screens

#### 1. Advanced Reports Generation Screen

**File:** `lib/screens/analytics/advanced_reports_generation_screen.dart`  
**Route:** `/reports/advanced-generation`  
**Lines of Code:** ~458  

**Purpose:**  
Generate comprehensive academic reports with customizable parameters.

**Key Components:**
- Report template selection (4 types)
- Date range picker
- Export format selector (PDF, Excel, CSV)
- Report preview section
- Generate button with loading state

**Dependencies:**
```dart
import 'package:flaire/services/advanced_reports_generation_service.dart';
import 'package:flaire/widgets/loading_overlay.dart';
import 'package:intl/intl.dart';
```

**Service Integration:**
```dart
final _reportService = AdvancedReportsGenerationService();

// Generate report
Future<void> _generateReport() async {
  setState(() => _isGenerating = true);
  try {
    final report = await _reportService.generateReport(
      type: _selectedType,
      startDate: _startDate,
      endDate: _endDate,
    );
    setState(() {
      _generatedReport = report;
      _isGenerating = false;
    });
  } catch (e) {
    // Handle error
  }
}
```

**State Management:**
- Local state (StatefulWidget)
- `_selectedType`: Current report type
- `_startDate`, `_endDate`: Date range
- `_isGenerating`: Loading state
- `_generatedReport`: Generated report data

**UI Patterns:**
- Card-based layout
- Dropdown selectors
- Date pickers
- Loading overlay on generation
- Preview section with conditional rendering

---

#### 2. Automated Insights Screen

**File:** `lib/screens/insights/automated_insights_screen.dart`  
**Route:** `/insights/automated`  
**Lines of Code:** ~602  

**Purpose:**  
Display AI-generated insights with priority-based categorization.

**Key Components:**
- Info card (AI branding)
- Category filter chips
- Insight cards (expandable)
- Priority indicators
- Refresh functionality

**Dependencies:**
```dart
import 'package:flaire/services/automated_insights_service.dart';
import 'package:flutter/material.dart';
```

**Service Integration:**
```dart
final _insightsService = AutomatedInsightsService();

// Load insights
Future<void> _loadInsights() async {
  setState(() => _isLoading = true);
  try {
    final insights = await _insightsService.fetchInsights();
    setState(() {
      _insights = insights;
      _isLoading = false;
    });
  } catch (e) {
    // Handle error
  }
}
```

**Data Model:**
```dart
class Insight {
  final String id;
  final String title;
  final String description;
  final String priority;  // 'high', 'medium', 'low'
  final String category;  // 'study', 'performance', 'time', 'goal'
  final Map<String, dynamic>? data;
  final DateTime timestamp;
}
```

**UI Patterns:**
- Pull-to-refresh
- Expandable cards (ExpansionTile)
- Color-coded priorities
- Category filtering
- Empty states

---

#### 3. AI Scheduler Screen

**File:** `lib/screens/ai/ai_scheduler_screen.dart`  
**Route:** `/ai/scheduler`  
**Lines of Code:** ~625  

**Purpose:**  
Smart calendar for scheduling study sessions with AI recommendations.

**Key Components:**
- Calendar views (month/week/day)
- Event creation dialog
- AI suggestion indicators (⚡ icon)
- Event details panel
- Reminder settings

**Dependencies:**
```dart
import 'package:flaire/services/ai_scheduler_integration_service.dart';
import 'package:flaire/services/study_scheduler_service.dart';
import 'package:table_calendar/table_calendar.dart';
```

**Service Integration:**
```dart
final _schedulerService = AISchedulerIntegrationService();
final _studyService = StudySchedulerService();

// Get AI suggestions
Future<List<DateTime>> _getAISuggestions() async {
  return await _schedulerService.getSuggestedTimes(
    subject: 'Math',
    duration: 60,
  );
}

// Create event
Future<void> _createEvent(StudyEvent event) async {
  await _studyService.addEvent(event);
  _refreshEvents();
}
```

**Navigation Argument Handling:**
```dart
@override
void didChangeDependencies() {
  super.didChangeDependencies();
  
  // Handle navigation arguments from interventions
  final args = ModalRoute.of(context)?.settings.arguments as Map?;
  if (args != null) {
    setState(() {
      _prefilledTitle = args['title'];
      _prefilledDescription = args['description'];
      _prefilledPriority = args['priority'];
    });
  }
}
```

**UI Patterns:**
- TableCalendar widget for calendar view
- Floating action button for quick add
- Bottom sheet for event details
- AI suggestions marked with special styling
- Drag-and-drop rescheduling (week/day view)

---

#### 4. Predictive Interventions Screen

**File:** `lib/screens/ai/predictive_interventions_screen.dart`  
**Route:** `/ai/interventions`  
**Lines of Code:** ~653  

**Purpose:**  
Display proactive intervention recommendations with action buttons.

**Key Components:**
- Info card
- Statistics boxes (active, dismissed, completed)
- Filter tabs
- Intervention cards (expandable)
- Action buttons (Take Action, Dismiss, **Schedule This**)

**Dependencies:**
```dart
import 'package:flaire/services/predictive_intervention_service.dart';
```

**Service Integration:**
```dart
final _interventionService = PredictiveInterventionService();

// Load interventions
Future<void> _loadInterventions() async {
  setState(() => _isLoading = true);
  try {
    final interventions = await _interventionService.fetchInterventions();
    setState(() {
      _interventions = interventions;
      _isLoading = false;
    });
  } catch (e) {
    // Handle error
  }
}

// Dismiss intervention
Future<void> _dismissIntervention(String id) async {
  await _interventionService.dismissIntervention(id);
  _loadInterventions();
}
```

**Day 15 Integration:**
```dart
// "Schedule This" button implementation
OutlinedButton.icon(
  onPressed: () {
    Navigator.of(context).pushNamed(
      '/ai/scheduler',
      arguments: {
        'title': intervention.title,
        'description': intervention.description,
        'priority': intervention.priority,
      },
    );
  },
  icon: const Icon(Icons.schedule, size: 18),
  label: const Text('Schedule This'),
  style: OutlinedButton.styleFrom(
    foregroundColor: Colors.green,
    side: const BorderSide(color: Colors.green),
  ),
)
```

**UI Patterns:**
- Priority color coding (Critical=red, High=orange, Medium=yellow, Low=green)
- Expandable cards with action buttons
- Filter tabs for status
- Statistics overview
- Context passing to scheduler

---

### CEAT Screens

#### 5. Memory Graph Visualization Screen

**File:** `lib/screens/ceat/memory_graph_visualization_screen.dart`  
**Route:** `/ceat/memory-graph`  
**Lines of Code:** ~687  

**Purpose:**  
Visualize memory retention using forgetting curve algorithm.

**Key Components:**
- Memory retention curve (LineChart)
- Subject selector
- Date range filter
- Review recommendations
- Memory strength indicators

**Dependencies:**
```dart
import 'package:flaire/services/memory_graph_service.dart';
import 'package:fl_chart/fl_chart.dart';
```

**Charting Implementation:**
```dart
LineChart _buildMemoryChart() {
  return LineChart(
    LineChartData(
      gridData: FlGridData(show: true),
      titlesData: FlTitlesData(/* ... */),
      lineBarsData: [
        LineChartBarData(
          spots: _memoryData.map((point) => 
            FlSpot(point.daysSinceStudy, point.retentionPercentage)
          ).toList(),
          isCurved: true,
          colors: [Colors.blue],
          barWidth: 3,
          dotData: FlDotData(show: true),
        ),
      ],
    ),
  );
}
```

**Forgetting Curve Algorithm:**
```dart
// Simplified Ebbinghaus forgetting curve
double calculateRetention(int daysSinceStudy, int reviewCount) {
  // R = e^(-t/S)
  // R = retention, t = time, S = strength (increases with reviews)
  final double s = 1 + (reviewCount * 0.5);
  return math.exp(-daysSinceStudy / s) * 100;
}
```

**UI Patterns:**
- fl_chart LineChart for curves
- Color-coded zones (green/yellow/red)
- Subject filtering
- Review recommendation cards
- Skeleton loading while data loads

---

#### 6. Motivation Profile Screen

**File:** `lib/screens/ceat/motivation_profile_screen.dart`  
**Route:** `/ceat/motivation-profile`  
**Lines of Code:** ~549  

**Purpose:**  
Analyze and display 6 motivation factors using radar chart.

**Key Components:**
- Radar chart (6 factors)
- Factor detail cards
- Trend indicators
- Personalized recommendations
- Improvement goals

**Dependencies:**
```dart
import 'package:flaire/services/motivation_profile_service.dart';
import 'package:fl_chart/fl_chart.dart';
```

**Radar Chart Implementation:**
```dart
RadarChart _buildMotivationRadar() {
  return RadarChart(
    RadarChartData(
      dataSets: [
        RadarDataSet(
          dataEntries: [
            RadarEntry(value: _profile.intrinsic),
            RadarEntry(value: _profile.extrinsic),
            RadarEntry(value: _profile.goalOrientation),
            RadarEntry(value: _profile.selfEfficacy),
            RadarEntry(value: _profile.socialSupport),
            RadarEntry(value: _profile.interest),
          ],
          fillColor: Colors.blue.withValues(alpha: 0.2),
          borderColor: Colors.blue,
          borderWidth: 2,
        ),
      ],
      radarBackgroundColor: Colors.transparent,
      radarBorderData: BorderSide(color: Colors.grey[300]!),
      tickCount: 5,
      ticksTextStyle: TextStyle(fontSize: 10),
    ),
  );
}
```

**6 Motivation Factors:**
1. Intrinsic Motivation (internal drive)
2. Extrinsic Motivation (external rewards)
3. Goal Orientation (focus on achievements)
4. Self-Efficacy (belief in abilities)
5. Social Support (peer/family encouragement)
6. Interest/Curiosity (subject fascination)

---

#### 7. Emotion Tracking Screen

**File:** `lib/screens/ceat/emotion_tracking_screen.dart`  
**Route:** `/ceat/emotion-tracking`  
**Lines of Code:** ~561  

**Purpose:**  
Log and analyze emotions during study sessions.

**Key Components:**
- Emotion selector (7 emotions)
- Intensity slider (1-5)
- Emotion timeline
- Pattern analysis
- Correlation with performance

**Dependencies:**
```dart
import 'package:flaire/services/emotion_detection_service.dart';
```

**Emotion Logging:**
```dart
Future<void> _logEmotion() async {
  final entry = EmotionEntry(
    emotion: _selectedEmotion,
    intensity: _intensity,
    timestamp: DateTime.now(),
    context: _contextNotes,
    studySessionId: _currentSessionId,
  );
  
  await _emotionService.logEmotion(entry);
  _refreshTimeline();
}
```

**7 Emotion Categories:**
- Happy (😊)
- Sad (😔)
- Anxious (😰)
- Frustrated (😤)
- Tired (😴)
- Calm (😌)
- Angry (😡)

**UI Patterns:**
- Emoji selectors
- Slider for intensity
- Timeline view (ListView with emotion cards)
- Charts showing patterns
- Correlation graphs

---

### Medium Priority Screens

#### 8. Contextual Study Suggestions Screen

**File:** `lib/screens/ai/contextual_study_suggestions_screen.dart`  
**Route:** `/ai/study-suggestions`  
**Lines of Code:** ~789  

**Purpose:**  
AI-powered personalized study recommendations.

**Key Components:**
- Suggestion cards (priority-based)
- Category filters
- **Integration button** (to Performance Metrics)
- Mark as completed
- Impact indicators

**Day 15 Integration:**
```dart
Widget _buildPerformanceMetricsButton() {
  return Card(
    elevation: 4,
    color: Colors.teal.shade50,
    child: InkWell(
      onTap: () => Navigator.of(context).pushNamed(
        '/analytics/performance-metrics'
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: Colors.teal,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.bar_chart, color: Colors.white, size: 32),
            ),
            SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'View Performance Metrics',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.teal[900],
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'See detailed analytics and track your progress',
                    style: TextStyle(fontSize: 14, color: Colors.grey[700]),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, color: Colors.teal),
          ],
        ),
      ),
    ),
  );
}
```

**ListView Integration:**
```dart
ListView.builder(
  itemCount: _recommendations.length + 1, // +1 for button
  itemBuilder: (context, index) {
    if (index == 0) {
      return _buildPerformanceMetricsButton(); // Integration button at top
    }
    final recommendation = _recommendations[index - 1];
    return _buildRecommendationCard(recommendation);
  },
)
```

---

#### 9. Enhanced Performance Metrics Screen

**File:** `lib/screens/analytics/enhanced_performance_metrics_screen.dart`  
**Route:** `/analytics/performance-metrics`  
**Lines of Code:** ~1,323 (Largest screen!)  

**Purpose:**  
Comprehensive 4-tab performance analytics dashboard.

**Key Components:**
- TabBar with 4 tabs (Overview, Analysis, Trends, Insights)
- 8+ chart types across tabs
- **Integration button** (to Study Suggestions)
- Performance score calculation
- Trend analysis

**Tab Structure:**
```dart
TabBarView(
  controller: _tabController,
  children: [
    _buildOverviewTab(),    // Overall score, quick stats, trends
    _buildAnalysisTab(),    // Subject breakdown, strengths/weaknesses
    _buildTrendsTab(),      // Historical trends, predictions
    _buildInsightsTab(),    // AI insights, recommendations
  ],
)
```

**Day 15 Integration (Analysis Tab):**
```dart
Widget _buildGetSuggestionsButton() {
  return Card(
    elevation: 4,
    color: Colors.amber.shade50,
    child: InkWell(
      onTap: () => Navigator.of(context).pushNamed(
        '/ai/study-suggestions'
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: Colors.amber,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.tips_and_updates, color: Colors.white, size: 32),
            ),
            SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Get Study Suggestions',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.amber[900],
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'AI-powered recommendations based on your performance',
                    style: TextStyle(fontSize: 14, color: Colors.grey[700]),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, color: Colors.amber),
          ],
        ),
      ),
    ),
  );
}
```

**Chart Types Used:**
1. Circular progress indicator (overall score)
2. Line chart (performance trend)
3. Bar chart (subject comparison)
4. Horizontal bar chart (strengths/weaknesses)
5. Multi-line chart (historical trends)
6. Area chart (predictions)

**Intentional Unused Variables:**
```dart
// Reserved for future filtering features
String _selectedPeriod = '7days';   // TODO: Implement period filtering
String _selectedSubject = 'all';    // TODO: Implement subject filtering
```

---

#### 10. Peer Comparison Dashboard Screen

**File:** `lib/screens/social/peer_comparison_dashboard.dart`  
**Route:** `/social/peer-comparison`  
**Lines of Code:** ~1,296  

**Purpose:**  
Social comparison features with 4-tab leaderboard system.

**Key Components:**
- 4 tabs (Rankings, My Rank, Subjects, Friends)
- Global leaderboard (top 100)
- Rank tracking with indicators
- Subject-specific leaderboards
- Friend management

**Dual Service Integration:**
```dart
final _competitiveService = CompetitiveLeaderboardService();
final _globalService = GlobalLeaderboardService();

// Load global leaderboard
Future<void> _loadGlobalLeaderboard() async {
  final entries = await _globalService.fetchTopRanked(limit: 100);
  setState(() => _globalLeaderboard = entries);
}

// Load user rank
Future<void> _loadMyRank() async {
  final rank = await _competitiveService.getUserRank(userId);
  final percentile = await _competitiveService.getPercentile(userId);
  setState(() {
    _myRank = rank;
    _myPercentile = percentile;
  });
}
```

**Color-Coded Rankings:**
```dart
Color _getRankColor(int rank) {
  if (rank == 1) return Colors.amber;      // Gold
  if (rank == 2) return Colors.grey[400]!; // Silver
  if (rank == 3) return Colors.brown;      // Bronze
  return Colors.blue;                      // Others
}
```

**Pull-to-Refresh:**
```dart
RefreshIndicator(
  onRefresh: () async {
    await _loadGlobalLeaderboard();
    await _loadMyRank();
  },
  child: ListView.builder(/* ... */),
)
```

---

## Service Layer

### Service Pattern

All services follow this pattern:

```dart
class ExampleService {
  // Singleton pattern
  static final ExampleService _instance = ExampleService._internal();
  factory ExampleService() => _instance;
  ExampleService._internal();
  
  // API base URL (from environment)
  final String _baseUrl = const String.fromEnvironment('API_URL');
  
  // HTTP client
  final http.Client _client = http.Client();
  
  // Public methods
  Future<List<Example>> fetchExamples() async {
    try {
      final response = await _client.get(Uri.parse('$_baseUrl/examples'));
      if (response.statusCode == 200) {
        final List<dynamic> json = jsonDecode(response.body);
        return json.map((e) => Example.fromJson(e)).toList();
      }
      throw Exception('Failed to load examples');
    } catch (e) {
      print('Error fetching examples: $e');
      rethrow;
    }
  }
  
  // Cleanup
  void dispose() {
    _client.close();
  }
}
```

### Service List

| Service | Purpose | Key Methods |
|---------|---------|-------------|
| AdvancedReportsGenerationService | Report generation | `generateReport()`, `exportReport()` |
| AutomatedInsightsService | AI insights | `fetchInsights()`, `refreshInsights()` |
| AISchedulerIntegrationService | AI scheduling | `getSuggestedTimes()`, `optimizeSchedule()` |
| PredictiveInterventionService | Interventions | `fetchInterventions()`, `dismissIntervention()` |
| MemoryGraphService | Memory tracking | `getRetentionData()`, `calculateReviews()` |
| MotivationProfileService | Motivation analysis | `getProfile()`, `updateFactors()` |
| EmotionDetectionService | Emotion tracking | `logEmotion()`, `getTimeline()` |
| AdvancedAnalyticsService | Performance metrics | `getPerformanceData()`, `getSuggestions()` |
| CompetitiveLeaderboardService | User rankings | `getUserRank()`, `getPercentile()` |
| GlobalLeaderboardService | Global leaderboard | `fetchTopRanked()`, `getSubjectLeaderboard()` |

---

## State Management

FLAIRE uses **Provider** pattern for state management.

### Provider Setup (main.dart)

```dart
void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AnalyticsProvider()),
        ChangeNotifierProvider(create: (_) => CEATProvider()),
      ],
      child: MyApp(),
    ),
  );
}
```

### Example Provider

```dart
class AnalyticsProvider extends ChangeNotifier {
  final AdvancedAnalyticsService _service = AdvancedAnalyticsService();
  
  PerformanceData? _performanceData;
  bool _isLoading = false;
  
  PerformanceData? get performanceData => _performanceData;
  bool get isLoading => _isLoading;
  
  Future<void> loadPerformanceData() async {
    _isLoading = true;
    notifyListeners();
    
    try {
      _performanceData = await _service.getPerformanceData();
    } catch (e) {
      // Handle error
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
```

### Consuming Provider in Screen

```dart
class MyScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<AnalyticsProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return CircularProgressIndicator();
        }
        return Text('Score: ${provider.performanceData?.score}');
      },
    );
  }
}
```

---

## Navigation

### Route Configuration

**File:** `lib/config/routes.dart`

```dart
class Routes {
  static const String home = '/';
  static const String analytics = '/analytics';
  static const String advancedReports = '/reports/advanced-generation';
  static const String automatedInsights = '/insights/automated';
  static const String aiScheduler = '/ai/scheduler';
  static const String interventions = '/ai/interventions';
  static const String memoryGraph = '/ceat/memory-graph';
  static const String motivationProfile = '/ceat/motivation-profile';
  static const String emotionTracking = '/ceat/emotion-tracking';
  static const String studySuggestions = '/ai/study-suggestions';
  static const String performanceMetrics = '/analytics/performance-metrics';
  static const String peerComparison = '/social/peer-comparison';
  
  static Map<String, WidgetBuilder> getRoutes() {
    return {
      home: (context) => HomeScreen(),
      analytics: (context) => AnalyticsDashboardScreen(),
      advancedReports: (context) => AdvancedReportsGenerationScreen(),
      automatedInsights: (context) => AutomatedInsightsScreen(),
      aiScheduler: (context) => AISchedulerScreen(),
      interventions: (context) => PredictiveInterventionsScreen(),
      memoryGraph: (context) => MemoryGraphVisualizationScreen(),
      motivationProfile: (context) => MotivationProfileScreen(),
      emotionTracking: (context) => EmotionTrackingScreen(),
      studySuggestions: (context) => ContextualStudySuggestionsScreen(),
      performanceMetrics: (context) => EnhancedPerformanceMetricsScreen(),
      peerComparison: (context) => PeerComparisonDashboard(),
    };
  }
}
```

### Navigation Examples

**Simple Navigation:**
```dart
Navigator.of(context).pushNamed('/ai/scheduler');
```

**Navigation with Arguments:**
```dart
Navigator.of(context).pushNamed(
  '/ai/scheduler',
  arguments: {
    'title': 'Math Study Session',
    'description': 'Review calculus',
    'priority': 'high',
  },
);
```

**Receiving Arguments:**
```dart
@override
void didChangeDependencies() {
  super.didChangeDependencies();
  final args = ModalRoute.of(context)?.settings.arguments as Map?;
  if (args != null) {
    // Use arguments
  }
}
```

---

## Integration Patterns

### Pattern 1: Navigation Button Integration

Used in Day 15 integrations.

**Implementation:**
```dart
Widget _buildIntegrationButton({
  required String title,
  required String description,
  required String route,
  required IconData icon,
  required Color color,
}) {
  return Card(
    elevation: 4,
    color: color.withValues(alpha: 0.1),
    child: InkWell(
      onTap: () => Navigator.of(context).pushNamed(route),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: Colors.white, size: 32),
            ),
            SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(description, style: TextStyle(fontSize: 14)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, color: color),
          ],
        ),
      ),
    ),
  );
}
```

**Usage:**
```dart
_buildIntegrationButton(
  title: 'Get Study Suggestions',
  description: 'AI-powered recommendations',
  route: '/ai/study-suggestions',
  icon: Icons.tips_and_updates,
  color: Colors.amber,
)
```

### Pattern 2: Context Passing Integration

Used in Interventions → Scheduler integration.

**Sender (Interventions):**
```dart
OutlinedButton.icon(
  onPressed: () {
    Navigator.of(context).pushNamed(
      '/ai/scheduler',
      arguments: {
        'title': intervention.title,
        'description': intervention.description,
        'priority': intervention.priority,
      },
    );
  },
  icon: const Icon(Icons.schedule),
  label: const Text('Schedule This'),
)
```

**Receiver (Scheduler):**
```dart
@override
void didChangeDependencies() {
  super.didChangeDependencies();
  final args = ModalRoute.of(context)?.settings.arguments as Map?;
  if (args != null) {
    setState(() {
      _prefillEvent(
        title: args['title'],
        description: args['description'],
        priority: args['priority'],
      );
    });
  }
}
```

---

## Best Practices

### 1. Code Organization

- ✅ One screen per file
- ✅ Extract reusable widgets to separate files
- ✅ Group related files in folders
- ✅ Use meaningful file and class names
- ✅ Keep methods under 50 lines

### 2. State Management

- ✅ Use Provider for global state
- ✅ Use StatefulWidget for local UI state
- ✅ Call `notifyListeners()` after state changes
- ✅ Dispose controllers and services

### 3. Error Handling

```dart
try {
  final data = await service.fetchData();
  // Success
} catch (e) {
  // Log error
  print('Error: $e');
  // Show user-friendly message
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('Failed to load data. Please try again.')),
  );
}
```

### 4. Loading States

```dart
if (_isLoading) {
  return Center(child: CircularProgressIndicator());
}
if (_data == null) {
  return Center(child: Text('No data available'));
}
return buildDataWidget();
```

### 5. Null Safety

```dart
// Use null-aware operators
final name = user?.name ?? 'Guest';

// Use null checks
if (data != null) {
  processData(data);
}
```

### 6. Performance

- ✅ Use `const` constructors where possible
- ✅ Implement `ListView.builder` for long lists
- ✅ Cache expensive computations
- ✅ Dispose resources in `dispose()` method
- ✅ Use `RepaintBoundary` for complex widgets

### 7. UI Consistency

- ✅ Use theme colors (`Theme.of(context).primaryColor`)
- ✅ Consistent spacing (8, 16, 24, 32 pixels)
- ✅ Standard elevation values (2, 4, 8)
- ✅ Consistent border radius (8, 12, 16)

---

## Testing

### Unit Tests

**Location:** `test/services/`

**Example:**
```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:flaire/services/advanced_analytics_service.dart';

void main() {
  group('AdvancedAnalyticsService', () {
    late AdvancedAnalyticsService service;
    
    setUp(() {
      service = AdvancedAnalyticsService();
    });
    
    test('fetchPerformanceData returns valid data', () async {
      final data = await service.getPerformanceData();
      expect(data, isNotNull);
      expect(data.score, greaterThanOrEqualTo(0));
      expect(data.score, lessThanOrEqualTo(100));
    });
    
    tearDown(() {
      service.dispose();
    });
  });
}
```

### Widget Tests

**Location:** `test/screens/`

**Example:**
```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flaire/screens/ai/ai_scheduler_screen.dart';

void main() {
  testWidgets('AI Scheduler renders correctly', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(home: AISchedulerScreen()),
    );
    
    expect(find.text('AI Scheduler'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsOneWidget);
  });
}
```

### Integration Tests

**Location:** `integration_test/`

**Run:** `flutter test integration_test/`

---

## Deployment

### Build for Release

**Android:**
```bash
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk

flutter build appbundle --release
# Output: build/app/outputs/bundle/release/app-release.aab
```

**iOS:**
```bash
flutter build ios --release
# Requires Xcode and Apple Developer account
```

### Environment Variables

Create `.env` file:
```
API_URL=https://api.flaire.app
API_KEY=your_api_key_here
```

Load in `main.dart`:
```dart
import 'package:flutter_dotenv/flutter_dotenv.dart';

Future<void> main() async {
  await dotenv.load(fileName: ".env");
  runApp(MyApp());
}
```

### Versioning

Update `pubspec.yaml`:
```yaml
version: 1.0.0+1
# Format: major.minor.patch+build_number
```

---

## Performance Optimization

### 1. Image Optimization
- Use cached network images
- Compress images before uploading
- Use appropriate image formats (WebP)

### 2. Code Splitting
- Lazy load screens
- Use deferred loading for large features

### 3. Chart Optimization
- Limit data points (sample large datasets)
- Use `RepaintBoundary` around charts
- Cache chart configurations

### 4. Network Optimization
- Implement caching strategy
- Use pagination for large lists
- Compress API responses

---

## Troubleshooting

### Common Development Issues

**Issue:** "Provider not found"  
**Solution:** Wrap app with `MultiProvider` in `main.dart`

**Issue:** "Navigator operation failed"  
**Solution:** Ensure routes are defined in `Routes.getRoutes()`

**Issue:** "Chart not rendering"  
**Solution:** Verify data format, check for null values

**Issue:** "Hot reload not working"  
**Solution:** Restart app, check for StatefulWidget issues

---

## Contributing

### Code Style

Follow [Effective Dart](https://dart.dev/guides/language/effective-dart) guidelines:
- Use `lowerCamelCase` for variables
- Use `UpperCamelCase` for classes
- Prefer `final` over `var` where possible
- Add comments for complex logic
- Use meaningful variable names

### Pull Request Process

1. Create feature branch
2. Implement feature with tests
3. Run `flutter analyze` (0 errors required)
4. Run `flutter test` (all tests must pass)
5. Update documentation
6. Submit PR with description

---

## Resources

- **Flutter Docs:** https://flutter.dev/docs
- **Dart Docs:** https://dart.dev/guides
- **Provider Package:** https://pub.dev/packages/provider
- **fl_chart Package:** https://pub.dev/packages/fl_chart
- **FLAIRE API Docs:** https://api.flaire.app/docs

---

**For questions or support:**  
Email: dev@flaire.app  
Slack: flaire-dev.slack.com

**Last Updated:** October 20, 2025  
**Maintained by:** FLAIRE Development Team
