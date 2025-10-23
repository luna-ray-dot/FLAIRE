#!/usr/bin/env python3
"""
Generate basic sounds using system tools
This creates simple beep sounds for immediate functionality
"""

import os
import subprocess
import sys
from pathlib import Path

def generate_beep_sound(file_path, frequency=440, duration=0.1):
    """Generate a simple beep sound using system tools."""
    try:
        # Try using sox (if available)
        subprocess.run([
            'sox', '-n', str(file_path),
            'synth', str(duration), 'sine', str(frequency)
        ], check=True, capture_output=True)
        return True
    except (subprocess.CalledProcessError, FileNotFoundError):
        try:
            # Try using ffmpeg
            subprocess.run([
                'ffmpeg', '-f', 'lavfi', '-i', 
                f'sine=frequency={frequency}:duration={duration}',
                '-y', str(file_path)
            ], check=True, capture_output=True)
            return True
        except (subprocess.CalledProcessError, FileNotFoundError):
            return False

def create_basic_sounds():
    """Create basic sound files with different tones."""
    print("🎵 Generating basic sounds...")
    
    sounds_dir = Path("assets/sounds")
    
    # Sound configurations: (frequency, duration)
    sound_configs = {
        'ui/button_tap.mp3': (800, 0.05),
        'ui/button_confirm.mp3': (1000, 0.1),
        'ui/button_cancel.mp3': (400, 0.1),
        'ui/menu_open.mp3': (600, 0.08),
        'ui/menu_close.mp3': (500, 0.08),
        'ui/page_turn.mp3': (700, 0.06),
        
        'flashcard/card_flip.mp3': (900, 0.07),
        'flashcard/card_flip_back.mp3': (800, 0.07),
        'flashcard/correct_answer.mp3': (1200, 0.15),
        'flashcard/incorrect_answer.mp3': (300, 0.2),
        'flashcard/session_complete.mp3': (1000, 0.3),
        
        'battle/battle_start.mp3': (800, 0.5),
        'battle/battle_end.mp3': (600, 0.4),
        'battle/battle_win.mp3': (1200, 0.6),
        'battle/battle_lose.mp3': (300, 0.5),
        'battle/countdown_tick.mp3': (1000, 0.1),
        
        'achievement/achievement_unlock.mp3': (1200, 0.4),
        'achievement/level_up.mp3': (1000, 0.5),
        'achievement/xp_gain.mp3': (800, 0.1),
        
        'notification/notification.mp3': (800, 0.2),
        'study/focus_start.mp3': (600, 0.3),
        'study/focus_end.mp3': (500, 0.3),
    }
    
    success_count = 0
    total_count = len(sound_configs)
    
    for sound_path, (frequency, duration) in sound_configs.items():
        full_path = sounds_dir / sound_path
        full_path.parent.mkdir(parents=True, exist_ok=True)
        
        if generate_beep_sound(full_path, frequency, duration):
            print(f"  ✅ Generated: {sound_path} ({frequency}Hz, {duration}s)")
            success_count += 1
        else:
            print(f"  ❌ Failed: {sound_path}")
    
    print(f"\n📊 Generated {success_count}/{total_count} sounds")
    
    if success_count > 0:
        print("✅ Basic sounds generated successfully!")
        print("🎵 You now have working sound effects in the app!")
    else:
        print("❌ Could not generate sounds (missing sox/ffmpeg)")
        print("💡 The app will still work with haptic feedback")

def main():
    print("🎵 FLAIRE Basic Sound Generator")
    print("=" * 35)
    
    if len(sys.argv) > 1 and sys.argv[1] == '--generate':
        create_basic_sounds()
    else:
        print("Usage: python3 scripts/generate_basic_sounds.py --generate")
        print("\nThis will generate simple beep sounds for immediate functionality.")
        print("Requires 'sox' or 'ffmpeg' to be installed on your system.")

if __name__ == "__main__":
    main()
