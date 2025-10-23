#!/usr/bin/env python3
"""
Batch 5: Fix specific missing commas based on flutter analyze output
"""

import subprocess
import re

def get_missing_comma_errors():
    """Get specific line numbers with missing comma errors."""
    result = subprocess.run(
        ['flutter', 'analyze', 'lib/screens'],
        capture_output=True,
        text=True
    )
    
    output = result.stdout + result.stderr
    errors = []
    
    for line in output.split('\n'):
        if "Expected to find ','" in line:
            match = re.search(r'(lib/screens/[^:]+):(\d+):', line)
            if match:
                filepath = match.group(1)
                line_num = int(match.group(2))
                errors.append((filepath, line_num))
    
    return errors

def fix_missing_comma_smart(filepath, line_num):
    """Intelligently fix missing comma at specific line."""
    try:
        with open(filepath, 'r', encoding='utf-8') as f:
            lines = f.readlines()
        
        if line_num > len(lines):
            return False
        
        idx = line_num - 1
        line = lines[idx]
        
        # Skip if already has comma, semicolon, or opening brace
        stripped = line.rstrip()
        if any(stripped.endswith(c) for c in [',', ';', '{', '(', '[']):
            return False
        
        # Add comma at the end of the line content (before newline/comment)
        # Handle inline comments
        if '//' in stripped:
            parts = stripped.split('//', 1)
            lines[idx] = parts[0].rstrip() + ', //' + parts[1] + '\n'
        else:
            lines[idx] = stripped + ',\n'
        
        with open(filepath, 'w', encoding='utf-8') as f:
            f.writelines(lines)
        
        return True
    except Exception as e:
        print(f"Error fixing {filepath}:{line_num}: {e}")
        return False

def main():
    print("🔧 Batch 5: Fixing remaining missing commas")
    print("=" * 60)
    
    errors = get_missing_comma_errors()
    print(f"\nFound {len(errors)} missing comma errors")
    print("\nFixing...\n")
    
    fixed = 0
    for filepath, line_num in errors:
        if fix_missing_comma_smart(filepath, line_num):
            print(f"✓ Fixed: {filepath}:{line_num}")
            fixed += 1
        else:
            print(f"⚠ Skipped: {filepath}:{line_num}")
    
    print("\n" + "=" * 60)
    print(f"✅ Fixed {fixed}/{len(errors)} missing commas")

if __name__ == '__main__':
    main()
