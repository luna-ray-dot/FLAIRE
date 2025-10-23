#!/usr/bin/env python3
"""
Download free sounds from Freesound.org for FLAIRE app
Requires Freesound API key: https://freesound.org/apiv2/apply/
"""

import os
import requests
import json
from pathlib import Path

# Freesound API configuration
FREESOUND_API_URL = "https://freesound.org/apiv2/search/text/"
FREESOUND_DOWNLOAD_URL = "https://freesound.org/apiv2/sounds/{}/download/"

# Sound search terms for each category
SOUND_SEARCH_TERMS = {
    'ui': {
        'button_tap': 'button click ui interface',
        'button_confirm': 'confirm success positive',
        'button_cancel': 'cancel error negative',
        'menu_open': 'menu open drawer',
        'menu_close': 'menu close drawer',
        'page_turn': 'page turn flip',
        'swipe': 'swipe gesture',
        'scroll': 'scroll wheel'
    },
    'flashcard': {
        'card_flip': 'card flip paper',
        'card_flip_back': 'card flip back',
        'correct_answer': 'correct success ding',
        'incorrect_answer': 'wrong error buzz',
        'card_complete': 'complete finish',
        'session_start': 'start begin',
        'session_complete': 'complete finish success'
    },
    'battle': {
        'battle_start': 'battle start epic',
        'battle_end': 'battle end finish',
        'battle_win': 'victory win success',
        'battle_lose': 'defeat lose failure',
        'battle_tie': 'tie draw',
        'countdown_tick': 'countdown tick timer',
        'time_warning': 'warning alert urgent'
    },
    'achievement': {
        'achievement_unlock': 'achievement unlock success',
        'level_up': 'level up progression',
        'xp_gain': 'xp experience gain',
        'streak_milestone': 'streak milestone',
        'badge_earned': 'badge earned reward'
    },
    'notification': {
        'notification': 'notification alert',
        'study_reminder': 'reminder study',
        'exam_alert': 'exam alert test',
        'battle_invite': 'invite challenge'
    },
    'study': {
        'focus_start': 'focus concentration start',
        'focus_end': 'focus concentration end',
        'break_start': 'break rest start',
        'break_end': 'break rest end',
        'goal_complete': 'goal complete achievement'
    }
}

def get_api_key():
    """Get Freesound API key from environment variable."""
    api_key = os.getenv('FREESOUND_API_KEY')
    if not api_key:
        print("❌ FREESOUND_API_KEY environment variable not set!")
        print("Get your free API key from: https://freesound.org/apiv2/apply/")
        return None
    return api_key

def search_sound(api_key, query, duration_max=2.0):
    """Search for sounds on Freesound."""
    params = {
        'query': query,
        'filter': f'duration:[0 TO {duration_max}]',
        'sort': 'rating',
        'fields': 'id,name,previews,download',
        'page_size': 5
    }
    
    headers = {
        'Authorization': f'Token {api_key}'
    }
    
    try:
        response = requests.get(FREESOUND_API_URL, params=params, headers=headers)
        response.raise_for_status()
        return response.json()
    except requests.RequestException as e:
        print(f"❌ Error searching for '{query}': {e}")
        return None

def download_sound(api_key, sound_id, file_path):
    """Download a sound from Freesound."""
    headers = {
        'Authorization': f'Token {api_key}'
    }
    
    try:
        response = requests.get(
            FREESOUND_DOWNLOAD_URL.format(sound_id),
            headers=headers,
            stream=True
        )
        response.raise_for_status()
        
        with open(file_path, 'wb') as f:
            for chunk in response.iter_content(chunk_size=8192):
                f.write(chunk)
        
        return True
    except requests.RequestException as e:
        print(f"❌ Error downloading sound {sound_id}: {e}")
        return False

def download_category_sounds(api_key, category, sounds_dir):
    """Download all sounds for a category."""
    print(f"\n🎵 Downloading {category} sounds...")
    
    category_dir = sounds_dir / category
    category_dir.mkdir(parents=True, exist_ok=True)
    
    search_terms = SOUND_SEARCH_TERMS.get(category, {})
    
    for sound_name, search_query in search_terms.items():
        sound_file = category_dir / f"{sound_name}.mp3"
        
        if sound_file.exists():
            print(f"  ⏭️  {sound_name}.mp3 already exists")
            continue
        
        print(f"  🔍 Searching for: {search_query}")
        results = search_sound(api_key, search_query)
        
        if not results or not results.get('results'):
            print(f"  ❌ No results found for {search_query}")
            continue
        
        # Get the best result
        best_sound = results['results'][0]
        sound_id = best_sound['id']
        sound_name_freesound = best_sound['name']
        
        print(f"  📥 Downloading: {sound_name_freesound} (ID: {sound_id})")
        
        if download_sound(api_key, sound_id, sound_file):
            print(f"  ✅ Downloaded: {sound_file}")
        else:
            print(f"  ❌ Failed to download: {sound_name}")

def main():
    print("🎵 Freesound Downloader for FLAIRE")
    print("=" * 40)
    
    api_key = get_api_key()
    if not api_key:
        return
    
    sounds_dir = Path("assets/sounds")
    sounds_dir.mkdir(parents=True, exist_ok=True)
    
    print("🎵 Starting download process...")
    print("⚠️  Note: This will download sounds from Freesound.org")
    print("⚠️  Make sure you comply with their terms of service")
    
    for category in SOUND_SEARCH_TERMS.keys():
        download_category_sounds(api_key, category, sounds_dir)
    
    print("\n✅ Download complete!")
    print("🎵 All sounds have been downloaded to assets/sounds/")
    print("💡 You can now test the sounds in the FLAIRE app!")

if __name__ == "__main__":
    main()
