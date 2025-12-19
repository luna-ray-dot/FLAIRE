# 🎯 LOW PRIORITY TASKS - Implementation Plan

**Date**: December 18, 2025  
**Status**: Ready to Begin  
**Prerequisites**: ✅ All HIGH and MEDIUM priority tasks complete

---

## 📊 **CURRENT PROJECT STATUS**

```
High Priority:    6/6   (100%) ████████████████████ ✅
Medium Priority: 24/24  (100%) ████████████████████ ✅
Low Priority:     0/6   (0%)   ░░░░░░░░░░░░░░░░░░░░ ⏳
```

**Overall Completion**: 30/36 tasks (83.3%)

---

## 📋 **LOW PRIORITY TASK LIST**

### **Overview:**
Low priority tasks represent polish, enhancements, and nice-to-have features that improve the overall user experience but are not critical for core functionality.

---

## 🎨 **TASK #1: Custom Profile Themes**

### **Description:**
Allow users to customize their profile appearance with themes, colors, and visual styles.

### **Features:**
- [ ] Theme selector UI
- [ ] Predefined theme collection (Dark, Light, Ocean, Forest, Sunset, etc.)
- [ ] Custom color picker
- [ ] Background gradient options
- [ ] Preview before applying
- [ ] Save theme preferences to Firestore
- [ ] Apply theme across profile views

### **Technical Requirements:**
```dart
// lib/models/profile_theme.dart
class ProfileTheme {
  final String id;
  final String name;
  final Color primaryColor;
  final Color secondaryColor;
  final Color backgroundColor;
  final Gradient? backgroundGradient;
  final bool isDark;
}

// lib/services/profile_theme_service.dart
class ProfileThemeService {
  Future<List<ProfileTheme>> getAvailableThemes();
  Future<void> applyTheme(String userId, String themeId);
  Future<ProfileTheme?> getUserTheme(String userId);
  Future<void> createCustomTheme(String userId, ProfileTheme theme);
}
```

### **UI Components:**
- Theme selector screen (`lib/screens/profile/theme_selector_screen.dart`)
- Theme preview widget (`lib/widgets/profile/theme_preview_widget.dart`)
- Custom color picker dialog

### **Estimated Time:** 6-8 hours
### **Priority:** LOW - Nice to have
### **Dependencies:** None

---

## 📅 **TASK #2: Group Events Calendar**

### **Description:**
Add a calendar view for group events, study sessions, and important dates.

### **Features:**
- [ ] Calendar widget integration
- [ ] Event creation UI
- [ ] Event types (Study session, Exam, Meeting, Tournament)
- [ ] RSVP functionality
- [ ] Event reminders/notifications
- [ ] Recurring events support
- [ ] Export to device calendar (Google Calendar, iCal)
- [ ] Group event feed

### **Technical Requirements:**
```dart
// lib/models/group_event.dart
class GroupEvent {
  final String id;
  final String groupId;
  final String title;
  final String description;
  final DateTime startTime;
  final DateTime endTime;
  final EventType type;
  final List<String> attendees;
  final List<String> rsvpYes;
  final List<String> rsvpNo;
  final List<String> rsvpMaybe;
  final String? location;
  final bool isRecurring;
  final RecurrenceRule? recurrenceRule;
}

// lib/services/group_events_service.dart
class GroupEventsService {
  Future<List<GroupEvent>> getGroupEvents(String groupId);
  Future<void> createEvent(GroupEvent event);
  Future<void> updateEvent(String eventId, GroupEvent event);
  Future<void> deleteEvent(String eventId);
  Future<void> rsvpToEvent(String eventId, String userId, RsvpStatus status);
  Stream<List<GroupEvent>> watchGroupEvents(String groupId);
}
```

### **UI Components:**
- Group calendar screen (`lib/screens/groups/group_calendar_screen.dart`)
- Event creation sheet (`lib/widgets/groups/event_creation_sheet.dart`)
- Calendar event card (`lib/widgets/groups/calendar_event_card.dart`)
- RSVP button widget

### **Dependencies:**
- `table_calendar` package for calendar UI
- `add_2_calendar` package for device calendar export (already in pubspec)

### **Estimated Time:** 8-10 hours
### **Priority:** LOW - Enhances group engagement
### **Complexity:** Medium-High

---

## 💰 **TASK #3: Bundle Discounts**

### **Description:**
Allow marketplace sellers to create bundles of multiple items with discounted pricing.

### **Features:**
- [ ] Bundle creation UI for sellers
- [ ] Multi-item selection
- [ ] Discount percentage/fixed amount
- [ ] Bundle preview for buyers
- [ ] Bundle analytics (sales, revenue)
- [ ] "Frequently Bought Together" suggestions
- [ ] Time-limited bundle offers
- [ ] Bundle badge in marketplace

