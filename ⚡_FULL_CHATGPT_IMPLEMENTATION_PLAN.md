# ⚡ FULL ChatGPT Feature Implementation - Execution Plan

**Status:** IN PROGRESS  
**Target:** 100% Production-Ready Implementation  
**Date Started:** December 24, 2025

---

## 🎯 **Implementation Order:**

### **Phase 1: Image Upload & Vision (Feature #1)**
- [ ] Add image_picker dependency
- [ ] Add camera permission to AndroidManifest.xml
- [ ] Add photo library permission to Info.plist
- [ ] Update ChatMessage model to support image uploads
- [ ] Add image picker button to chat input
- [ ] Implement Gemini Vision API integration
- [ ] Update message display to show uploaded images
- [ ] Add Firestore storage rules for images
- [ ] Update Firestore security rules
- [ ] Test full flow

### **Phase 2: Edit User Messages (Feature #2)**
- [ ] Add long-press gesture to user messages
- [ ] Create edit dialog UI
- [ ] Update AITutorProvider with updateMessage method
- [ ] Update AITutorProvider with deleteMessagesAfter method
- [ ] Implement regeneration logic
- [ ] Update Firestore rules for message updates
- [ ] Test edit & regenerate flow

### **Phase 3: Voice Output TTS (Feature #5)**
- [ ] Add flutter_tts dependency
- [ ] Add speaker icon to AI messages
- [ ] Implement TTS service
- [ ] Add pause/resume/stop controls
- [ ] Handle TTS state management
- [ ] Test voice output

### **Phase 4: Custom Instructions (Feature #6)**
- [ ] Create UserPreferences model
- [ ] Add custom instructions to settings screen
- [ ] Save to Firestore user document
- [ ] Update Gemini service to include custom instructions
- [ ] Add Firestore rules for user preferences
- [ ] Test custom instructions

### **Phase 5: Export Chat (Feature #4)**
- [ ] Add pdf and share_plus dependencies
- [ ] Create export menu in AppBar
- [ ] Implement PDF generation with formatting
- [ ] Implement TXT export
- [ ] Implement Markdown export
- [ ] Add share functionality
- [ ] Test all export formats

### **Phase 6: Conversation Search (Feature #8)**
- [ ] Add search icon to conversations list
- [ ] Create search UI
- [ ] Implement Firestore query for title search
- [ ] Implement content search (may need client-side)
- [ ] Add search indexing
- [ ] Test search functionality

### **Phase 7: Branch Conversations (Feature #3)**
- [ ] Add branch button to message context menu
- [ ] Implement conversation branching logic
- [ ] Update conversation service
- [ ] Update UI to show branch indicator
- [ ] Test branching

### **Phase 8: Suggested Prompts (Feature #7)**
- [ ] Create suggestion generation method
- [ ] Add chips below AI messages
- [ ] Implement auto-send on chip tap
- [ ] Test suggestions

### **Phase 9: Message Reactions (Feature #9)**
- [ ] Update ChatMessage model for reactions
- [ ] Add reaction picker bottom sheet
- [ ] Implement reaction storage in Firestore
- [ ] Display reactions on messages
- [ ] Test reactions

### **Phase 10: Quick Wins**
- [ ] Copy message button
- [ ] Message timestamps
- [ ] Typing indicator
- [ ] Save favorite messages

---

## 📁 **Files to Update:**

1. **pubspec.yaml** - Add dependencies
2. **android/app/src/main/AndroidManifest.xml** - Permissions
3. **ios/Runner/Info.plist** - Permissions
4. **lib/models/chat_message.dart** - Update model
5. **lib/models/user_preferences.dart** - New model for settings
6. **lib/services/gemini_service.dart** - Vision API + custom instructions
7. **lib/services/tts_service.dart** - Text-to-speech service
8. **lib/services/conversation_service.dart** - Branch + export
9. **lib/providers/ai_tutor_provider.dart** - Update/delete methods
10. **lib/screens/ai_tutor/unified_ai_chat_screen.dart** - All UI updates
11. **lib/screens/settings/settings_screen.dart** - Custom instructions
12. **firestore.rules** - Security rules
13. **firestore.indexes.json** - Search indexes

---

## 🚀 **Starting Implementation NOW!**
