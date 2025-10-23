#!/usr/bin/env python3
"""
Fix missing commas by analyzing flutter analyze output
"""

import subprocess
import re

def get_error_locations():
    """Parse flutter analyze output to get error locations."""
    result = subprocess.run(
        ['flutter', 'analyze', 'lib/screens'],
        capture_output=True,
        text=True
    )
    
    output = result.stdout + result.stderr
    errors = []
    
    # Parse error lines
    for line in output.split('\n'):
        if "Expected to find ','" in line:
            # Extract file path and line number
            match = re.search(r'• (lib/screens/[^:]+):(\d+):(\d+) •', line)
            if match:
                filepath = match.group(1)
                line_num = int(match.group(2))
                col_num = int(match.group(3))
                errors.append((filepath, line_num, col_num))
    
    return errors

def fix_missing_comma(filepath, line_num):
    """Fix missing comma at specific line."""
    try:
        with open(filepath, 'r', encoding='utf-8') as f:
            lines = f.readlines()
        
        if line_num > len(lines):
            return False
        
        # Get the line (0-indexed)
        idx = line_num - 1
        line = lines[idx]
        
        # Check if there's already a comma at the end (excluding whitespace and comments)
        stripped = line.rstrip()
        if stripped.endswith(',') or stripped.endswith(';') or stripped.endswith('{'):
            return False
        
        # Add comma before newline
        lines[idx] = stripped + ',\n'
        
        with open(filepath, 'w', encoding='utf-8') as f:
            f.writelines(lines)
        
        return True
    except Exception as e:
        print(f"Error fixing {filepath}:{line_num}: {e}")
        return False

def main():
    print("🔧 Fixing missing commas based on flutter analyze")
    print("=" * 60)
    
    print("\n📋 Getting error locations from flutter analyze...")
    errors = get_error_locations()
    
    print(f"Found {len(errors)} missing comma errors\n")
    
    fixed_count = 0
    for filepath, line_num, col_num in errors:
        if fix_missing_comma(filepath, line_num):
            print(f"✓ Fixed: {filepath}:{line_num}")
            fixed_count += 1
        else:
            print(f"⚠ Skipped: {filepath}:{line_num}")
    
    print("\n" + "=" * 60)
    print(f"✅ Fixed {fixed_count}/{len(errors)} missing commas")
    print("\nRun 'flutter analyze lib/screens' to verify.")

if __name__ == '__main__':
    main()