### **Technical Requirements:**
```dart
// lib/models/item_bundle.dart
class ItemBundle {
  final String id;
  final String sellerId;
  final String title;
  final String description;
  final List<String> itemIds;
  final double originalPrice;
  final double bundlePrice;
  final double discountPercentage;
  final int purchaseCount;
  final DateTime? expiresAt;
  final String? imageUrl;
  final bool isActive;
}

// lib/services/bundle_service.dart
class BundleService {
  Future<List<ItemBundle>> getAvailableBundles();
  Future<ItemBundle> createBundle(ItemBundle bundle);
  Future<void> updateBundle(String bundleId, ItemBundle bundle);
  Future<void> deleteBundle(String bundleId);
  Future<void> purchaseBundle(String bundleId, String buyerId);
  Future<List<ItemBundle>> getSellerBundles(String sellerId);
}
```

### **UI Components:**
- Bundle creation screen (`lib/screens/marketplace/bundle_creation_screen.dart`)
- Bundle card widget (`lib/widgets/marketplace/bundle_card_widget.dart`)
- Bundle details sheet (`lib/widgets/marketplace/bundle_details_sheet.dart`)
- Bundle analytics tab in seller dashboard

### **Integration Points:**
- Extend `seller_dashboard_screen.dart` with bundles tab
- Add bundle section to marketplace browse
- Update item preview to show "Part of bundles"

### **Estimated Time:** 10-12 hours
### **Priority:** LOW - Revenue enhancement
### **Complexity:** Medium-High

---

## 👀 **TASK #4: Battle Spectator Mode**

### **Description:**
Allow users to watch ongoing battles as spectators with real-time updates.

### **Features:**
- [ ] Spectator lobby (browse ongoing battles)
- [ ] Real-time battle stream
- [ ] Spectator chat (optional)
- [ ] Spectator count display
- [ ] Battle highlights reel
- [ ] Follow specific players
- [ ] Spectator achievements
- [ ] Share battle to friends

### **Technical Requirements:**
```dart
// lib/models/spectator_session.dart
class SpectatorSession {
  final String id;
  final String battleId;
  final String spectatorId;
  final DateTime joinedAt;
  final bool isChatEnabled;
}

// lib/services/spectator_service.dart
class SpectatorService {
  Future<List<Battle>> getSpectableBattles();
  Future<void> joinAsspectator(String battleId, String spectatorId);
  Future<void> leaveSpectator(String battleId, String spectatorId);
  Stream<Battle> watchBattle(String battleId);
  Future<int> getSpectatorCount(String battleId);
  Future<List<String>> getSpectators(String battleId);
}
```

### **UI Components:**
- Spectator lobby screen (`lib/screens/battle/spectator_lobby_screen.dart`)
- Live battle view (read-only) (`lib/screens/battle/spectator_battle_view.dart`)
- Spectator chat widget (`lib/widgets/battle/spectator_chat_widget.dart`)
- Battle highlight card

### **Integration Points:**
- Add "Watch Battles" button to battle main screen
- Show spectator count in ongoing battles
- Update battle service to support spectator streams

### **Estimated Time:** 12-15 hours
### **Priority:** LOW - Fun feature for engagement
### **Complexity:** High (requires WebRTC or similar)

---

## 🤖 **TASK #5: Friend Suggestions AI**

### **Description:**
Use AI/ML to suggest potential friends based on shared interests, study patterns, and mutual connections.

### **Features:**
- [ ] Similarity algorithm based on:
  - Shared subjects
  - Similar study schedules
  - Mutual friends
  - Group memberships
  - Battle history (similar skill level)
  - Learning pace
- [ ] Smart suggestion cards
- [ ] "Why we matched" explanation
- [ ] One-tap friend request
- [ ] Refresh suggestions
- [ ] Hide/dismiss suggestions
- [ ] Suggestion feedback (improve algorithm)

### **Technical Requirements:**
```dart
// lib/models/friend_suggestion.dart
class FriendSuggestion {
  final String userId;
  final String userName;
  final String? photoUrl;
  final double matchScore;
  final List<SuggestionReason> reasons;
  final int mutualFriendCount;
  final List<String> sharedInterests;
}

enum SuggestionReason {
  sharedSubjects,
  mutualFriends,
  sameGroups,
  similarSkillLevel,
  similarSchedule,
}

// lib/services/friend_suggestion_service.dart
class FriendSuggestionService {
  Future<List<FriendSuggestion>> getSuggestions(String userId);
  Future<void> dismissSuggestion(String userId, String suggestedUserId);
  Future<void> provideFeedback(String userId, String suggestedUserId, bool helpful);
  Future<double> calculateMatchScore(String userId1, String userId2);
}
```

