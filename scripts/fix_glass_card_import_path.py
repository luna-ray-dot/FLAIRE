#!/usr/bin/env python3
"""
Fix glass_card.dart import path
The correct path is lib/widgets/ui/glass_card.dart
"""

import os
import re
from pathlib import Path

def fix_import_path(filepath):
    """Fix the glass_card import path in a file."""
    try:
        with open(filepath, 'r', encoding='utf-8') as f:
            content = f.read()
        
        original = content
        
        # Replace incorrect import paths with correct one
        # For files in lib/screens/*, the correct path is ../../widgets/ui/glass_card.dart
        # But some files might be deeper
        
        # Calculate correct path based on depth
        rel_path = filepath.replace('/home/kali/Desktop/FLAIRE/', '')
        depth = rel_path.count('/') - 1  # Subtract 1 for 'lib'
        
        if depth == 2:  # lib/screens/folder/file.dart
            correct_import = "import '../../widgets/ui/glass_card.dart';"
        elif depth == 3:  # lib/screens/folder/subfolder/file.dart
            correct_import = "import '../../../widgets/ui/glass_card.dart';"
        elif depth == 4:  # Even deeper
            correct_import = "import '../../../../widgets/ui/glass_card.dart';"
        else:
            correct_import = "import '../../widgets/ui/glass_card.dart';"
        
        # Replace wrong imports
        content = re.sub(
            r"import ['\"]\.\.+/widgets/glass_card\.dart['\"];",
            correct_import,
            content
        )
        
        if content != original:
            with open(filepath, 'w', encoding='utf-8') as f:
                f.write(content)
            return True
        
        return False
        
    except Exception as e:
        print(f"Error processing {filepath}: {e}")
        return False

def main():
    """Main function."""
    print("🔧 Fixing glass_card.dart import paths")
    print("=" * 60)
    
    screens_dir = Path('lib/screens')
    dart_files = list(screens_dir.rglob('*.dart'))
    
    print(f"\nProcessing {len(dart_files)} files...\n")
    
    fixed_count = 0
    for filepath in sorted(dart_files):
        if fix_import_path(str(filepath)):
            print(f"✓ Fixed: {filepath}")
            fixed_count += 1
    
    print("\n" + "=" * 60)
    print(f"✅ Fixed {fixed_count} files")

if __name__ == '__main__':
    main()
