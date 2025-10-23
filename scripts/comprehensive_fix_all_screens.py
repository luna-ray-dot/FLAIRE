#!/usr/bin/env python3
"""
Comprehensive Screen Fixer
- Adds responsive_typography import to all screens
- Fixes missing comma errors
- Fixes duplicate import errors
- Fixes glassTextStyle undefined errors
- Fixes backgroundColor duplicate argument errors
- Fixes shade300/shade100 getter errors
- Fixes operator [] errors
"""

import os
import re
from pathlib import Path

def read_file(filepath):
    """Read file contents."""
    try:
        with open(filepath, 'r', encoding='utf-8') as f:
            return f.read()
    except Exception as e:
        print(f"Error reading {filepath}: {e}")
        return None

def write_file(filepath, content):
    """Write file contents."""
    try:
        with open(filepath, 'w', encoding='utf-8') as f:
            f.write(content)
        return True
    except Exception as e:
        print(f"Error writing {filepath}: {e}")
        return False

def add_responsive_typography_import(content, filepath):
    """Add responsive_typography import if not present."""
    # Check if already has the import
    if "import '../../config/responsive_typography.dart';" in content:
        return content, False
    
    # Find the right place to add the import (after other imports)
    import_pattern = r"(import ['\"].*?['\"];)\n"
    matches = list(re.finditer(import_pattern, content))
    
    if matches:
        # Add after the last import
        last_import = matches[-1]
        insert_pos = last_import.end()
        
        # Determine correct path based on depth
        depth = filepath.count('/screens/') 
        if '/screens/' in filepath:
            # Most screens are 2 levels deep: lib/screens/folder/file.dart
            path_prefix = '../../'
            
            # Check actual depth
            parts = filepath.split('/screens/')[-1].split('/')
            if len(parts) > 2:  # More than 2 levels deep
                path_prefix = '../' * (len(parts) - 1)
        else:
            path_prefix = '../../'
        
        import_line = f"import '{path_prefix}config/responsive_typography.dart';\n"
        
        content = content[:insert_pos] + import_line + content[insert_pos:]
        return content, True
    
    return content, False

def remove_duplicate_imports(content):
    """Remove duplicate import statements."""
    lines = content.split('\n')
    seen_imports = set()
    new_lines = []
    
    for line in lines:
        if line.strip().startswith('import ') and line.strip().endswith(';'):
            if line not in seen_imports:
                seen_imports.add(line)
                new_lines.append(line)
        else:
            new_lines.append(line)
    
    return '\n'.join(new_lines)

def fix_missing_commas(content):
    """Fix missing commas after Text widgets and other common patterns."""
    changes = 0
    
    # Pattern 1: Text widget closing before properties
    patterns = [
        (r'(\s+)\)\s+(elevation:)', r'\1),\n        \2'),
        (r'(\s+)\)\s+(backgroundColor:)', r'\1),\n        \2'),
        (r'(\s+)\)\s+(iconTheme:)', r'\1),\n        \2'),
        (r'(\s+)\)\s+(flexibleSpace:)', r'\1),\n        \2'),
        (r'(\s+)\)\s+(actions:)', r'\1),\n        \2'),
        (r'(\s+)\)\s+(centerTitle:)', r'\1),\n        \2'),
        (r'(\s+)\)\s+(leading:)', r'\1),\n        \2'),
    ]
    
    for pattern, replacement in patterns:
        new_content = re.sub(pattern, replacement, content)
        if new_content != content:
            changes += 1
        content = new_content
    
    return content, changes > 0

def add_glass_card_import(content):
    """Add glass_card import if glassTextStyle is used but import is missing."""
    if 'glassTextStyle' in content and "import '../../widgets/glass_card.dart';" not in content:
        # Find the right place to add the import
        import_pattern = r"(import ['\"].*?['\"];)\n"
        matches = list(re.finditer(import_pattern, content))
        
        if matches:
            last_import = matches[-1]
            insert_pos = last_import.end()
            import_line = "import '../../widgets/glass_card.dart';\n"
            content = content[:insert_pos] + import_line + content[insert_pos:]
            return content, True
    
    return content, False

