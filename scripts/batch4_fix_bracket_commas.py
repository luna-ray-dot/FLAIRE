#!/usr/bin/env python3
"""
Batch 4: Fix trailing commas after opening brackets and parentheses
"""

import re
from pathlib import Path

def fix_trailing_commas_after_brackets(filepath):
    """Fix patterns like '[,' '(,' '{,' which should be '[' '(' '{'"""
    try:
        with open(filepath, 'r', encoding='utf-8') as f:
            content = f.read()
        
        original = content
        
        # Fix comma right after opening bracket/parenthesis/brace
        content = re.sub(r'\[,\s*', '[', content)
        content = re.sub(r'\(,\s*', '(', content)
        content = re.sub(r'\{,\s*', '{', content)
        
        if content != original:
            with open(filepath, 'w', encoding='utf-8') as f:
                f.write(content)
            return True
        
        return False
    except Exception as e:
        print(f"Error: {e}")
        return False

def main():
    print("🔧 Batch 4: Fixing trailing commas after brackets")
    print("=" * 60)
    
    screens_dir = Path('lib/screens')
    dart_files = list(screens_dir.rglob('*.dart'))
    
    fixed = 0
    for filepath in dart_files:
        if fix_trailing_commas_after_brackets(filepath):
            print(f"✓ Fixed: {filepath.relative_to(screens_dir)}")
            fixed += 1
    
    print("\n" + "=" * 60)
    print(f"✅ Fixed {fixed} files in this batch")

if __name__ == '__main__':
    main()
