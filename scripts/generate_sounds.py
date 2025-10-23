#!/usr/bin/env python3
"""
Sound Generation Script for FLAIRE App
This script creates placeholder sound files and provides options to generate real sounds.
"""

import os
import sys
import subprocess
from pathlib import Path

# Sound categories and their required files
SOUND_CATEGORIES = {
    'ui': [
        'button_tap.mp3',
        'button_confirm.mp3', 
        'button_cancel.mp3',
        'menu_open.mp3',
        'menu_close.mp3',
        'page_turn.mp3',
        'swipe.mp3',
        'scroll.mp3'
    ],
    'flashcard': [
        'card_flip.mp3',
        'card_flip_back.mp3',
        'correct_answer.mp3',
        'incorrect_answer.mp3',
        'card_complete.mp3',
        'session_start.mp3',
        'session_complete.mp3'
    ],
    'battle': [
        'battle_start.mp3',
        'battle_end.mp3',
        'battle_win.mp3',
        'battle_lose.mp3',
        'battle_tie.mp3',
        'countdown_tick.mp3',
        'time_warning.mp3'
    ],
    'achievement': [
        'achievement_unlock.mp3',
        'level_up.mp3',
        'xp_gain.mp3',
        'streak_milestone.mp3',
        'badge_earned.mp3'
    ],
    'notification': [
        'notification.mp3',
        'study_reminder.mp3',
        'exam_alert.mp3',
        'battle_invite.mp3'
    ],
    'study': [
        'focus_start.mp3',
        'focus_end.mp3',
        'break_start.mp3',
        'break_end.mp3',
        'goal_complete.mp3'
    ]
}

def create_placeholder_sounds():
    """Create placeholder sound files using system sounds or silence."""
    print("🎵 Creating placeholder sound files...")
    
    base_path = Path("assets/sounds")
    
    for category, files in SOUND_CATEGORIES.items():
        category_path = base_path / category
        category_path.mkdir(parents=True, exist_ok=True)
        
        for sound_file in files:
            sound_path = category_path / sound_file
            if not sound_path.exists():
                # Create a silent MP3 file (1 second of silence)
                create_silent_mp3(sound_path)
                print(f"  ✅ Created: {sound_path}")
            else:
                print(f"  ⏭️  Exists: {sound_path}")

def create_silent_mp3(file_path):
    """Create a silent MP3 file using ffmpeg."""
    try:
        # Try to use ffmpeg to create a silent MP3
        subprocess.run([
            'ffmpeg', '-f', 'lavfi', '-i', 'anullsrc=channel_layout=stereo:sample_rate=44100',
            '-t', '1', '-q:a', '9', '-y', str(file_path)
        ], check=True, capture_output=True)
    except (subprocess.CalledProcessError, FileNotFoundError):
        # Fallback: create a minimal MP3 header
        create_minimal_mp3(file_path)

def create_minimal_mp3(file_path):
    """Create a minimal MP3 file with just headers."""
    # Minimal MP3 header for a silent file
    mp3_header = bytes([
        0xFF, 0xFB, 0x90, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    ])
    
    with open(file_path, 'wb') as f:
        f.write(mp3_header)
        # Add some padding to make it a valid MP3
        f.write(b'\x00' * 1000)

def download_free_sounds():
    """Download free sounds from Freesound.org (requires API key)."""
    print("\n🎵 To download real sounds from Freesound.org:")
    print("1. Get a free API key from: https://freesound.org/apiv2/apply/")
    print("2. Set FREESOUND_API_KEY environment variable")
    print("3. Run: python scripts/download_freesound.py")

def generate_ai_sounds():
    """Generate sounds using AI tools."""
    print("\n🤖 AI Sound Generation Options:")
    print("1. Mubert API - Generate music and sound effects")
    print("2. AIVA - AI music composition")
    print("3. Soundraw - AI sound generation")
    print("4. ElevenLabs - AI voice and sound effects")

def main():
    print("🎵 FLAIRE Sound Generation Script")
    print("=" * 40)
    
    if len(sys.argv) > 1 and sys.argv[1] == '--placeholder':
        create_placeholder_sounds()
        print("\n✅ Placeholder sounds created!")
        print("💡 These are silent files that will work with the app.")
        print("🎵 Add real sound files to replace them for better experience.")
    else:
        print("Usage: python scripts/generate_sounds.py --placeholder")
        print("\nOptions:")
        print("  --placeholder  Create placeholder sound files")
        print("\nFor real sounds:")
        download_free_sounds()
        generate_ai_sounds()

if __name__ == "__main__":
    main()
