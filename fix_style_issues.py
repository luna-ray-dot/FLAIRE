#!/usr/bin/env python3
"""
Automated fixer for Flutter lint issues
Fixes: use_super_parameters, const literals, string interpolation, etc.
"""

import re
import os
from pathlib import Path

def fix_super_parameters(content):
    """
    Convert constructor parameters to super parameters
    Changes: Key? key, : super(key: key) → super.key
    """
    # Step 1: Replace 'Key? key,' with 'super.key,' in constructor parameters
    content = re.sub(r'\bKey\?\s+key,', 'super.key,', content)
    
    # Step 2: Remove ': super(key: key)' from constructor initializer list
    content = re.sub(r'\s*:\s*super\(key:\s*key\)', '', content)
    
    return content


def fix_const_literals(content):
    """Add const to literal collections where appropriate"""
    # This is complex and context-dependent, will do manually for critical cases
    return content


def fix_string_interpolation_braces(content):
    """Remove unnecessary braces in string interpolations"""
    # Pattern: ${simpleIdentifier} → $simpleIdentifier
    # Only for simple identifiers without property access or methods
    pattern = r'\$\{(\w+)\}(?![.\[\(])'
    return re.sub(pattern, r'$\1', content)


def fix_string_concatenation(content):
    """Convert string concatenation to interpolation"""
    # Pattern: 'text' + variable + 'more' → 'text${variable}more'
    # This is complex and context-dependent, will handle specific cases
    return content


def fix_deprecated_withopacity(content):
    """Replace deprecated withOpacity with withValues"""
    # Pattern: .withOpacity(value) → .withValues(alpha: value)
    pattern = r'\.withOpacity\(([^)]+)\)'
    return re.sub(pattern, r'.withValues(alpha: \1)', content)


def fix_avoid_types_as_parameter_names(content):
    """Rename parameters that match type names (e.g., sum → total)"""
    # Pattern: (sum, element) → (total, element) in reduce functions
    content = re.sub(r'\(sum,\s*(\w+)\)\s*=>\s*sum\s*\+', r'(total, \1) => total +', content)
    content = re.sub(r'\.fold<\w+>\(([^,]+),\s*\(sum,', r'.fold<int>(\1, (total,', content)
    return content


def fix_unnecessary_tolist_in_spreads(content):
    """Remove unnecessary .toList() in spread operators"""
    # Pattern: ...collection.toList() → ...collection
    pattern = r'\.\.\.([^,\s]+)\.toList\(\)'
    return re.sub(pattern, r'...\1', content)


def fix_file(file_path):
    """Apply all fixes to a single file"""
    print(f"Fixing: {file_path}")
    
    with open(file_path, 'r', encoding='utf-8') as f:
        content = f.read()
    
    original = content
    
    # Apply fixes in order
    content = fix_super_parameters(content)
    content = fix_string_interpolation_braces(content)
    content = fix_deprecated_withopacity(content)
    content = fix_avoid_types_as_parameter_names(content)
    content = fix_unnecessary_tolist_in_spreads(content)
    
    if content != original:
        with open(file_path, 'w', encoding='utf-8') as f:
            f.write(content)
        print(f"  ✅ Fixed: {file_path}")
        return True
    else:
        print(f"  ⏭️  No changes: {file_path}")
        return False


def main():
    """Fix all widget files"""
    base_path = Path('/home/kali/Desktop/FLAIRE/lib')
    
    # Files with use_super_parameters issues
    files_to_fix = [
        'examples/streaming_ai_examples.dart',
        'widgets/accessibility/accessibility_widgets.dart',
        'widgets/analytics/analytics_widgets.dart',
        'widgets/buttons/animated_buttons.dart',
        'widgets/dashboard/dashboard_integration_widgets.dart',
        'widgets/leaderboard/leaderboard_widgets.dart',
        'widgets/offline/offline_widgets.dart',
        'widgets/quests/quest_widgets.dart',
        'widgets/refresh/refresh_widgets.dart',
        'widgets/scheduler/scheduler_widgets.dart',
        'widgets/streaming_response_widget.dart',
        'widgets/theme/theme_widgets.dart',
        'widgets/xp/xp_widgets.dart',
    ]
    
    # Additional files with other issues
    additional_files = [
        'services/advanced_reports_generation_service.dart',
        'services/analytics_dashboard_integration_service.dart',
        'services/performance_monitoring_service.dart',
        'services/api_fallback_service.dart',
        'services/predictive_analytics_integration_service.dart',
        'services/social_features_integration_service.dart',
        'services/study_scheduler_service.dart',
        'screens/study/flashcard_list_screen.dart',
        'core/cache/enhanced_cache_service.dart',
        'core/providers/paginated_provider.dart',
        'tests/performance_test_script.dart',
        'widgets/haptic/haptic_widgets.dart',
    ]
    
    all_files = files_to_fix + additional_files
    fixed_count = 0
    
    for file_rel_path in all_files:
        file_path = base_path / file_rel_path
        if file_path.exists():
            if fix_file(str(file_path)):
                fixed_count += 1
        else:
            print(f"  ⚠️  Not found: {file_path}")
    
    print(f"\n✅ Fixed {fixed_count} files")
    print("🔍 Run 'flutter analyze' to verify fixes")


if __name__ == '__main__':
    main()
