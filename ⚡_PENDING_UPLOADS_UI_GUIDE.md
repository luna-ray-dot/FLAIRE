# 🎯 How to Add Pending Uploads UI (Optional)

## Current Status
✅ Backend fully implemented - uploads auto-save on failure  
⚠️ UI not connected yet - users don't see saved uploads  

Want to show users their failed uploads? Here's how!

---

## 📱 Simple Integration (5 Minutes)

### Step 1: Show Count in App Bar
Add a badge showing pending upload count:

```dart
// In your document_upload_screen.dart AppBar:
AppBar(
  title: Text('Upload Document'),
  actions: [
    // Add this badge
    FutureBuilder<int>(
      future: PendingUploadManager().getPendingCount(),
      builder: (context, snapshot) {
        final count = snapshot.data ?? 0;
        if (count == 0) return SizedBox.shrink();
        
        return Padding(
          padding: const EdgeInsets.all(8.0),
          child: Badge(
            label: Text('$count'),
            child: IconButton(
              icon: Icon(Icons.cloud_upload),
              onPressed: () {
                // Show pending uploads dialog
                _showPendingUploadsDialog(context);
              },
            ),
          ),
        );
      },
    ),
  ],
)
```

---

### Step 2: Save Failed Uploads
When upload fails, save it automatically:

```dart
// In your _runUnifiedPipeline or upload error handler:
try {
  await documentService.processDocument(file);
  // Success! Continue...
} catch (e) {
  // Check if it's a network error
  if (e is NetworkUnavailableException || 
      e.toString().contains('connection') ||
      e.toString().contains('network')) {
    
    // Save for later retry
    await PendingUploadManager().saveFailedUpload(
      originalFile: file,
      userId: currentUserId,
      subjectId: selectedSubjectId,
      examDate: examDate?.toIso8601String(),
      errorMessage: e.toString(),
    );
    
    // Show snackbar
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Upload saved. Will retry when connection improves.'),
          action: SnackBarAction(
            label: 'View',
            onPressed: () => _showPendingUploadsDialog(context),
          ),
          duration: Duration(seconds: 5),
        ),
      );
    }
  }
  
  // Still show error to user
  Logger.error('Upload failed', null, e);
}
```

---

### Step 3: Show Pending Uploads Dialog
Create a dialog to show and retry pending uploads:

```dart
// Add this method to your document_upload_screen.dart:
Future<void> _showPendingUploadsDialog(BuildContext context) async {
  final userId = FirebaseAuth.instance.currentUser?.uid;
  if (userId == null) return;
  
  final pendingUploads = await PendingUploadManager()
      .getPendingUploadsForUser(userId);
  
  if (pendingUploads.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('No pending uploads')),
    );
    return;
  }
  
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Pending Uploads (${pendingUploads.length})'),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: pendingUploads.length,
          itemBuilder: (context, index) {
            final upload = pendingUploads[index];
            
            return ListTile(
              leading: Icon(Icons.insert_drive_file),
              title: Text(upload.fileName),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Failed: ${_formatDate(upload.failedAt)}'),
                  if (upload.attemptCount > 0)
                    Text('Attempts: ${upload.attemptCount}'),
                ],
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Retry button
                  IconButton(
                    icon: Icon(Icons.refresh, color: Colors.blue),
                    onPressed: () => _retryPendingUpload(context, upload),
                  ),
                  // Delete button
                  IconButton(
                    icon: Icon(Icons.delete, color: Colors.red),
                    onPressed: () => _deletePendingUpload(context, upload),
                  ),
                ],
              ),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Close'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context);
            _retryAllPendingUploads(context, pendingUploads);
          },
          child: Text('Retry All'),
        ),
      ],
    ),
  );
}

// Helper: Format date nicely
String _formatDate(DateTime date) {
  final now = DateTime.now();
  final diff = now.difference(date);
  
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  return '${diff.inDays}d ago';
}
```

---

### Step 4: Retry Single Upload
Add method to retry one pending upload:

```dart
Future<void> _retryPendingUpload(
  BuildContext context,
  PendingUpload upload,
) async {
  // Check network first
  final networkHelper = NetworkHelper();
  final isConnected = await networkHelper.isConnected();
  
  if (!isConnected) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('No internet connection. Please try again when online.'),
      ),
    );
    return;
  }
  
  // Show loading
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => Center(
      child: CircularProgressIndicator(),
    ),
  );
  
  try {
    // Load the file
    final file = File(upload.filePath);
    if (!await file.exists()) {
      throw Exception('File no longer exists');
    }
    
    // Retry the upload
    final uploadService = DocumentUploadService();
    await uploadService.initialize();
    await uploadService.processDocument(file);
    
    // Success! Remove from pending
    await PendingUploadManager().removePendingUpload(upload.id);
    
    // Close loading dialog
    Navigator.pop(context);
    
    // Show success
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('✅ ${upload.fileName} uploaded successfully!'),
        backgroundColor: Colors.green,
      ),
    );
    
    // Continue with the pipeline (extract flashcards, etc.)
    // ... your existing pipeline code here ...
    
  } catch (e) {
    // Close loading dialog
    Navigator.pop(context);
    
    // Update attempt count
    final updatedUpload = upload.copyWith(
      attemptCount: upload.attemptCount + 1,
      lastError: e.toString(),
    );
    await PendingUploadManager().updatePendingUpload(updatedUpload);
    
    // Show error
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('❌ Retry failed: ${e.toString()}'),
        backgroundColor: Colors.red,
      ),
    );
  }
}
```

