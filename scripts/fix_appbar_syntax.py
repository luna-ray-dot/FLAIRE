#!/usr/bin/env python3
"""
Fix syntax errors from AppBar transformations - add missing commas
"""
import re
from pathlib import Path

BASE_DIR = Path("/home/kali/Desktop/FLAIRE")

FILES_TO_FIX = [
    "lib/screens/achievements/achievement_detail_screen.dart",
    "lib/screens/achievements/achievements_screen.dart",
    "lib/screens/adaptive_learning/adaptive_learning_screen.dart",
    "lib/screens/adaptive_learning/adaptive_settings_screen.dart",
    "lib/screens/adaptive_learning/course_detail_screen.dart",
    "lib/screens/adaptive_learning/course_management_screen.dart",
    "lib/screens/adaptive_learning/create_course_screen.dart",
    "lib/screens/adaptive_learning/daily_study_screen.dart",
    "lib/screens/advanced_study_tools/research_tools_screen.dart",
]

def fix_appbar_commas(content):
    """Fix missing commas after iconTheme in AppBar"""
    
    # Pattern: iconTheme followed by actions without comma
    pattern = r"(iconTheme:\s+const\s+IconThemeData\(color:\s+Colors\.white\))\s+actions:"
    replacement = r"\1,\n        actions:"
    content = re.sub(pattern, replacement, content)
    
    # Pattern: iconTheme at end of AppBar without comma
    pattern2 = r"(iconTheme:\s+const\s+IconThemeData\(color:\s+Colors\.white\))\s+\)"
    replacement2 = r"\1,\n      )"
    content = re.sub(pattern2, replacement2, content)
    
    return content

def main():
    print("🔧 Fixing syntax errors...\n")
    
    fixed = 0
    for filepath in FILES_TO_FIX:
        full_path = BASE_DIR / filepath
        
        if not full_path.exists():
            print(f"⚠️  Not found: {filepath}")
            continue
        
        try:
            with open(full_path, 'r', encoding='utf-8') as f:
                content = f.read()
            
            original = content
            content = fix_appbar_commas(content)
            
            if content != original:
                with open(full_path, 'w', encoding='utf-8') as f:
                    f.write(content)
                print(f"✅ Fixed: {filepath}")
                fixed += 1
            else:
                print(f"⏭️  No changes: {filepath}")
        
        except Exception as e:
            print(f"❌ Error with {filepath}: {e}")
    
    print(f"\n✨ Fixed {fixed}/{len(FILES_TO_FIX)} files")

if __name__ == "__main__":
    main()
