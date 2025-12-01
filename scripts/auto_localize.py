#!/usr/bin/env python3
"""
Automatic Localization Script for FL

AIRE Flutter App
Scans Dart files for hardcoded strings and generates localization keys
"""

import os
import re
import json
from pathlib import Path
from typing import List, Dict, Tuple

# Screens that need localization
SCREENS_TO_LOCALIZE = [
    "lib/screens/documents/course_detail_screen.dart",
    "lib/screens/ai_coach/ai_coach_hub_screen.dart",
    "lib/screens/help/help_screen.dart",
    "lib/screens/help/support_screen.dart",
    "lib/screens/ai/personalized_learning_paths_screen.dart",
    "lib/screens/ai/ai_voice_chat_screen.dart",
    "lib/screens/tournament/tournament_detail_screen.dart",
    "lib/screens/tournament/tournament_home_screen.dart",
    "lib/screens/ai_tutor/unified_ai_chat_screen.dart",
    "lib/screens/accessibility/accessibility_settings_screen.dart",
]

def camel_to_snake(name: str) -> str:
    """Convert CamelCase to snake_case"""
    s1 = re.sub('(.)([A-Z][a-z]+)', r'\1_\2', name)
    return re.sub('([a-z0-9])([A-Z])', r'\1_\2', s1).lower()

def extract_strings_from_file(filepath: str) -> List[str]:
    """Extract hardcoded strings from Dart file"""
    try:
        with open(filepath, 'r', encoding='utf-8') as f:
            content = f.read()
        
        # Find all strings in Text widgets, labels, titles, etc.
        patterns = [
            r"Text\s*\(\s*'([^']+)'\s*[,\)]",
            r'Text\s*\(\s*"([^"]+)"\s*[,\)]',
            r"title:\s*'([^']+)'",
            r'title:\s*"([^"]+)"',
            r"label:\s*'([^']+)'",
            r'label:\s*"([^"]+)"',
            r"subtitle:\s*'([^']+)'",
            r'subtitle:\s*"([^"]+)"',
        ]
        
        strings = []
        for pattern in patterns:
            matches = re.findall(pattern, content)
            strings.extend(matches)
        
        # Filter out empty strings, imports, and other code artifacts
        filtered = []
        for s in strings:
            s = s.strip()
            if (s and 
                not s.startswith('package:') and 
                not s.startswith('import ') and
                len(s) > 1 and
                not s.startswith('/') and
                not s.startswith('.') and
                not s.isdigit()):
                filtered.append(s)
        
        return list(set(filtered))  # Remove duplicates
    
    except Exception as e:
        print(f"Error reading {filepath}: {e}")
        return []

def generate_key_from_string(text: str, prefix: str = "") -> str:
    """Generate a localization key from a string"""
    # Remove special characters and convert to camelCase
    text = re.sub(r'[^\w\s]', '', text)
    words = text.split()
    if not words:
        return prefix + "unknown"
    
    # First word lowercase, rest capitalized
    key = words[0].lower() + ''.join(w.capitalize() for w in words[1:])
    
    # Add prefix if provided
    if prefix:
        key = prefix + key.capitalize()
    
    # Limit length
    if len(key) > 50:
        key = key[:50]
    
    return key

def scan_and_report():
    """Scan all screens and generate report"""
    print("🔍 Scanning screens for hardcoded strings...\n")
    
    base_path = Path("/home/kali/Desktop/FLAIRE")
    all_strings = {}
    
    for screen_path in SCREENS_TO_LOCALIZE:
        full_path = base_path / screen_path
        if not full_path.exists():
            print(f"❌ Not found: {screen_path}")
            continue
        
        strings = extract_strings_from_file(str(full_path))
        if strings:
            screen_name = Path(screen_path).stem.replace('_screen', '')
            all_strings[screen_name] = strings
            print(f"✅ {screen_name}: {len(strings)} strings found")
    
    print(f"\n📊 Total: {sum(len(v) for v in all_strings.values())} strings across {len(all_strings)} screens")
    
    # Generate sample .arb entries
    print("\n📝 Sample .arb keys to add:\n")
    
    for screen, strings in list(all_strings.items())[:2]:  # Show first 2 screens as example
        prefix = camel_to_snake(screen)
        print(f"// {screen.replace('_', ' ').title()} Screen")
        for text in strings[:5]:  # Show first 5 strings
            key = generate_key_from_string(text, prefix + "_")
            print(f'  "{key}": "{text}",')
        print()
    
    return all_strings

if __name__ == "__main__":
    scan_and_report()
    print("✨ Scan complete! Review the output above.")
    print("\n💡 Next steps:")
    print("1. Review generated keys")
    print("2. Add keys to all .arb files")
    print("3. Update Dart files to use AppLocalizations")
