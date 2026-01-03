## Background Study Material Processing System

This system provides comprehensive background processing for study material creation with resume capability, real-time notifications, and persistent state tracking.

### 🎯 Key Features

1. **Background Processing**: Continues even when app is closed
2. **Resume Capability**: Can resume from any failed stage
3. **Real-time Notifications**: In-app and push notifications at each stage
4. **Persistent State**: All progress saved in Firestore
5. **Multi-stage Pipeline**: 8 distinct processing stages with progress tracking

### 🏗️ Architecture

```
User Upload → Background Processor → Firestore State → Real-time UI → Notifications
     ↓              ↓                      ↓              ↓              ↓
Document → Processing Stages → Progress Tracking → Live Updates → Push/In-app
```

### 📱 Usage Examples

#### 1. Start Background Processing

```dart
// In your document upload handler
final adaptiveLearningService = AdaptiveLearningService(apiKey: apiKey);

// Start background processing - returns immediately
final processingId = await adaptiveLearningService.processDocumentToStudyPipelineBackground(
  userId: currentUserId,
  documentPath: uploadedFilePath,
  courseTitle: courseTitle,
  courseMetadata: {
    'difficulty': 'intermediate',
    'estimatedHours': 40,
    'subject': 'Mathematics',
  },
);

// Show processing status widget
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (context) => Scaffold(
      appBar: AppBar(title: Text('Creating Study Material')),
      body: BackgroundProcessingStatusWidget(
        processingId: processingId,
        onComplete: () {
          // Navigate to study dashboard
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => StudyDashboard()),
          );
        },
      ),
    ),
  ),
);
```

#### 2. Resume Failed Processing

```dart
// Check for failed processing jobs on app start
final processingJobs = await adaptiveLearningService.getUserProcessingJobs(userId);
final failedJobs = processingJobs.where((job) => job['status'] == 'failed').toList();

if (failedJobs.isNotEmpty) {
  // Show resume dialog
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Resume Study Material Creation?'),
      content: Text('You have ${failedJobs.length} incomplete study materials. Resume processing?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Later'),
        ),
        ElevatedButton(
          onPressed: () async {
            Navigator.pop(context);
            
            // Resume the first failed job
            await adaptiveLearningService.resumeFailedProcessing(failedJobs.first['id']);
          },
          child: Text('Resume'),
        ),
      ],
    ),
  );
}
```

#### 3. Real-time Progress Monitoring

```dart
// Listen to real-time progress updates
final progressStream = adaptiveLearningService.listenToProcessingProgress(processingId);

StreamBuilder<Map<String, dynamic>>(
  stream: progressStream,
  builder: (context, snapshot) {
    if (!snapshot.hasData) {
      return CircularProgressIndicator();
    }
    
    final progress = snapshot.data!;
    final stage = progress['currentStage'] ?? 'unknown';
    final message = progress['message'] ?? '';
    
    return Column(
      children: [
        Text('Current Stage: $stage'),
        Text('Status: $message'),
        LinearProgressIndicator(value: _calculateProgress(stage)),
      ],
    );
  },
);
```

#### 4. Processing Status Check

```dart
// Check processing status anytime
final status = await adaptiveLearningService.getProcessingStatus(processingId);

if (status['exists'] == true) {
  final currentStage = status['currentStage'];
  final progressPercentage = status['progressPercentage'];
  final canResume = status['canResume'];
  
  print('Processing $progressPercentage% complete');
  print('Current stage: $currentStage');
  
  if (canResume) {
    print('Can resume from failed state');
  }
}
```

### 🔄 Processing Stages

1. **Document Upload** (📄): Extract text from uploaded document
2. **Document Analysis** (🔍): Analyze content and identify key topics  
3. **Course Structure Generation** (📚): Create chapters, units, and topics
4. **Exam Schedule Generation** (📅): Generate AI-powered exam schedule
5. **Timetable Generation** (⏰): Create personalized study timetable
6. **Flashcard Generation** (🃏): Generate flashcards with diagrams
7. **Queue Setup** (📋): Set up daily study queues
8. **Completion** (✅): Finalize and notify user

### 📲 Notification System

#### In-App Notifications
- Real-time progress updates
- Stage completion notifications
- Error notifications with resume options
- Final completion celebration

#### Push Notifications  
- Stage start notifications
- Progress milestones (25%, 50%, 75%)
- Completion notification
- Failure notification with resume prompt

### 🏪 Integration Points

#### In Document Upload Screen
```dart
class DocumentUploadScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // File picker
          ElevatedButton(
            onPressed: () async {
              final file = await FilePicker.platform.pickFiles();
              if (file != null) {
                // Start background processing
                final processingId = await _startBackgroundProcessing(file.files.first.path!);
                
                // Navigate to processing screen
                _showProcessingStatus(processingId);
              }
            },
            child: Text('Upload Study Material'),
          ),
        ],
      ),
    );
  }
  
  Future<void> _showProcessingStatus(String processingId) async {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(title: Text('Creating Your Study Plan')),
          body: BackgroundProcessingStatusWidget(
            processingId: processingId,
            onComplete: () => _navigateToStudyDashboard(),
          ),
        ),
      ),
    );
  }
}
```

#### In Main App (Resume Check)
```dart
class MyApp extends StatefulWidget {
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();
    _checkForIncompleteProcessing();
  }
  
  Future<void> _checkForIncompleteProcessing() async {
    // Check for incomplete processing on app start
    final userId = await getCurrentUserId();
    final adaptiveLearningService = AdaptiveLearningService(apiKey: apiKey);
    
    final jobs = await adaptiveLearningService.getUserProcessingJobs(userId);
    final incompleteJobs = jobs.where((job) => 
      job['status'] == 'failed' || job['status'] == 'inProgress'
    ).toList();
    
    if (incompleteJobs.isNotEmpty) {
      // Show processing jobs screen
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => BackgroundProcessingListScreen(userId: userId),
          ),
        );
      });
    }
  }
}
```

### 🛡️ Error Handling & Recovery

#### Automatic Resume
- System automatically saves state at each stage
- Failed stages can be resumed without starting over
- Preserves all previous progress

#### User-Initiated Resume
- Users can manually resume from processing list
- Clear error messages explain what went wrong
- Retry with exponential backoff for temporary failures

#### Cleanup on Cancellation
- Proper cleanup of partial data
- Notification cancellation
- Resource cleanup

### 🔧 Configuration

#### Environment Variables
```dart
// In environment_config.dart
class EnvironmentConfig {
  static const String openAIApiKey = 'your-openai-key';
  static const bool backgroundProcessingEnabled = true;
  static const int maxProcessingTimeMinutes = 30;
  static const int notificationRetryAttempts = 3;
}
```

#### Firebase Rules
```javascript
// Firestore security rules
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /study_material_processing/{processingId} {
      allow read, write: if request.auth != null && 
        request.auth.uid == resource.data.userId;
    }
    
    match /processing_progress/{processingId} {
      allow read, write: if request.auth != null && 
        request.auth.uid == resource.data.userId;
    }
  }
}
```

### 📊 Analytics & Monitoring

#### Processing Metrics
- Average processing time per stage
- Success/failure rates
- Most common failure points
- User resume patterns

#### Performance Tracking
```dart
// Track processing performance
await FirebaseAnalytics.instance.logEvent(
  name: 'study_material_processing_started',
  parameters: {
    'document_size_mb': documentSizeMB,
    'document_type': documentType,
    'user_id': userId,
  },
);
```

This system ensures users never lose their progress and always know what's happening with their study material creation, even when they close the app!
