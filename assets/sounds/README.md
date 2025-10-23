# Sound Assets for FLAIRE App

This directory contains all the sound effects used throughout the FLAIRE app. The sounds are organized by category for easy management.

## Required Sound Files

### UI Sounds (`ui/`)
- `button_tap.mp3` - Light tap sound for button presses
- `button_confirm.mp3` - Confirmation sound for confirm actions
- `button_cancel.mp3` - Cancel sound for cancel actions
- `menu_open.mp3` - Sound when opening menus/drawers
- `menu_close.mp3` - Sound when closing menus/drawers
- `page_turn.mp3` - Sound for page navigation
- `swipe.mp3` - Sound for swipe gestures
- `scroll.mp3` - Sound for scrolling (optional)

### Flashcard Sounds (`flashcard/`)
- `card_flip.mp3` - Sound when flipping card from question to answer
- `card_flip_back.mp3` - Sound when flipping card from answer to question
- `correct_answer.mp3` - Positive sound for correct answers
- `incorrect_answer.mp3` - Negative sound for incorrect answers
- `card_complete.mp3` - Sound when completing a flashcard
- `session_start.mp3` - Sound when starting a study session
- `session_complete.mp3` - Sound when completing a study session

### Battle Sounds (`battle/`)
- `battle_start.mp3` - Epic sound when battle begins
- `battle_end.mp3` - Sound when battle ends
- `battle_win.mp3` - Victory sound for winning battles
- `battle_lose.mp3` - Defeat sound for losing battles
- `battle_tie.mp3` - Sound for tied battles
- `countdown_tick.mp3` - Sound for countdown timer
- `time_warning.mp3` - Warning sound when time is running out

### Achievement Sounds (`achievement/`)
- `achievement_unlock.mp3` - Sound when unlocking achievements
- `level_up.mp3` - Sound when leveling up
- `xp_gain.mp3` - Sound when gaining XP
- `streak_milestone.mp3` - Sound for streak milestones
- `badge_earned.mp3` - Sound when earning badges

### Notification Sounds (`notification/`)
- `notification.mp3` - General notification sound
- `study_reminder.mp3` - Sound for study reminders
- `exam_alert.mp3` - Sound for exam notifications
- `battle_invite.mp3` - Sound for battle invitations

### Study Sounds (`study/`)
- `focus_start.mp3` - Sound when starting focus mode
- `focus_end.mp3` - Sound when ending focus mode
- `break_start.mp3` - Sound when starting break
- `break_end.mp3` - Sound when ending break
- `goal_complete.mp3` - Sound when completing study goals

## Sound File Specifications

- **Format**: MP3
- **Quality**: 44.1kHz, 16-bit
- **Duration**: 0.1-2.0 seconds (most sounds should be short)
- **Volume**: Normalized to prevent clipping
- **File Size**: Keep under 100KB per file for app performance

## Implementation Notes

- All sounds are loaded through the SoundService
- Sounds can be enabled/disabled through settings
- Volume can be controlled globally
- Haptic feedback is synchronized with sound effects
- Sounds are categorized for easy management

## Creating Sound Files

To create these sound files, you can:

1. **Record your own sounds** using a microphone
2. **Use royalty-free sound libraries** like:
   - Freesound.org
   - Zapsplat.com
   - Adobe Audition sound library
   - GarageBand (for iOS users)
3. **Generate sounds** using AI tools like:
   - Mubert
   - AIVA
   - Soundraw

## Testing

Use the Sound Settings screen in the app to test all sounds and ensure they work properly across different devices and platforms.
