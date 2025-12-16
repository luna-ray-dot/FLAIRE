# ✅ Background Processing & Retry System Complete

## Overview

This implementation provides robust background document processing with:
- **Persistent state tracking** for resumption after errors
- **Automatic retry with exponential backoff** for network failures
- **Background execution** when app is closed
- **Styled error/retry UI** with beautiful notifications
- **Real-time progress streaming** via Firestore

---

## Files Created/Modified

### 1. `lib/services/pipeline_state_service.dart` (727 lines)
Manages persistent state for document-to-study pipeline:

**Key Features:**
- Creates and tracks pipeline jobs in Firestore
- Saves checkpoints after each stage for resumption
- Records errors with retry capability
- Supports max 3 retry attempts with exponential backoff
- Real-time streaming of job status

**Pipeline Stages:**
1. `upload` - Document upload and text extraction
2. `analyze` - Content analysis
3. `course` - Course structure creation
4. `timetable` - Timetable generation
5. `flashcards` - Flashcard generation (with per-lesson checkpoints)
6. `diagrams` - Diagram generation
7. `spaced_rep` - Spaced repetition setup
8. `finalize` - Queue setup and completion

**Key Classes:**
- `PipelineStateService` - Singleton service for state management
- `PipelineJobData` - Complete job data model with all fields
- `PipelineError` - Error model with user-friendly messages

---

### 2. `lib/services/document_to_study_pipeline_service.dart` (Enhanced)
Main pipeline orchestrator with retry logic:

**New Features:**
- `startResumablePipeline()` - Create persistent pipeline job
- `resumePipeline()` - Resume from last checkpoint
- `streamJobStatus()` - Real-time job updates
- `_executeWithRetry()` - Auto-retry with exponential backoff
- Network detection before operations
- Per-lesson checkpoint saving during flashcard generation

**Retry Logic:**
- Max 5 retry attempts
- Exponential backoff: 2s → 4s → 8s → 16s → 32s (capped at 2min)
- Network check before each operation
- Automatic scheduling of retry on failure

---

### 3. `lib/services/background_pipeline_service.dart` (250 lines)
Manages background execution via WorkManager:

**Features:**
- `schedulePipelineJob()` - Schedule job for background execution
- `scheduleRetry()` - Schedule retry with delay
- `cancelJob()` - Cancel pending job
- `_checkPendingJobs()` - Resume interrupted jobs on app startup
- Registers one-off tasks with WorkManager

**WorkManager Configuration:**
- Network required constraint
- Battery not low constraint
- Exponential backoff policy
- Unique task naming per job

---

### 4. `lib/widgets/pipeline/pipeline_status_card.dart` (855 lines)
Beautiful, styled UI for pipeline status:

**Features:**
- Glassmorphic design with blur effects
- Animated progress bar
- Stage indicators with icons
- Error state with user-friendly messages
- Success celebration with stats
- Retry button for failed jobs
- Compact mini variant for banners

**Components:**
- `PipelineStatusCard` - Full-featured status card
- `PipelineStatusMini` - Compact banner version
- Stage icons and progress visualization
- Error handling with retry counts

---

### 5. `lib/services/background_notification_scheduler.dart` (Modified)
Added pipeline task handling:

**Added Cases:**
```dart
case 'document_pipeline_task':
case 'document_pipeline_retry':
  final success = await executePipelineTask(task, inputData);
  return Future.value(success);
```

---

## Usage Example

### Start a resumable pipeline:
```dart
final pipelineService = DocumentToStudyPipelineService(...);

// Start new job
final jobId = await pipelineService.startResumablePipeline(
  userId: 'user123',
  documentFile: File('/path/to/document.pdf'),
  examSubject: 'Biology',
  examDate: DateTime.now().add(Duration(days: 30)),
);

// Schedule for background execution
await BackgroundPipelineService().schedulePipelineJob(
  jobId: jobId,
  documentPath: '/path/to/document.pdf',
);
```

### Stream job status:
```dart
pipelineService.streamJobStatus(jobId).listen((job) {
  if (job != null) {
    print('Progress: ${(job.progress * 100).toInt()}%');
    print('Stage: ${job.currentStage}');
    print('Status: ${job.status}');
  }
});
```

### Display status in UI:
```dart
StreamBuilder<PipelineJobData?>(
  stream: pipelineService.streamJobStatus(jobId),
  builder: (context, snapshot) {
    if (!snapshot.hasData) return SizedBox.shrink();
    
    return PipelineStatusCard(
      job: snapshot.data!,
      onRetry: () => pipelineService.resumePipeline(jobId),
      onCancel: () => pipelineService.cancelJob(jobId),
      onViewCourse: () => navigateToCourse(snapshot.data!.result?['courseId']),
    );
  },
)
```

---

## Error Handling

### Network Errors (Retryable):
- Socket exceptions
- Connection timeouts
- Network unreachable
- DNS failures

### Non-Retryable Errors:
- Authentication failures
- Permission denied
- Invalid document format

### User Notifications:
- Success: "🎉 Study Plan Ready!"
- Error: "⚠️ Course Generation Issue - Tap to retry"
- Failed: "❌ Course Generation Failed"

---

## Data Flow

```
User uploads document
       ↓
startResumablePipeline()
       ↓
Create PipelineJobData in Firestore
       ↓
Schedule with BackgroundPipelineService
       ↓
WorkManager executes task
       ↓
For each stage:
  ├─ Check network connectivity
  ├─ Execute with retry wrapper
  ├─ Save checkpoint on success
  └─ Record error on failure
       ↓
On completion → Send notification
On error → Schedule retry or mark failed
```

---

## Firestore Structure

```
pipeline_jobs/{jobId}
├── jobId: string
├── userId: string
├── documentPath: string
├── documentName: string
├── examSubject: string
├── examDate: timestamp
├── status: 'pending' | 'inProgress' | 'error' | 'completed' | 'failed'
├── currentStage: string
├── currentStageIndex: number
├── progress: number (0.0 - 1.0)
├── completedStages: string[]
├── lastSuccessfulStage: string
├── retryCount: number
├── lastError: {
│   ├── stage: string
│   ├── message: string
│   ├── code: string
│   ├── isRetryable: boolean
│   └── occurredAt: timestamp
│   }
├── checkpoints: {
│   ├── upload: { data: {...}, savedAt: timestamp }
│   ├── course: { data: {...}, savedAt: timestamp }
│   └── ...
│   }
├── result: {
│   ├── courseId: string
│   ├── timetableId: string
│   ├── examId: string
│   ├── flashcardsGenerated: number
│   ├── lessonsCreated: number
│   └── diagramsGenerated: number
│   }
├── createdAt: timestamp
├── updatedAt: timestamp
└── completedAt: timestamp
```

---

## Testing Checklist

- [ ] Start pipeline and verify job creation in Firestore
- [ ] Verify progress updates stream in real-time
- [ ] Test network disconnection during processing
- [ ] Verify automatic retry after network restore
- [ ] Test app closure and background processing
- [ ] Verify checkpoint restoration on resume
- [ ] Test max retry limit (3 attempts)
- [ ] Verify success notification
- [ ] Verify error notification
- [ ] Test retry button in UI
- [ ] Verify stage indicators update correctly

---

## Summary

The background processing system now provides:

1. **Resilience**: Auto-retry with exponential backoff for network errors
2. **Persistence**: State saved to Firestore for cross-device/session recovery
3. **Background Execution**: Processing continues when app is closed
4. **User Experience**: Beautiful styled UI with clear progress and error states
5. **Anti-Hallucination**: Integrated with existing validation systems

All files pass `flutter analyze` with 0 issues.