### **Algorithm Approach:**
```dart
// Pseudo-algorithm for match scoring
double calculateMatchScore(User user1, User user2) {
  double score = 0.0;
  
  // Shared subjects (30% weight)
  score += calculateSharedSubjectsScore(user1, user2) * 0.3;
  
  // Mutual friends (25% weight)
  score += calculateMutualFriendsScore(user1, user2) * 0.25;
  
  // Similar study patterns (20% weight)
  score += calculateStudyPatternScore(user1, user2) * 0.2;
  
  // Group overlap (15% weight)
  score += calculateGroupOverlapScore(user1, user2) * 0.15;
  
  // Skill level proximity (10% weight)
  score += calculateSkillProximityScore(user1, user2) * 0.1;
  
  return score;
}
```

### **UI Components:**
- Friend suggestions screen (`lib/screens/social/friend_suggestions_screen.dart`)
- Suggestion card widget (`lib/widgets/social/suggestion_card_widget.dart`)
- Match reason chips
- Suggestion feedback sheet

### **Integration Points:**
- Add to social/friends tab
- Show in notifications ("3 new friend suggestions!")
- Add to home screen widget

### **Estimated Time:** 10-14 hours
### **Priority:** LOW - Nice social enhancement
### **Complexity:** Medium-High (requires ML/algorithm work)

---

## 📊 **TASK #6: Advanced Analytics**

### **Description:**
Provide detailed analytics and insights for users about their study patterns, progress, and performance.

### **Features:**
- [ ] Comprehensive analytics dashboard
- [ ] Study time heatmap (by day/hour)
- [ ] Subject performance trends
- [ ] Retention rate graphs
- [ ] Learning velocity metrics
- [ ] Comparative analytics (vs. average user)
- [ ] Goal tracking and predictions
- [ ] Export analytics reports (PDF/CSV)
- [ ] Weekly/monthly summary emails
- [ ] Achievement milestones
- [ ] Weakness identification
- [ ] Study recommendations based on data

### **Analytics Categories:**

#### **1. Study Time Analytics**
- Total study hours (daily/weekly/monthly)
- Study sessions breakdown
- Peak study hours
- Study streak analysis
- Average session duration
- Study consistency score

#### **2. Performance Analytics**
- Subject-wise accuracy
- Improvement rate over time
- Strong vs. weak topics
- Quiz performance trends
- Battle win rate
- Ranking progression

#### **3. Content Analytics**
- Flashcards reviewed
- Decks completed
- Documents uploaded
- Notes created
- Practice sessions
- Courses enrolled

#### **4. Social Analytics**
- Group participation
- Battle statistics
- Friend interactions
- Marketplace activity
- Community engagement score

### **Technical Requirements:**
```dart
// lib/models/user_analytics.dart
class UserAnalytics {
  final String userId;
  final StudyTimeAnalytics studyTime;
  final PerformanceAnalytics performance;
  final ContentAnalytics content;
  final SocialAnalytics social;
  final DateTime generatedAt;
}

class StudyTimeAnalytics {
  final int totalMinutesThisWeek;
  final int totalMinutesThisMonth;
  final List<DailyStudyData> dailyData;
  final List<HourlyStudyData> hourlyDistribution;
  final int currentStreak;
  final int longestStreak;
  final double averageSessionMinutes;
}

// lib/services/analytics_service.dart
class AnalyticsService {
  Future<UserAnalytics> getUserAnalytics(String userId, {
    DateTime? startDate,
    DateTime? endDate,
  });
  
  Future<Map<String, dynamic>> getStudyTimeAnalytics(String userId);
  Future<Map<String, dynamic>> getPerformanceAnalytics(String userId);
  Future<Map<String, dynamic>> getContentAnalytics(String userId);
  Future<Map<String, dynamic>> getSocialAnalytics(String userId);
  
  Future<void> trackStudySession(String userId, Duration duration, String subject);
  Future<void> trackQuizCompletion(String userId, String subject, double score);
  Future<void> trackBattle(String userId, bool won, int score);
  
  Future<List<StudyInsight>> getInsights(String userId);
  Future<List<StudyRecommendation>> getRecommendations(String userId);
}
```

### **UI Components:**
- Analytics dashboard screen (`lib/screens/analytics/analytics_dashboard_screen.dart`)
- Study time heatmap widget (`lib/widgets/analytics/study_heatmap_widget.dart`)
- Performance graph widget (`lib/widgets/analytics/performance_graph_widget.dart`)
- Insights card widget (`lib/widgets/analytics/insight_card_widget.dart`)
- Analytics summary widget (for home screen)

### **Visualization Libraries:**
- `fl_chart` (already in project) for graphs
- Custom heatmap implementation
- Progress bars and radial charts

