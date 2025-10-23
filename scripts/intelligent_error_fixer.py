#!/usr/bin/env python3
"""
Intelligent error fixer - attempts to fix remaining errors based on context
"""

import re
from pathlib import Path

# Specific fixes for known error patterns
SPECIFIC_FIXES = {
    'lib/screens/achievements/achievements_screen.dart': [
        ('backgroundColor: AppTheme.primaryColor\n        bottom:', 
         'backgroundColor: AppTheme.primaryColor,\n        bottom:'),
    ],
    'lib/screens/adaptive_learning/adaptive_learning_screen.dart': [
        ('AppBar(\n        title:', 'AppBar(\n        title:'),
    ],
    'lib/screens/adaptive_learning/course_detail_screen.dart': [
        ('backgroundColor: Colors.transparent\n        actions:', 
         'backgroundColor: Colors.transparent,\n        actions:'),
    ],
}

def read_file(filepath):
    try:
        with open(filepath, 'r', encoding='utf-8') as f:
            return f.read()
    except Exception as e:
        return None

def write_file(filepath, content):
    try:
        with open(filepath, 'w', encoding='utf-8') as f:
            f.write(content)
        return True
    except Exception as e:
        return False

def fix_common_missing_commas(content):
    """Fix common patterns of missing commas."""
    changes = []
    
    # Pattern 1: property value followed directly by another property
    patterns = [
        (r'(backgroundColor:\s*Colors\.\w+)\s*\n\s*(bottom:)', r'\1,\n        \2'),
        (r'(backgroundColor:\s*Colors\.\w+)\s*\n\s*(actions:)', r'\1,\n        \2'),
        (r'(backgroundColor:\s*Colors\.\w+)\s*\n\s*(elevation:)', r'\1,\n        \2'),
        (r'(backgroundColor:\s*Colors\.\w+)\s*\n\s*(iconTheme:)', r'\1,\n        \2'),
        (r'(backgroundColor:\s*AppTheme\.\w+)\s*\n\s*(bottom:)', r'\1,\n        \2'),
        (r'(backgroundColor:\s*AppTheme\.\w+)\s*\n\s*(actions:)', r'\1,\n        \2'),
        (r'(backgroundColor:\s*Theme\.of\(context\)[^\n]+)\s*\n\s*(actions:)', r'\1,\n        \2'),
        (r'(elevation:\s*\d+)\s*\n\s*(actions:)', r'\1,\n        \2'),
        (r'(elevation:\s*\d+)\s*\n\s*(bottom:)', r'\1,\n        \2'),
        (r'(iconTheme:\s*const\s*IconThemeData[^\n]+)\s*\n\s*(actions:)', r'\1,\n        \2'),
        (r'(iconTheme:\s*IconThemeData[^\n]+)\s*\n\s*(actions:)', r'\1,\n        \2'),
        (r'(centerTitle:\s*\w+)\s*\n\s*(actions:)', r'\1,\n        \2'),
        (r'(centerTitle:\s*\w+)\s*\n\s*(bottom:)', r'\1,\n        \2'),
    ]
    
    for pattern, replacement in patterns:
        new_content = re.sub(pattern, replacement, content)
        if new_content != content:
            changes.append(f"Fixed missing comma: {pattern[:50]}...")
            content = new_content
    
    return content, changes

def fix_color_to_number_errors(content):
    """Fix Color type being used where numbers are expected."""
    changes = []
    
    # Pattern: Colors.xxx.shade###[something] or similar misuse
    patterns = [
        # Fix: someVar.shade100 used in numeric context
        (r'(\w+)\.shade(\d+)\s*\[', r'Colors.grey.shade\2['),
        # Fix: Colors.xxx.shade### where xxx is not a valid Material color
        (r'Colors\.(\w+)\.shade(\d+)(?!\w)', lambda m: f'Colors.grey.shade{m.group(2)}' if m.group(1) not in ['red', 'pink', 'purple', 'deepPurple', 'indigo', 'blue', 'lightBlue', 'cyan', 'teal', 'green', 'lightGreen', 'lime', 'yellow', 'amber', 'orange', 'deepOrange', 'brown', 'grey', 'blueGrey'] else m.group(0)),
    ]
    
    for pattern, replacement in patterns:
        if callable(replacement):
            new_content = re.sub(pattern, replacement, content)
        else:
            new_content = re.sub(pattern, replacement, content)
        if new_content != content:
            changes.append(f"Fixed color-to-number error")
            content = new_content
    
    return content, changes

def apply_specific_fixes(filepath, content):
    """Apply file-specific fixes."""
    if str(filepath) in SPECIFIC_FIXES:
        changes = []
        for old, new in SPECIFIC_FIXES[str(filepath)]:
            if old in content:
                content = content.replace(old, new)
                changes.append(f"Applied specific fix")
        return content, changes
    return content, []

def process_file(filepath):
    """Process a single file."""
    content = read_file(filepath)
    if content is None:
        return False
    
    original = content
    all_changes = []
    
    # Apply fixes in order
    content, changes = apply_specific_fixes(filepath, content)
    all_changes.extend(changes)
    
    content, changes = fix_common_missing_commas(content)
    all_changes.extend(changes)
    
    content, changes = fix_color_to_number_errors(content)
    all_changes.extend(changes)
    
    if content != original:
        if write_file(filepath, content):
            print(f"✓ {filepath}")
            for change in all_changes:
                print(f"  - {change}")
            return True
    
    return False

def main():
    print("🔧 Intelligent Error Fixer")
    print("=" * 60)
    
    screens_dir = Path('lib/screens')
    dart_files = list(screens_dir.rglob('*.dart'))
    
    print(f"\nProcessing {len(dart_files)} files...\n")
    
    fixed_count = 0
    for filepath in sorted(dart_files):
        if process_file(str(filepath)):
            fixed_count += 1
    
    print("\n" + "=" * 60)
    print(f"✅ Fixed {fixed_count} files")
    print("\nRun 'flutter analyze lib/screens' to check remaining errors.")

if __name__ == '__main__':
    main()
