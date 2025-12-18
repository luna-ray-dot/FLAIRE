# 🎯 HIGH PRIORITY ENHANCEMENTS - IMPLEMENTATION PLAN

**Started:** December 18, 2025  
**Status:** In Progress  
**Goal:** Implement user-facing enhancements for better UX

---

## 📋 IMPLEMENTATION QUEUE

### Phase 1: Social Features (30 minutes)
1. ✅ Online status indicator
2. ✅ Friend request expiration
3. ✅ Activity feed pagination
4. ✅ Notification preferences

### Phase 2: Group Features (30 minutes)
5. ⏳ Group invite system
6. ⏳ Group search
7. ⏳ Group activity digest
8. ⏳ Group announcements

### Phase 3: Marketplace Features (30 minutes)
9. ⏳ Purchase history UI
10. ⏳ Seller dashboard
11. ⏳ Item preview
12. ⏳ Bundle discounts

### Phase 4: UI Improvements (30 minutes)
13. ⏳ Battle timeout UI
14. ⏳ Connection status indicator
15. ⏳ Empty states
16. ⏳ Loading states

---

## 🔄 CURRENT TASK: Phase 1 - Social Features

### 1. Online Status Indicator

**Implementation:**
- Add presence system to SocialServiceFirestore
- Update presence on app lifecycle changes
- Display online/offline indicators in UI
- Show "last seen" timestamps

**Files to Modify:**
- `lib/services/social_service_firestore.dart` - Add presence methods
- `lib/screens/social/friends_screen.dart` - Add status indicators
- `lib/widgets/user_avatar.dart` - Add online badge

**Firestore:**
- Collection: `user_presence/{userId}`
- Fields: `online`, `lastSeen`, `status` (online/away/busy/offline)

---

### 2. Friend Request Expiration

**Implementation:**
- Add expiration field to friend requests
- Create background job to expire old requests
- Auto-reject requests after 30 days

**Files to Modify:**
- `lib/services/social_service_firestore.dart` - Add expiration logic
- Firebase Cloud Functions - Scheduled cleanup job

---

### 3. Activity Feed Pagination

**Implementation:**
- Convert getActivityFeed to use pagination
- Implement infinite scroll in UI
- Cache loaded posts

**Files to Modify:**
- `lib/services/social_service_firestore.dart` - Add pagination params
- `lib/screens/social/activity_feed_screen.dart` - Infinite scroll

---

### 4. Notification Preferences

**Implementation:**
- Create NotificationPreferences model
- Add preferences UI in settings
- Filter notifications based on preferences

**Files to Create:**
- `lib/models/notification_preferences.dart`
- `lib/screens/settings/notification_preferences_screen.dart`

**Files to Modify:**
- `lib/services/notifications/notification_service.dart` - Check preferences

---

*Starting with Online Status Indicator...*
