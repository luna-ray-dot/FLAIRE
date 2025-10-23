#!/usr/bin/env python3
"""
Fix missing commas after Text widget in AppBar
"""
import re
from pathlib import Path
import subprocess

BASE_DIR = Path("/home/kali/Desktop/FLAIRE")

def get_files_with_errors():
    """Get files with syntax errors from flutter analyze"""
    result = subprocess.run(
        ['flutter', 'analyze', 'lib/screens'],
        cwd=BASE_DIR,
        capture_output=True,
        text=True
    )
    
    files = set()
    for line in result.stdout.split('\n'):
        if 'Expected to find' in line and 'expected_token' in line:
            match = re.search(r'(lib/screens/[^\s:]+\.dart)', line)
            if match:
                files.add(match.group(1))
    
    return sorted(files)

def fix_missing_commas(content):
    """Fix missing commas in AppBar"""
    
    # Pattern 1: Missing comma after Text closing parenthesis before elevation/backgroundColor
    pattern1 = r"(\s+)\)\s+(elevation:|backgroundColor:)"
    replacement1 = r"\1),\n        \2"
    content = re.sub(pattern1, replacement1, content)
    
    # Pattern 2: Missing comma after iconTheme before actions
    pattern2 = r"(iconTheme:\s+const\s+IconThemeData\([^)]+\))\s+(actions:)"
    replacement2 = r"\1,\n        \2"
    content = re.sub(pattern2, replacement2, content)
    
    return content

def main():
    print("🔧 Auto-fixing syntax errors...\n")
    
    files = get_files_with_errors()
    print(f"📊 Found {len(files)} files with errors\n")
    
    fixed = 0
    for filepath in files:
        full_path = BASE_DIR / filepath
        
        try:
            with open(full_path, 'r', encoding='utf-8') as f:
                content = f.read()
            
            original = content
            content = fix_missing_commas(content)
            
            if content != original:
                with open(full_path, 'w', encoding='utf-8') as f:
                    f.write(content)
                print(f"✅ {filepath}")
                fixed += 1
            else:
                print(f"⏭️  {filepath}")
        except Exception as e:
            print(f"❌ {filepath}: {e}")
    
    print(f"\n✨ Fixed {fixed}/{len(files)} files")

if __name__ == "__main__":
    main()
