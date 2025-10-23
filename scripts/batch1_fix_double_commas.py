#!/usr/bin/env python3
"""
Batch 1: Fix double commas and missing identifier errors
"""

import re
from pathlib import Path

def fix_double_commas(filepath):
    """Fix double commas in a file."""
    try:
        with open(filepath, 'r', encoding='utf-8') as f:
            content = f.read()
        
        original = content
        
        # Fix double commas
        content = re.sub(r',,+', ',', content)
        
        if content != original:
            with open(filepath, 'w', encoding='utf-8') as f:
                f.write(content)
            return True
        
        return False
    except Exception as e:
        print(f"Error: {e}")
        return False

def main():
    print("🔧 Batch 1: Fixing double commas")
    print("=" * 60)
    
    screens_dir = Path('lib/screens')
    
    # Get files with missing_identifier errors (these likely have double commas)
    files_to_fix = [
        'accessibility/accessibility_settings_screen.dart',
        'achievements/achievement_detail_screen.dart',
        'adaptive_learning/adaptive_learning_screen.dart',
        'adaptive_learning/adaptive_settings_screen.dart',
        'adaptive_learning/course_detail_screen.dart',
        'adaptive_learning/create_course_screen.dart',
        'adaptive_learning/daily_study_screen.dart',
        'ai/ai_tutoring_screen.dart',
        'ai/learning_path_detail_screen.dart',
        'ai/path_preview_screen.dart',
        'ai/path_review_screen.dart',
        'ai/personalized_learning_paths_screen.dart',
        'ai/session_review_screen.dart',
        'ai/smart_study_scheduling_screen.dart',
        'ai/study_session_detail_screen.dart',
        'ai_tutor/ai_tutor_advanced_screen.dart',
    ]
    
    fixed = 0
    for file in files_to_fix[:10]:  # Process first 10
        filepath = screens_dir / file
        if filepath.exists():
            if fix_double_commas(filepath):
                print(f"✓ Fixed: {file}")
                fixed += 1
    
    print("\n" + "=" * 60)
    print(f"✅ Fixed {fixed} files in this batch")

if __name__ == '__main__':
    main()
