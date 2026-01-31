# 🚀 FLASHCARD GESTURE IMPLEMENTATION - IN PROGRESS

## ✅ CONFIRMED SPECIFICATIONS

### **Gesture Map:**
1. **TAP SCREEN** → Flip FRONT ↔ BACK (concept ↔ question)
   - Front = Concept/Learning content
   - Back = Question with answer options
   - Does NOT advance to next card
   
2. **SWIPE LEFT** → Next card (ONLY if answered correctly)
   - Locked if wrong answer or unanswered
   - Shows lock icon 🔒 if disabled
   
3. **SWIPE RIGHT** → Previous card
   - Max 3 cards back
   - Disabled on first card
   
4. **LONG PRESS** → Detailed explanation modal

5. **HINT BUTTON** → Top-left of question (already implemented)

### **Auto-Navigation:**
- ✅ Correct answer → Wait 1.5s → Auto-swipe to next
- ❌ Wrong answer → Stay on card, swipe left locked

---

## 📋 IMPLEMENTATION CHECKLIST

### Phase 1: Core Gesture Detection ⏳
- [ ] Add horizontal drag detection
- [ ] Calculate swipe velocity and direction
- [ ] Determine swipe threshold (30% screen width)
- [ ] Add long press detection
- [ ] Prevent tap from triggering swipe

### Phase 2: Swipe Validation Logic ⏳
- [ ] Track answer correctness state
- [ ] Enable/disable swipe left based on answer
- [ ] Show lock indicator when disabled
- [ ] Add first card / last card checks

### Phase 3: Animations ⏳
- [ ] Slide left animation (next card)
- [ ] Slide right animation (previous card)
- [ ] Bounce back animation (cancelled swipe)
- [ ] Shake animation (wrong answer)
- [ ] Checkmark animation (correct answer)

### Phase 4: Auto-Navigation ⏳
- [ ] 1.5s delay after correct answer
- [ ] Auto-swipe to next card
- [ ] Allow manual interrupt
- [ ] Lock gestures during XP animation

### Phase 5: Visual Feedback ⏳
- [ ] Swipe direction indicators
- [ ] Lock icon for disabled swipe
- [ ] Progress bar during swipe
- [ ] Toast messages for edge cases

### Phase 6: Haptic Feedback ⏳
- [ ] Light impact on swipe right
- [ ] Medium impact on swipe left
- [ ] Success pattern (correct answer)
- [ ] Error pattern (wrong answer)
- [ ] Locked gesture feedback

---

## 🛠️ FILES TO MODIFY

1. **lib/widgets/universal/universal_question_flashcard.dart**
   - Add GestureDetector wrapper
   - Add drag tracking state
   - Handle tap vs swipe distinction
   - Add long press handler

2. **lib/widgets/universal/universal_flashcard_deck.dart**
   - Add swipe callbacks
   - Manage card navigation
   - Track answer correctness
   - Handle auto-advance timer

3. **lib/screens/study/flashcard_session_screen.dart**
   - Connect gestures to navigation
   - Manage session state
   - Handle edge cases (first/last card)

---

## 🎯 STARTING WITH...

Creating a new swipeable wrapper widget that will handle all gesture detection without breaking existing functionality.

**Status:** 🏗️ In Progress
**Started:** January 31, 2026