### **Integration Points:**
- Add analytics tab to main navigation
- Show summary cards in profile
- Include insights in dashboard
- Analytics sharing (social media, friends)

### **Estimated Time:** 15-20 hours
### **Priority:** LOW - Power user feature
### **Complexity:** High (requires data aggregation and visualization)

---

## 📊 **IMPLEMENTATION PRIORITY ORDER**

Based on complexity, value, and dependencies:

### **Phase 1 (Quickest Wins):**
1. **Custom Profile Themes** (6-8 hours) - Simple, high visual impact
   - Start here for quick user-facing enhancement

### **Phase 2 (Medium Complexity):**
2. **Friend Suggestions AI** (10-14 hours) - Improves engagement
3. **Bundle Discounts** (10-12 hours) - Revenue potential

### **Phase 3 (Higher Complexity):**
4. **Group Events Calendar** (8-10 hours) - Requires external packages
5. **Battle Spectator Mode** (12-15 hours) - Requires real-time streaming

### **Phase 4 (Most Complex):**
6. **Advanced Analytics** (15-20 hours) - Data-intensive, requires visualization

**Total Estimated Time**: 61-79 hours (approximately 2-3 weeks)

---

## 🎯 **SUCCESS CRITERIA**

### **For Each Task:**
- [ ] Feature fully implemented with all sub-features
- [ ] UI components created and integrated
- [ ] Services implemented with Firestore integration
- [ ] Error handling and loading states
- [ ] User testing completed
- [ ] Documentation created
- [ ] 0 compilation errors
- [ ] 0 warnings
- [ ] Production ready

### **Overall Low Priority Completion:**
- [ ] All 6 tasks implemented (0/6 → 6/6)
- [ ] Low Priority progress: 0% → 100%
- [ ] Overall project: 83.3% → 100%
- [ ] Full production deployment ready

---

## 🚀 **GETTING STARTED**

### **Step 1: Choose a Task**
Recommendation: Start with **Custom Profile Themes** (quickest win)

### **Step 2: Create Feature Branch**
```bash
git checkout -b feature/custom-profile-themes
```

### **Step 3: Implementation Pattern**
1. Create models (`lib/models/`)
2. Create services (`lib/services/`)
3. Create UI screens (`lib/screens/`)
4. Create widgets (`lib/widgets/`)
5. Integrate with existing code
6. Test thoroughly
7. Document

### **Step 4: Verification**
- Run `flutter analyze` (ensure 0 errors)
- Manual testing
- Create documentation

### **Step 5: Commit & Continue**
```bash
git add .
git commit -m "feat: implement custom profile themes"
git push origin feature/custom-profile-themes
```

---

## 📝 **NOTES**

### **Technical Considerations:**
- All features should follow existing architectural patterns
- Use Provider for state management
- Integrate with existing Firestore collections
- Maintain consistent UI/UX with current app design
- Include proper error handling and loading states

### **User Experience:**
- All features should be intuitive and easy to use
- Include onboarding/tooltips for complex features
- Provide visual feedback for all actions
- Ensure mobile responsiveness

### **Performance:**
- Optimize database queries
- Implement pagination where needed
- Cache frequently accessed data
- Lazy load heavy resources

---

## 🎉 **MILESTONE: 100% COMPLETION**

Upon completing all 6 low priority tasks:

```
╔══════════════════════════════════════════════════════════╗
║                                                          ║
║         🎊 100% PROJECT COMPLETION! 🎊                   ║
║                                                          ║
║         ALL 36 TASKS COMPLETE                            ║
║         HIGH: 6/6 ✅                                     ║
║         MEDIUM: 24/24 ✅                                 ║
║         LOW: 6/6 ✅                                      ║
║                                                          ║
║         READY FOR PRODUCTION LAUNCH! 🚀                  ║
║                                                          ║
╚══════════════════════════════════════════════════════════╝
```

---

## 📅 **TIMELINE ESTIMATE**

- **Week 1**: Tasks #1-2 (Custom Themes, Friend Suggestions)
- **Week 2**: Tasks #3-4 (Bundle Discounts, Group Events)
- **Week 3**: Tasks #5-6 (Spectator Mode, Advanced Analytics)
- **Week 4**: Testing, polish, documentation, deployment

---

## 🎯 **READY TO BEGIN?**

**Current Status**: ✅ All prerequisites complete (HIGH & MEDIUM done)  
**Next Action**: Choose which low priority task to implement first  
**Recommendation**: Start with **Custom Profile Themes** for quick win  

**Command to proceed:**
```
"Let's implement Task #1: Custom Profile Themes"
```

Or choose any other task from the list!

---

**Document Created**: December 18, 2025  
**Status**: 📋 Planning Phase  
**Ready for**: 🚀 Implementation
