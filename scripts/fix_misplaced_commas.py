#!/usr/bin/env python3
"""
Fix misplaced commas - remove commas that were added right after opening parentheses
"""

import re
from pathlib import Path

def fix_misplaced_commas(content):
    """Remove commas right after opening parentheses."""
    # Pattern: opening_paren( , -> opening_paren(
    content = re.sub(r'\(\s*,\s*', '(', content)
    return content

def process_file(filepath):
    """Process a single file."""
    try:
        with open(filepath, 'r', encoding='utf-8') as f:
            content = f.read()
        
        original = content
        content = fix_misplaced_commas(content)
        
        if content != original:
            with open(filepath, 'w', encoding='utf-8') as f:
                f.write(content)
            return True
        
        return False
    except Exception as e:
        print(f"Error processing {filepath}: {e}")
        return False

def main():
    print("🔧 Fixing misplaced commas")
    print("=" * 60)
    
    screens_dir = Path('lib/screens')
    dart_files = list(screens_dir.rglob('*.dart'))
    
    print(f"\nProcessing {len(dart_files)} files...\n")
    
    fixed_count = 0
    for filepath in sorted(dart_files):
        if process_file(str(filepath)):
            print(f"✓ Fixed: {filepath}")
            fixed_count += 1
    
    print("\n" + "=" * 60)
    print(f"✅ Fixed {fixed_count} files")

if __name__ == '__main__':
    main()
