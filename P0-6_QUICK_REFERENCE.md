# P0-6: Surrender & Rematch - Quick Reference

**Status:** 📋 Audit Complete - Ready to Implement  
**Estimated Time:** 1.5-2 hours  
**Files to Modify:** 4 files  
**Risk Level:** 🟢 LOW  

---

## 📊 Infrastructure Status

### Rematch Feature: 🟡 50% Complete
- ✅ Button exists (Line 1272 in results screen)
- ✅ `BattleInvitationService` ready
- ✅ Notification system ready
- ❌ Logic incomplete (just navigates to wizard)

### Surrender Feature: 🔴 0% Complete
- ❌ No UI, no service method, no model fields
- ✅ Dialog pattern exists (`_leaveBattle()`)
- ✅ Rewards service ready

---

## 🎯 Implementation Plan

### Phase 1: Surrender (45-60 min)

**Step 1.1: Model** (10 min) - `/lib/models/enhanced_battle.dart`
```dart
class BattleParticipant {
  final bool hasSurrendered;      // ADD
  final DateTime? surrenderedAt;  // ADD
}
```

**Step 1.2: Service** (20 min) - `/lib/services/enhanced_battle_service.dart`
```dart
Future<bool> surrenderBattle(String battleId, String userId) async {
  // 1. Mark user surrendered
  // 2. Award 25% XP/coins
  // 3. Complete battle if all finished
}
```

**Step 1.3: UI** (20 min) - `/lib/screens/battle/enhanced_battle_screen.dart`
```dart
// Add surrender button to _buildActionButtons()
// Add _showSurrenderDialog()
// Add _surrenderBattle() handler
```

### Phase 2: Rematch (30-45 min)

**Step 2.1: Imports** (2 min) - `/lib/screens/battle/enhanced_battle_results_screen.dart`
```dart
import '../../services/battle_invitation_service.dart';
import 'waiting_room_screen.dart';
```

**Step 2.2: Logic** (35 min) - Same file
```dart
Future<void> _rematch(EnhancedBattle battle) async {
  // 1. Show confirmation dialog
  // 2. Create new battle (same settings)
  // 3. Send invitations via BattleInvitationService
  // 4. Navigate to waiting room
}
```

### Phase 3: Testing (15-20 min)
- Surrender flow
- Rematch flow
- Edge cases

---

## 📁 Files

### To Modify (4)
1. `/lib/models/enhanced_battle.dart` (1,199 lines)
2. `/lib/services/enhanced_battle_service.dart` (1,505 lines)
3. `/lib/screens/battle/enhanced_battle_screen.dart` (1,493 lines)
4. `/lib/screens/battle/enhanced_battle_results_screen.dart` (1,456 lines)

### Ready to Use (5)
1. ✅ `/lib/services/battle_invitation_service.dart` - Invitations
2. ✅ `/lib/services/enhanced_gamification_service.dart` - Rewards
3. ✅ `/lib/services/notification_service.dart` - Notifications
4. ✅ `/lib/screens/battle/waiting_room_screen.dart` - Navigation target
5. ✅ `/lib/models/battle_invitation.dart` - Data model

---

## 🎮 User Flows

### Surrender
```
Battle Screen → Surrender Button → Confirm Dialog → 
Service → Mark Surrendered → Award 25% Rewards → 
Results Screen (shows surrender status)
```

### Rematch
```
Results Screen → Rematch Button → Confirm Dialog → 
Create Battle → Send Invitations → 
Waiting Room (creator) + Notifications (opponents)
```

---

## 📊 Database Changes

```json
battles/{battleId}
├─ participants[].hasSurrendered: bool      (NEW)
├─ participants[].surrenderedAt: timestamp  (NEW)

battles/{battleId}/results/{userId}
├─ hasSurrendered: bool                     (NEW)
├─ surrenderedAt: timestamp                 (NEW)
├─ xpEarned: 10 (25% of normal)
└─ coinsEarned: 5 (25% of normal)

battle_invitations/{invitationId}           (EXISTS)
└─ (No changes needed)
```

---

## ✅ Success Criteria

### Surrender
- [x] Surrender button visible in active battle
- [x] Confirmation dialog shows consequences
- [x] Awards 25% XP/coins (75% penalty)
- [x] Marks participant as surrendered
- [x] Auto-completes battle if all finished
- [x] Navigates to results
- [x] Results show surrender status

### Rematch
- [x] Rematch button in results
- [x] Confirmation lists opponents
- [x] Creates new battle (same settings)
- [x] Sends invitations to all
- [x] In-app notifications sent
- [x] Push notifications queued
- [x] Navigates to waiting room

---

## 📈 Progress

**P0 Features:**
- ✅ P0-1: Private Code UX - 100%
- ✅ P0-2: Battle Discovery - 100%
- ✅ P0-3: Fair Play & Routing - 100%
- ✅ P0-4: Battle History - 100%
- ✅ P0-5: Rewards Integration - 100%
- ⏳ P0-6: Surrender & Rematch - 0% (NEXT)

**Overall P0:** 83% → 100% after P0-6

---

## 🎯 Key Integration Points

### Surrender Rewards
```dart
final gamificationService = EnhancedGamificationService();
await gamificationService.awardCoins(5, 'Battle Surrender');
// 75% penalty: normal ~20 coins → surrender 5 coins
```

### Rematch Invitations
```dart
final invitationService = BattleInvitationService();
await invitationService.sendInvitation(
  battleId: newBattleId,
  recipientIds: opponentIds,
  message: 'Rematch challenge! 🎮',
);
```

### Navigation
```dart
// After surrender
Navigator.pushReplacement(context, MaterialPageRoute(
  builder: (context) => EnhancedBattleResultsScreen(battleId: battleId),
));

// After rematch
Navigator.pushReplacement(context, MaterialPageRoute(
  builder: (context) => WaitingRoomScreen(battleId: newBattleId),
));
```

---

## ⚠️ Edge Cases to Test

1. **Multiple Surrenders:** All players surrender simultaneously
2. **Surrender + Complete:** Some surrender, some complete normally
3. **Rematch Declined:** Opponent declines invitation
4. **Offline Opponents:** Send invitations to offline users
5. **Solo Battle:** Rematch with no opponents

---

## 📝 Documentation References

- **Full Audit:** `P0-6_SURRENDER_REMATCH_AUDIT.md` (15KB, comprehensive)
- **Visual Summary:** `P0-6_AUDIT_VISUAL_SUMMARY.txt` (ASCII art diagrams)
- **Quick Ref:** This file (you are here)

---

**Next Action:** Await user approval → Begin Phase 1 (Surrender)

**Status:** 🟢 READY TO IMPLEMENT  
**Confidence:** Very High (90% infrastructure exists)
