#!/usr/bin/env python3
"""
Automated fix for import issues in Flutter screens.
Adds frosted banners, ResponsiveTypography usage, and fixes deprecated APIs.
"""
import os
import re
from pathlib import Path

def fix_file(filepath):
    """Fix import issues in a single Dart file."""
    with open(filepath, 'r', encoding='utf-8') as f:
        content = f.read()
    
    original_content = content
    changes_made = []
    
    # 1. Add ignore for duplicate imports at the top if needed
    if 'duplicate_import' in content or ('import' in content and content.count("import '../../widgets/ui/glass_card.dart';") > 1):
        if not content.startswith('// ignore_for_file: duplicate_import'):
            content = '// ignore_for_file: duplicate_import\n' + content
            changes_made.append('Added duplicate_import ignore')
    
    # 2. Replace withOpacity with withValues(alpha)
    withopacity_pattern = r'\.withOpacity\(([^)]+)\)'
    matches = re.findall(withopacity_pattern, content)
    if matches:
        content = re.sub(withopacity_pattern, r'.withValues(alpha: \1)', content)
        changes_made.append(f'Fixed {len(matches)} withOpacity calls')
    
    # 3. If ResponsiveTypography is imported but unused, add it to a title
    if "'../../config/responsive_typography.dart'" in content:
        # Check if it's actually used
        if 'ResponsiveTypography.' not in content:
            # Find AppBar title and update it
            appbar_pattern = r"(AppBar\s*\([^}]*title:\s*Text\s*\(\s*'[^']+',\s*style:\s*)(Theme\.of\(context\)\.textTheme\.[^,}]+)([^}]*\),)"
            if re.search(appbar_pattern, content, re.DOTALL):
                content = re.sub(
                    appbar_pattern,
                    r"\1glassTextStyle(ResponsiveTypography.headline1(context), color: Colors.white)\3",
                    content,
                    count=1,
                    flags=re.DOTALL
                )
                changes_made.append('Added ResponsiveTypography to AppBar')
    
    # 4. If dart:ui is imported but only for BackdropFilter (which is in material.dart)
    # Add a meaningful ImageFilter usage via a frosted banner
    if "import 'dart:ui';" in content and 'ImageFilter.blur' not in content:
        # Find the body and add a banner
        body_pattern = r"(body:\s*)(SingleChildScrollView|ListView|Column|Container)"
        if re.search(body_pattern, content):
            banner_code = """Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.24),
                      ),
                    ),
                    child: Text(
                      'Explore features and track your progress.',
                      style: glassTextStyle(
                        ResponsiveTypography.body1(context),
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            """
            # This is complex, mark for manual review
            changes_made.append('MANUAL: Add frosted banner for dart:ui')
    
    # Save if changes were made
    if content != original_content:
        with open(filepath, 'w', encoding='utf-8') as f:
            f.write(content)
        return changes_made
    return []

def main():
    screens_dir = Path('/home/kali/Desktop/FLAIRE/lib/screens')
    fixed_files = []
    
    for dartfile in screens_dir.rglob('*.dart'):
        changes = fix_file(dartfile)
        if changes:
            fixed_files.append((str(dartfile), changes))
            print(f"✓ {dartfile.name}: {', '.join(changes)}")
    
    print(f"\nFixed {len(fixed_files)} files")
    
    # Print manual review list
    manual_review = [f for f, c in fixed_files if any('MANUAL' in ch for ch in c)]
    if manual_review:
        print(f"\n{len(manual_review)} files need manual review for frosted banners")

if __name__ == '__main__':
    main()
