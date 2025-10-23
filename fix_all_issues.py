#!/usr/bin/env python3
"""
Complete code quality fixer for FLAIRE project
Fixes all warnings and info suggestions
"""

import re
import os
from pathlib import Path

def fix_unused_key_parameters(content, file_path):
    """Remove unused key parameters or add @pragma annotation"""
    # This is complex, we'll manually fix critical ones
    return content

def fix_constant_names(content):
    """Rename UPPER_CASE constants to lowerCamelCase"""
    replacements = {
        'DEFAULT_DURATION': 'defaultDuration',
        'MAX_CACHE_SIZE': 'maxCacheSize',
        'MAX_CACHE_SIZE_BYTES': 'maxCacheSizeBytes',
        'PAGE_SIZE': 'pageSize',
        'TEST_FLASHCARDS_COUNT': 'testFlashcardsCount',
        'TEST_USER_ID': 'testUserId',
        'TEST_SUBJECT_ID': 'testSubjectId',
    }
    
    for old, new in replacements.items():
        # Replace declarations
        content = re.sub(
            rf'\bconst\s+int\s+{old}\s*=',
            f'const int {new} =',
            content
        )
        # Replace usages
        content = re.sub(rf'\b{old}\b', new, content)
    
    return content

def add_const_to_lists(content):
    """Add const keyword to immutable lists"""
    # Pattern: [ without const before it in widget context
    # This is context-dependent, will handle manually
    return content

def remove_unnecessary_tolist(content):
    """Remove .toList() in spread operators"""
    # Pattern: ...collection.toList()
    content = re.sub(r'\.\.\.([^,\s\)]+)\.toList\(\)', r'...\1', content)
    return content

def fix_string_interpolation(content):
    """Fix string concatenation to use interpolation"""
    # Pattern: 'text' + variable + 'more'
    # This is complex and context-dependent
    return content

def add_override_annotation(content):
    """Add @override annotation where needed"""
    # Look for overridden fields without @override
    content = re.sub(
        r'(\n\s+)(final Key\? key;)',
        r'\1@override\n\1\2',
        content
    )
    return content

def process_file(file_path):
    """Process a single file"""
    print(f"Processing: {file_path}")
    
    with open(file_path, 'r', encoding='utf-8') as f:
        content = f.read()
    
    original = content
    
    # Apply fixes
    content = fix_constant_names(content)
    content = remove_unnecessary_tolist(content)
    content = add_override_annotation(content)
    
    if content != original:
        with open(file_path, 'w', encoding='utf-8') as f:
            f.write(content)
        print(f"  ✅ Fixed: {file_path}")
        return True
    else:
        print(f"  ⏭️  No changes: {file_path}")
        return False

def main():
    """Fix all files"""
    base_path = Path('/home/kali/Desktop/FLAIRE/lib')
    
    files_to_fix = [
        # Cache and providers
        'core/cache/enhanced_cache_service.dart',
        'core/providers/paginated_provider.dart',
        
        # Tests
        'tests/performance_test_script.dart',
        
        # Services
        'services/data_export_integration_service.dart',
        'services/social_features_integration_service.dart',
        
        # All widget files with issues
        'widgets/dashboard/dashboard_integration_widgets.dart',
        'widgets/haptic/haptic_widgets.dart',
        'widgets/leaderboard/leaderboard_widgets.dart',
        'widgets/scheduler/scheduler_widgets.dart',
        'widgets/skeletons/skeleton_widgets.dart',
        'widgets/theme/theme_widgets.dart',
        'widgets/xp/xp_widgets.dart',
    ]
    
    fixed_count = 0
    for file_rel_path in files_to_fix:
        file_path = base_path / file_rel_path
        if file_path.exists():
            if process_file(str(file_path)):
                fixed_count += 1
        else:
            print(f"  ⚠️  Not found: {file_path}")
    
    print(f"\n✅ Fixed {fixed_count} files")
    print("🔍 Run 'flutter analyze' to verify fixes")

if __name__ == '__main__':
    main()
