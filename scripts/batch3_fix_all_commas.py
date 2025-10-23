#!/usr/bin/env python3
"""
Batch 3: Fix all remaining double commas in all screen files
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
    print("🔧 Batch 3: Fixing all remaining files")
    print("=" * 60)
    
    screens_dir = Path('lib/screens')
    dart_files = list(screens_dir.rglob('*.dart'))
    
    fixed = 0
    for filepath in dart_files:
        if fix_double_commas(filepath):
            print(f"✓ Fixed: {filepath.relative_to(screens_dir)}")
            fixed += 1
    
    print("\n" + "=" * 60)
    print(f"✅ Fixed {fixed} files in this batch")

if __name__ == '__main__':
    main()
