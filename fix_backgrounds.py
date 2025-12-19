#!/usr/bin/env python3
"""
Fix script for AppBackground wrapping issues
This fixes cases where the body was incorrectly wrapped
"""

import os
import re
from pathlib import Path

# Get workspace root
workspace_root = Path(__file__).parent
screen_dirs = ['lib/screens']

stats = {
    'fixed': 0,
    'errors': 0,
}

def fix_file(file_path):
    """Fix incorrect AppBackground wrapping"""
    global stats
    
    try:
        with open(file_path, 'r', encoding='utf-8') as f:
            content = f.read()
        
        original = content
        
        # Pattern 1: Fix "body: AppBackground(\n      child: SomeWidget"
        # Should be: "body: AppBackground(child: SomeWidget,"
        pattern1 = r'body:\s*AppBackground\(\s*child:\s*'
        if re.search(pattern1, content):
            # This pattern is correct, skip
            return
        
        # Pattern 2: Fix cases where body got mangled
        # Look for: body: AppBackground(
        #           body: something
        # This is wrong - remove the inner body:
        pattern2 = r'body:\s*AppBackground\(\s*\n\s*body:\s*'
        content = re.sub(pattern2, 'body: AppBackground(child: ', content, flags=re.MULTILINE)
        
        # Pattern 3: Fix missing closing parens
        # If AppBackground( is not closed properly
        lines = content.split('\n')
        fixed_lines = []
        in_app_background = False
        paren_count = 0
        
        for line in lines:
            if 'body: AppBackground(' in line and 'child:' not in line:
                # Start of AppBackground without child
                in_app_background = True
                paren_count = line.count('(') - line.count(')')
                # Add child: after AppBackground(
                line = line.replace('body: AppBackground(', 'body: AppBackground(child: ')
            
            fixed_lines.append(line)
        
        content = '\n'.join(fixed_lines)
        
        # Write if changed
        if content != original:
            with open(file_path, 'w', encoding='utf-8') as f:
                f.write(content)
            stats['fixed'] += 1
            print(f"✅ Fixed: {file_path}")
            
    except Exception as e:
        stats['errors'] += 1
        print(f"❌ Error: {file_path}: {e}")

def main():
    print("🔧 Fixing AppBackground issues...\n")
    
    for screen_dir in screen_dirs:
        dir_path = workspace_root / screen_dir
        if not dir_path.exists():
            continue
        
        dart_files = list(dir_path.rglob('*.dart'))
        
        for dart_file in sorted(dart_files):
            fix_file(dart_file)
    
    print(f"\n📊 Summary: {stats['fixed']} fixed, {stats['errors']} errors")

if __name__ == '__main__':
    main()
