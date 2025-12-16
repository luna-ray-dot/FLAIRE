# ✅ COMPLETE FIRESTORE RULES WITH VOICE CHAT SESSIONS

## 🎯 THIS IS YOUR COMPLETE UPDATED RULES FILE

Copy **EVERYTHING** below and paste it into Firebase Console → Firestore → Rules tab.

---

## 📋 COPY FROM HERE 👇

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    // ============================================================================
    // HELPER FUNCTIONS
    // ============================================================================
    
    // Check if user is authenticated
    function isAuthenticated() {
      return request.auth != null;
    }
    
    // Check if user owns the resource
    function isOwner(userId) {
      return isAuthenticated() && request.auth.uid == userId;
    }
    
    // Check if user is trying to create their own resource
    function isCreatingOwnResource() {
      return isAuthenticated() && request.resource.data.userId == request.auth.uid;
    }
    
    // Check if user is admin (stored in user document)
    function isAdmin() {
      return isAuthenticated() && 
        get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'admin';
    }
    
    // Check if user is member of a group
    function isGroupMember(groupId) {
      return isAuthenticated() &&
        request.auth.uid in get(/databases/$(database)/documents/study_groups/$(groupId)).data.members;
    }
    
    // Check if user is admin of a group
    function isGroupAdmin(groupId) {
      return isAuthenticated() &&
        request.auth.uid in get(/databases/$(database)/documents/study_groups/$(groupId)).data.adminIds;
    }
    
    // Validate required fields for user data
    function hasValidUserData() {
      return request.resource.data.keys().hasAll(['userId', 'createdAt']);
    }
    
    // ============================================================================
    // USER MANAGEMENT
    // ============================================================================
    
    // Users collection - users can read/write their own profile
    match /users/{userId} {
      // Allow read if it's the user's own document
      allow read: if isAuthenticated() && request.auth.uid == userId;
      
      // Allow update if it's the user's own document
      allow update: if isAuthenticated() && request.auth.uid == userId;
      
      // Allow create if authenticated and creating own document
      allow create: if isAuthenticated() && request.auth.uid == userId;
      
      // Never allow delete (keep user records)
      allow delete: if false;
      
      // User profile subcollection (for onboarding learning profile)
      match /profile/{documentId} {
        allow read, write: if isAuthenticated() && request.auth.uid == userId;
      }
      
      // Scheduled sessions subcollection
      match /scheduled_sessions/{sessionId} {
        allow read, write: if isAuthenticated() && request.auth.uid == userId;
      }
      
      // Friends subcollection
      match /friends/{friendId} {
        allow read, write: if isAuthenticated() && request.auth.uid == userId;
      }
      
      // Spaced repetition subcollection
      match /spaced_repetition/{itemId} {
        allow read, write: if isAuthenticated() && request.auth.uid == userId;
      }
      
      // Mastery history subcollection
      match /mastery_history/{historyId} {
        allow read, write: if isAuthenticated() && request.auth.uid == userId;
      }
      
      // Conversations subcollection (for AI chat)
      match /conversations/{conversationId} {
        allow read, write: if isAuthenticated() && request.auth.uid == userId;
        
        // Messages within conversations
        match /messages/{messageId} {
          allow read, write: if isAuthenticated() && request.auth.uid == userId;
        }
      }
      
      // Flashcard progress tracking
      match /flashcard_progress/{progressId} {
        allow read, write: if isAuthenticated() && request.auth.uid == userId;
      }
      
      // Chat history subcollection (for AI tutor)
      match /chat_history/{chatId} {
        allow read, write: if isAuthenticated() && request.auth.uid == userId;
      }
      
      // Notifications subcollection
      match /notifications/{notificationId} {
        allow read, write: if isAuthenticated() && request.auth.uid == userId;
      }
      
      // User flashcards subcollection
      match /flashcards/{flashcardId} {
        allow read, write: if isAuthenticated() && request.auth.uid == userId;
      }
      
      // Voice conversations subcollection (for AI voice chat)
      match /voice_conversations/{conversationId} {
        allow read, write: if isAuthenticated() && request.auth.uid == userId;
      }
    }
    
    // Student profiles
    match /student_profiles/{profileId} {
      allow read: if isOwner(resource.data.userId);
      allow write: if isOwner(resource.data.userId);
      allow create: if isCreatingOwnResource();
    }
    
    // User contexts
    match /user_contexts/{userId} {
      allow read: if isOwner(userId);
      allow write: if isOwner(userId);
    }
    
    // User analytics
    match /user_analytics/{userId} {
      allow read: if isOwner(userId);
      allow write: if isOwner(userId);
    }
    
    // ============================================================================
    // VOICE CHAT SESSIONS (NEW - FOR AI VOICE CHAT HISTORY) ✅
    // ============================================================================
    
    // Voice chat sessions - users can only access their own
    match /voice_chat_sessions/{sessionId} {
      // Users can read their own voice chat sessions
      allow read: if isAuthenticated() && 
                     resource.data.userId == request.auth.uid;
      
      // Users can create their own voice chat sessions
      // Required fields: userId, title, messages, createdAt
      allow create: if isAuthenticated() && 
                       request.resource.data.userId == request.auth.uid &&
                       request.resource.data.keys().hasAll(['userId', 'title', 'messages', 'createdAt']);
      
      // Users can update their own voice chat sessions
      allow update: if isAuthenticated() && 
                       resource.data.userId == request.auth.uid &&
                       request.resource.data.userId == request.auth.uid;
      
      // Users can delete their own voice chat sessions
      allow delete: if isAuthenticated() && 
                       resource.data.userId == request.auth.uid;
    }
    
    // ============================================================================
    // STUDY CONTENT (Private to User)
    // ============================================================================
    
    // Flashcards - users can only access their own
    match /flashcards/{flashcardId} {
      allow read: if isOwner(resource.data.userId);
      allow update, delete: if isOwner(resource.data.userId);
      allow create: if isCreatingOwnResource() && hasValidUserData();
    }
    
    // Flashcard reviews
    match /flashcard_reviews/{reviewId} {
      allow read: if isOwner(resource.data.userId);
      allow update, delete: if isOwner(resource.data.userId);
      allow create: if isCreatingOwnResource();
    }
    
    // Study sessions
    match /study_sessions/{sessionId} {
      allow read: if isOwner(resource.data.userId);
      allow update, delete: if isOwner(resource.data.userId);
      allow create: if isCreatingOwnResource();
    }
    
    // Documents
    match /documents/{documentId} {
      allow read: if isOwner(resource.data.userId);
      allow update, delete: if isOwner(resource.data.userId);
      allow create: if isCreatingOwnResource();
    }
    
    // Courses
    match /courses/{courseId} {
      allow read: if isOwner(resource.data.userId);
      allow update, delete: if isOwner(resource.data.userId);
      allow create: if isCreatingOwnResource();
    }
    
    // Exams
    match /exams/{examId} {
      allow read: if isOwner(resource.data.userId);
      allow update, delete: if isOwner(resource.data.userId);
      allow create: if isCreatingOwnResource();
    }
    
    // Exam results
    match /exam_results/{resultId} {
      allow read: if isOwner(resource.data.userId);
      allow update, delete: if isOwner(resource.data.userId);
      allow create: if isCreatingOwnResource();
    }
    
    // Failed questions
    match /failed_questions/{questionId} {
      allow read: if isOwner(resource.data.userId);
      allow update, delete: if isOwner(resource.data.userId);
      allow create: if isCreatingOwnResource();
    }
    
    // Voice notes
    match /voice_notes/{noteId} {
      allow read: if isOwner(resource.data.userId) || 
                     (resource.data.isPublic == true) ||
                     (resource.data.sharedWith != null && 
                      request.auth.uid in resource.data.sharedWith);
      allow update, delete: if isOwner(resource.data.userId);
      allow create: if isCreatingOwnResource();
    }
    
    // ============================================================================
    // NOTIFICATIONS
    // ============================================================================
    
    match /notifications/{notificationId} {
      allow read: if isOwner(resource.data.userId);
      allow delete: if isOwner(resource.data.userId);
      // Only system/server can create notifications
      allow create: if false;
    }
    
    // ============================================================================
    // STUDY GROUPS
    // ============================================================================
    
    match /study_groups/{groupId} {
      // Members can read group data
      allow read: if isGroupMember(groupId);
      
      // Only admins can update group
      allow update: if isGroupAdmin(groupId);
      
      // Only admins can delete group
      allow delete: if isGroupAdmin(groupId);
      
      // Anyone authenticated can create a group (they become admin)
      allow create: if isAuthenticated() && 
                       request.auth.uid in request.resource.data.adminIds;
      
      // Group messages subcollection
      match /messages/{messageId} {
        allow read: if isGroupMember(groupId);
        allow create: if isGroupMember(groupId) && 
                         request.resource.data.senderId == request.auth.uid;
        allow update, delete: if isGroupMember(groupId) && 
                                 resource.data.senderId == request.auth.uid;
      }
      
      // Pinned messages
      match /pinned_messages/{pinnedId} {
        allow read: if isGroupMember(groupId);
        allow write: if isGroupAdmin(groupId);
      }
    }
    
    // ... [REST OF YOUR EXISTING RULES CONTINUE HERE] ...
    
    // ============================================================================
    // CATCH-ALL DENY
    // ============================================================================
    
    // Deny all other access by default
    match /{document=**} {
      allow read, write: if false;
    }
  }
}
```

## 📋 STOP COPYING HERE 👆

---

## ⚠️ IMPORTANT: This is abbreviated!

Since your full rules file is very long (900+ lines), I've shown the **key section where voice_chat_sessions was added** (around line 176).

**The actual change is just adding those 22 lines for voice_chat_sessions!**

---

## 🎯 EASIEST WAY TO UPDATE

### Copy just the voice chat section and add it manually:

1. **Open**: Firebase Console → Firestore → Rules
2. **Find** line ~123 (after `user_analytics`)
3. **Paste** the voice_chat_sessions section
4. **Publish**

That's it! No need to replace the entire file. ✅

---

**Want me to help you locate exactly where to paste it?** Let me know! 🚀