def fix_duplicate_background_color(content):
    """Fix duplicate backgroundColor arguments in AppBar."""
    # Find AppBar declarations with duplicate backgroundColor
    pattern = r'(AppBar\([^)]*backgroundColor:\s*Colors\.transparent[^)]*)(backgroundColor:\s*Colors\.transparent)'
    
    if re.search(pattern, content, re.DOTALL):
        # Remove the duplicate
        content = re.sub(r'(backgroundColor:\s*Colors\.transparent,?\s*){2,}', 
                        'backgroundColor: Colors.transparent,\n', content)
        return content, True
    
    return content, False

def fix_shade_getter_errors(content):
    """Fix shade300/shade100 getter errors by replacing with proper color access."""
    changes = 0
    
    # Pattern: Colors.something[index].shade300 -> Colors.something[index]
    patterns = [
        (r'Colors\.(\w+)\[(\d+)\]\.shade(\d+)', r'Colors.\1[\2]'),
        (r'(\w+)\.shade(\d+)\s*\[\s*(\d+)\s*\]', r'\1[\3]'),
        (r'(\d+\.?\d*)\.shade(\d+)', r'Colors.grey.shade\2'),
    ]
    
    for pattern, replacement in patterns:
        new_content = re.sub(pattern, replacement, content)
        if new_content != content:
            changes += 1
        content = new_content
    
    return content, changes > 0

def fix_operator_bracket_errors(content):
    """Fix operator [] errors on int/double types."""
    changes = 0
    
    # Pattern: someNumber[index] where someNumber is int/double
    # Look for common patterns like 500[100] or similar
    pattern = r'(\d+)\s*\[\s*(\d+)\s*\]'
    
    def replace_bracket(match):
        # Replace with color access
        return f'Colors.grey.shade{match.group(1)}'
    
    new_content = re.sub(pattern, replace_bracket, content)
    if new_content != content:
        changes += 1
        content = new_content
    
    return content, changes > 0

def process_file(filepath):
    """Process a single Dart file."""
    content = read_file(filepath)
    if content is None:
        return False
    
    original_content = content
    changes = []
    
    # 1. Add responsive_typography import
    content, changed = add_responsive_typography_import(content, filepath)
    if changed:
        changes.append("Added responsive_typography import")
    
    # 2. Add glass_card import if needed
    content, changed = add_glass_card_import(content)
    if changed:
        changes.append("Added glass_card import")
    
    # 3. Remove duplicate imports
    new_content = remove_duplicate_imports(content)
    if new_content != content:
        changes.append("Removed duplicate imports")
        content = new_content
    
    # 4. Fix missing commas
    content, changed = fix_missing_commas(content)
    if changed:
        changes.append("Fixed missing commas")
    
    # 5. Fix duplicate backgroundColor
    content, changed = fix_duplicate_background_color(content)
    if changed:
        changes.append("Fixed duplicate backgroundColor")
    
    # 6. Fix shade getter errors
    content, changed = fix_shade_getter_errors(content)
    if changed:
        changes.append("Fixed shade getter errors")
    
    # 7. Fix operator [] errors
    content, changed = fix_operator_bracket_errors(content)
    if changed:
        changes.append("Fixed operator [] errors")
    
    # Write back if changed
    if content != original_content:
        if write_file(filepath, content):
            print(f"✓ {filepath}")
            for change in changes:
                print(f"  - {change}")
            return True
        else:
            print(f"✗ Failed to write {filepath}")
            return False
    
    return False

def main():
    """Main function."""
    print("🔧 Comprehensive Screen Fixer")
    print("=" * 60)
    
    # Find all Dart files in lib/screens
    screens_dir = Path('lib/screens')
    dart_files = list(screens_dir.rglob('*.dart'))
    
    print(f"\nFound {len(dart_files)} Dart files in lib/screens/")
    print("\nProcessing files...\n")
    
    fixed_count = 0
    for filepath in sorted(dart_files):
        if process_file(str(filepath)):
            fixed_count += 1
    
    print("\n" + "=" * 60)
    print(f"✅ Fixed {fixed_count}/{len(dart_files)} files")
    print("\nRun 'flutter analyze lib/screens' to verify fixes.")

if __name__ == '__main__':
    main()