---

### Step 5: Retry All Pending
Add method to retry all pending uploads:

```dart
Future<void> _retryAllPendingUploads(
  BuildContext context,
  List<PendingUpload> uploads,
) async {
  // Check network first
  final networkHelper = NetworkHelper();
  final isConnected = await networkHelper.isConnected();
  
  if (!isConnected) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('No internet connection. Please try again when online.'),
      ),
    );
    return;
  }
  
  // Show progress dialog
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      title: Text('Retrying Uploads'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Processing ${uploads.length} uploads...'),
        ],
      ),
    ),
  );
  
  int successCount = 0;
  int failCount = 0;
  
  for (final upload in uploads) {
    try {
      final file = File(upload.filePath);
      if (await file.exists()) {
        final uploadService = DocumentUploadService();
        await uploadService.initialize();
        await uploadService.processDocument(file);
        
        // Success - remove from pending
        await PendingUploadManager().removePendingUpload(upload.id);
        successCount++;
      }
    } catch (e) {
      failCount++;
      
      // Update attempt count
      final updatedUpload = upload.copyWith(
        attemptCount: upload.attemptCount + 1,
        lastError: e.toString(),
      );
      await PendingUploadManager().updatePendingUpload(updatedUpload);
    }
  }
  
  // Close progress dialog
  Navigator.pop(context);
  
  // Show results
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        '✅ $successCount succeeded, ❌ $failCount failed',
      ),
      backgroundColor: successCount > 0 ? Colors.green : Colors.red,
    ),
  );
}

// Helper: Delete pending upload
Future<void> _deletePendingUpload(
  BuildContext context,
  PendingUpload upload,
) async {
  final confirm = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Delete Pending Upload?'),
      content: Text('This will permanently delete ${upload.fileName}'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, true),
          style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
          child: Text('Delete'),
        ),
      ],
    ),
  );
  
  if (confirm == true) {
    await PendingUploadManager().removePendingUpload(upload.id);
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Deleted ${upload.fileName}')),
    );
  }
}
```

---

## 🎯 Final Result

**User sees**:
1. Badge with pending upload count (e.g., "3")
2. Tap badge → Dialog shows all failed uploads
3. Each upload shows:
   - File name
   - How long ago it failed
   - Number of retry attempts
   - Retry and Delete buttons
4. "Retry All" button at bottom
5. Clear success/failure messages

**Benefits**:
- ✅ Users never lose uploads
- ✅ Easy one-tap retry
- ✅ Clear visibility of pending work
- ✅ Professional error recovery

---

## 🚀 Optional: Auto-Retry on App Resume

Want uploads to retry automatically when app resumes?

```dart
// In your main app widget's initState or AppLifecycleListener:
@override
void didChangeAppLifecycleState(AppLifecycleState state) {
  super.didChangeAppLifecycleState(state);
  
  if (state == AppLifecycleState.resumed) {
    // App came back to foreground
    _autoRetryPendingUploads();
  }
}

Future<void> _autoRetryPendingUploads() async {
  final networkHelper = NetworkHelper();
  final isConnected = await networkHelper.isConnected();
  
  if (!isConnected) return; // Skip if offline
  
  final userId = FirebaseAuth.instance.currentUser?.uid;
  if (userId == null) return;
  
  final pending = await PendingUploadManager()
      .getPendingUploadsForUser(userId);
  
  if (pending.isEmpty) return;
  
  Logger.info('🔄 Auto-retrying ${pending.length} pending uploads...');
  
  // Retry in background (don't block UI)
  for (final upload in pending) {
    try {
      final file = File(upload.filePath);
      if (!await file.exists()) continue;
      
      final uploadService = DocumentUploadService();
      await uploadService.initialize();
      await uploadService.processDocument(file);
      
      // Success - remove
      await PendingUploadManager().removePendingUpload(upload.id);
      Logger.info('✅ Auto-retry succeeded: ${upload.fileName}');
      
    } catch (e) {
      // Update attempt count
      final updated = upload.copyWith(
        attemptCount: upload.attemptCount + 1,
        lastError: e.toString(),
      );
      await PendingUploadManager().updatePendingUpload(updated);
    }
  }
}
```

---

## 📝 Summary

**5 easy steps to add pending uploads UI:**
1. ✅ Show count badge in app bar
2. ✅ Save failed uploads automatically
3. ✅ Show dialog with pending list
4. ✅ Add retry single/all methods
5. ✅ (Optional) Auto-retry on app resume

**Total time**: ~30 minutes of copy-paste coding

**Result**: Professional-grade offline support! 🎉
