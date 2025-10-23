#!/usr/bin/env python3
"""
Phase 2: Add ResponsiveTypography usage to AppBar titles.
"""
import os
import re
from pathlib import Path

def add_responsive_typography_to_appbar(filepath):
    """Add ResponsiveTypography to AppBar title if imported but unused."""
    with open(filepath, 'r', encoding='utf-8') as f:
        content = f.read()
    
    # Skip if ResponsiveTypography is already used
    if 'ResponsiveTypography.' in content:
        return False
    
    # Check if responsive_typography is imported
    if "'../../config/responsive_typography.dart'" not in content and \
       '"../../config/responsive_typography.dart"' not in content:
        return False
    
    original_content = content
    
    # Pattern 1: AppBar with Text title using Theme.of(context).textTheme
    pattern1 = r"(AppBar\s*\([^{]*title:\s*Text\s*\(\s*['\"]([^'\"]+)['\"],\s*style:\s*)Theme\.of\(context\)\.textTheme\.\w+(\??\.copyWith[^)]*\))?([^)]*\),)"
    if re.search(pattern1, content, re.DOTALL):
        content = re.sub(
            pattern1,
            r"\1glassTextStyle(ResponsiveTypography.headline1(context), color: Colors.white)\4",
            content,
            count=1,
            flags=re.DOTALL
        )
    
    # Pattern 2: AppBar with glassTextStyle but not ResponsiveTypography  
    pattern2 = r"(AppBar\s*\([^{]*title:\s*Text\s*\(\s*['\"]([^'\"]+)['\"],\s*style:\s*glassTextStyle\s*\(\s*)Theme\.of\(context\)\.textTheme\.\w+!?([^)]*\),)"
    if re.search(pattern2, content, re.DOTALL):
        content = re.sub(
            pattern2,
            r"\1ResponsiveTypography.headline1(context)\3",
            content,
            count=1,
            flags=re.DOTALL
        )
    
    # Pattern 3: Section headers with Theme.of(context).textTheme.titleLarge
    pattern3 = r"(Text\s*\(\s*['\"]([^'\"]{10,})['\"],\s*style:\s*)Theme\.of\(context\)\.textTheme\.titleLarge(\??\.copyWith\([^)]*fontWeight:\s*FontWeight\.bold[^)]*\))?"
    matches = list(re.finditer(pattern3, content))
    if matches and len(matches) <= 5:  # Only fix a few to avoid breaking things
        for match in matches[:2]:  # Fix first 2
            old = match.group(0)
            new = f"Text('{match.group(2)}', style: ResponsiveTypography.headline2(context).copyWith(fontWeight: FontWeight.bold)"
            content = content.replace(old, new, 1)
    
    if content != original_content:
        with open(filepath, 'w', encoding='utf-8') as f:
            f.write(content)
        return True
    return False

def main():
    screens_dir = Path('/home/kali/Desktop/FLAIRE/lib/screens')
    fixed_count = 0
    
    for dartfile in screens_dir.rglob('*.dart'):
        if add_responsive_typography_to_appbar(dartfile):
            fixed_count += 1
            print(f"✓ {dartfile.name}")
    
    print(f"\nAdded ResponsiveTypography to {fixed_count} files")

if __name__ == '__main__':
    main()
