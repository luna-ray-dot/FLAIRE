#!/usr/bin/env python3
"""
Batch 6: Fix missing commas before specific keywords
"""

import re
from pathlib import Path

def fix_missing_commas_before_keywords(filepath):
    """Fix missing commas before common Flutter property keywords."""
    try:
        with open(filepath, 'r', encoding='utf-8') as f:
            content = f.read()
        
        original = content
        
        # Common patterns where commas are missing before keywords
        keywords = [
            'padding', 'margin', 'decoration', 'child', 'children',
            'width', 'height', 'color', 'style', 'onPressed', 'onTap',
            'alignment', 'mainAxisAlignment', 'crossAxisAlignment',
            'icon', 'label', 'title', 'subtitle', 'leading', 'trailing',
            'elevation', 'backgroundColor', 'foregroundColor', 'shape'
        ]
        
        for keyword in keywords:
            # Pattern: identifier/value followed by newline and whitespace then keyword
            # Example: "AppTheme.primaryColor\n                    padding:"
            pattern = rf'([^\s,;{{\[(])\s*\n(\s+)({keyword}:)'
            replacement = r'\1,\n\2\3'
            content = re.sub(pattern, replacement, content)
        
        if content != original:
            with open(filepath, 'w', encoding='utf-8') as f:
                f.write(content)
            return True
        
        return False
    except Exception as e:
        print(f"Error: {e}")
        return False

def main():
    print("🔧 Batch 6: Fixing missing commas before keywords")
    print("=" * 60)
    
    screens_dir = Path('lib/screens')
    
    # Target specific files with known issues
    target_files = [
        'adaptive_learning/create_course_screen.dart',
        'adaptive_learning/daily_study_screen.dart',
        'battle/battle_screen.dart',
        'documents/document_upload_screen.dart',
        'exams/exam_results_screen.dart',
        'exams/exam_taking_screen.dart',
        'help/help_screen.dart',
        'help/support_screen.dart',
        'learning_paths/create_learning_path_screen.dart',
        'learning_paths/learning_path_detail_screen.dart',
        'settings/data_management_screen.dart',
        'settings/study_reminders_screen.dart',
        'upload/upload_screen.dart',
        'voice/create_voice_note_screen.dart',
    ]
    
    fixed = 0
    for file in target_files:
        filepath = screens_dir / file
        if filepath.exists():
            if fix_missing_commas_before_keywords(filepath):
                print(f"✓ Fixed: {file}")
                fixed += 1
    
    print("\n" + "=" * 60)
    print(f"✅ Fixed {fixed} files in this batch")

if __name__ == '__main__':
    main()
