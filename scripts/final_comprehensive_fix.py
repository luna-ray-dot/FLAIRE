#!/usr/bin/env python3
"""
Final comprehensive error fixer for all remaining screen issues
"""

import os
import re
from pathlib import Path

def read_file(filepath):
    try:
        with open(filepath, 'r', encoding='utf-8') as f:
            return f.read()
    except Exception as e:
        print(f"Error reading {filepath}: {e}")
        return None

def write_file(filepath, content):
    try:
        with open(filepath, 'w', encoding='utf-8') as f:
            f.write(content)
        return True
    except Exception as e:
        print(f"Error writing {filepath}: {e}")
        return False

def fix_missing_commas_comprehensive(content):
    """Fix missing commas with multiple patterns."""
    changes = []
    
    # Pattern 1: After Text widget closing parenthesis before AppBar properties
    patterns = [
        (r'(\s+Text\([^)]+\))\s+(elevation:)', r'\1,\n        \2'),
        (r'(\s+Text\([^)]+\))\s+(backgroundColor:)', r'\1,\n        \2'),
        (r'(\s+Text\([^)]+\))\s+(iconTheme:)', r'\1,\n        \2'),
        (r'(\s+Text\([^)]+\))\s+(flexibleSpace:)', r'\1,\n        \2'),
        (r'(\s+Text\([^)]+\))\s+(actions:)', r'\1,\n        \2'),
        (r'(\s+Text\([^)]+\))\s+(centerTitle:)', r'\1,\n        \2'),
        (r'(\s+)\)\s+(elevation:)', r'\1),\n        \2'),
        (r'(\s+)\)\s+(backgroundColor:)', r'\1),\n        \2'),
        (r'(\s+)\)\s+(iconTheme:)', r'\1),\n        \2'),
        (r'(\s+)\)\s+(flexibleSpace:)', r'\1),\n        \2'),
        (r'(\s+)\)\s+(actions:)', r'\1),\n        \2'),
        (r'(\s+)\)\s+(centerTitle:)', r'\1),\n        \2'),
    ]
    
    for pattern, replacement in patterns:
        new_content = re.sub(pattern, replacement, content)
        if new_content != content:
            changes.append(f"Fixed missing comma pattern: {pattern[:30]}...")
            content = new_content
    
    return content, changes

def fix_duplicate_background_color(content):
    """Remove duplicate backgroundColor in AppBar."""
    original = content
    
    # Remove duplicate backgroundColor lines
    lines = content.split('\n')
    new_lines = []
    seen_bgcolor_in_appbar = False
    in_appbar = False
    appbar_depth = 0
    
    i = 0
    while i < len(lines):
        line = lines[i]
        
        # Track if we're in an AppBar
        if 'AppBar(' in line:
            in_appbar = True
            seen_bgcolor_in_appbar = False
            appbar_depth = 0
        
        if in_appbar:
            appbar_depth += line.count('(') - line.count(')')
            if appbar_depth <= 0:
                in_appbar = False
                seen_bgcolor_in_appbar = False
        
        # Check for backgroundColor
        if in_appbar and 'backgroundColor:' in line:
            if seen_bgcolor_in_appbar:
                # Skip this duplicate line
                i += 1
                continue
            seen_bgcolor_in_appbar = True
        
        new_lines.append(line)
        i += 1
    
    content = '\n'.join(new_lines)
    changed = content != original
    
    return content, changed

def fix_import_paths_for_nested_folders(filepath, content):
    """Fix import paths for files in nested folders like battle/practice/, battle/spectator/, etc."""
    changed = False
    
    # Count the depth of the file
    rel_path = str(filepath).replace(str(Path.cwd()), '')
    depth = rel_path.count('/') - 2  # Subtract for 'lib' and 'screens'
    
    if depth >= 2:  # Files in lib/screens/folder/subfolder/
        # Need to go up 3 levels
        correct_responsive = "import '../../../config/responsive_typography.dart';"
        correct_glass = "import '../../../widgets/ui/glass_card.dart';"
        
        # Replace incorrect imports
        new_content = re.sub(
            r"import '\.\.\/\.\.\/config\/responsive_typography\.dart';",
            correct_responsive,
            content
        )
        if new_content != content:
            changed = True
            content = new_content
        
        new_content = re.sub(
            r"import '\.\.\/\.\.\/widgets\/ui\/glass_card\.dart';",
            correct_glass,
            content
        )
        if new_content != content:
            changed = True
            content = new_content
    
    return content, changed

def fix_color_type_errors(content):
    """Fix Color being used where num/double is expected."""
    changes = []
    
    # Common pattern: Colors.something.shade### where it should just be Colors.something
    # Or shadeXXX getter on wrong types
    
    # Pattern 1: Remove .shadeXXX from Color objects when used as numbers
    patterns = [
        # Fix: Colors.xxx.shade100 in numeric context -> Colors.grey.shade100
        (r'Colors\.(\w+)\.shade(\d+)', r'Colors.grey.shade\2'),
        # Fix: (someVar).shade100 -> Colors.grey.shade100
        (r'\([\w\.]+\)\.shade(\d+)', r'Colors.grey.shade\1'),
    ]
    
    for pattern, replacement in patterns:
        new_content = re.sub(pattern, replacement, content)
        if new_content != content:
            changes.append(f"Fixed color type error: {pattern[:30]}...")
            content = new_content
    
    return content, changes

def process_file(filepath):
    """Process a single Dart file."""
    content = read_file(filepath)
    if content is None:
        return False
    
    original_content = content
    all_changes = []
    
    # 1. Fix import paths for nested folders
    content, changed = fix_import_paths_for_nested_folders(filepath, content)
    if changed:
        all_changes.append("Fixed import paths for nested folder")
    
    # 2. Fix missing commas
    content, changes = fix_missing_commas_comprehensive(content)
    all_changes.extend(changes)
    
    # 3. Fix duplicate backgroundColor
    content, changed = fix_duplicate_background_color(content)
    if changed:
        all_changes.append("Removed duplicate backgroundColor")
    
    # 4. Fix color type errors
    content, changes = fix_color_type_errors(content)
    all_changes.extend(changes)
    
    # Write back if changed
    if content != original_content:
        if write_file(filepath, content):
            print(f"✓ {filepath}")
            for change in all_changes:
                print(f"  - {change}")
            return True
        else:
            print(f"✗ Failed to write {filepath}")
            return False
    
    return False

def main():
    """Main function."""
    print("🔧 Final Comprehensive Error Fixer")
    print("=" * 60)
    
    # Find all Dart files in lib/screens
    screens_dir = Path('lib/screens')
    dart_files = list(screens_dir.rglob('*.dart'))
    
    print(f"\nFound {len(dart_files)} Dart files")
    print("\nProcessing files...\n")
    
    fixed_count = 0
    for filepath in sorted(dart_files):
        if process_file(str(filepath)):
            fixed_count += 1
    
    print("\n" + "=" * 60)
    print(f"✅ Fixed {fixed_count} files")
    print("\nRun 'flutter analyze lib/screens' to verify fixes.")

if __name__ == '__main__':
    main()
