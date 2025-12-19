#!/usr/bin/env python3
"""
Script to apply AppBackground gradient to all Flutter screens
This ensures consistent background styling across the entire FLAIRE app
"""

import os
import re
from pathlib import Path

# Directories to process
SCREEN_DIRS = [
    'lib/screens',
]

# Files to skip (already have custom backgrounds or special cases)
SKIP_FILES = [
    'onboarding_screen.dart',  # Reference implementation
    'splash_screen.dart',  # Has custom animation
]

# Track statistics
stats = {
    'total_files': 0,
    'modified_files': 0,
    'skipped_files': 0,
    'errors': 0,
}

def has_app_background_import(content):
    """Check if file already imports AppBackground"""
    return "import '../../widgets/common/app_background.dart'" in content or \
           "import '../widgets/common/app_background.dart'" in content or \
           "AppBackground(" in content

def has_scaffold(content):
    """Check if file contains Scaffold widgets"""
    return 'Scaffold(' in content

def count_relative_path_depth(file_path):
    """Count how many '../' we need to reach lib/"""
    # Remove 'lib/' prefix
    relative = str(file_path).replace('lib/', '')
    depth = relative.count('/')
    return depth

def get_import_path(file_path):
    """Generate correct relative import path for AppBackground"""
    depth = count_relative_path_depth(file_path)
    prefix = '../' * depth
    return f"{prefix}widgets/common/app_background.dart"

def add_app_background_import(content, import_path):
    """Add AppBackground import after other relative imports"""
    lines = content.split('\n')
    
    # Find the last import line
    last_import_idx = -1
    for i, line in enumerate(lines):
        if line.strip().startswith('import '):
            last_import_idx = i
    
    if last_import_idx == -1:
        # No imports found, add at the beginning
        import_line = f"import '{import_path}';"
        lines.insert(0, import_line)
    else:
        # Add after last import
        import_line = f"import '{import_path}';"
        lines.insert(last_import_idx + 1, import_line)
    
    return '\n'.join(lines)

def wrap_scaffold_body(content):
    """Wrap Scaffold body content with AppBackground"""
    # Pattern to match: body: SomeWidget,
    # We want: body: AppBackground(child: SomeWidget),
    
    # This regex finds "body:" followed by the widget
    pattern = r'(\s+body:\s+)(?!AppBackground\()([\w\[\]<>?]+(?:\([^)]*\))?(?:\s*\([^}]*\}[^}]*\}[^)]*\))?)'
    
    def replacer(match):
        indent = match.group(1)
        widget = match.group(2)
        # If the widget is already AppBackground, don't wrap again
        if 'AppBackground(' in widget:
            return match.group(0)
        return f"{indent}AppBackground(\n{indent}  child: {widget}\n{indent})"
    
    modified = re.sub(pattern, replacer, content, flags=re.MULTILINE)
    
    # Also handle cases where body uses Container with gradient already
    # Replace existing gradient Containers at body level
    gradient_pattern = r'body:\s*Container\s*\(\s*decoration:\s*BoxDecoration\s*\(\s*gradient:[^}]+\},\s*\),\s*child:\s*'
    if re.search(gradient_pattern, modified, re.DOTALL):
        # Remove the Container wrapper, keep just the child
        modified = re.sub(
            r'body:\s*Container\s*\(\s*decoration:\s*BoxDecoration\s*\(\s*gradient:[^}]+\},\s*\),\s*child:\s*',
            'body: AppBackground(child: ',
            modified,
            flags=re.DOTALL
        )
    
    return modified

def process_file(file_path):
    """Process a single Dart file"""
    global stats
    
    stats['total_files'] += 1
    
    # Skip if in skip list
    if any(skip in str(file_path) for skip in SKIP_FILES):
        stats['skipped_files'] += 1
        print(f"⏭️  Skipped (in skip list): {file_path}")
        return
    
    try:
        with open(file_path, 'r', encoding='utf-8') as f:
            original_content = f.read()
        
        # Check if file has Scaffold
        if not has_scaffold(original_content):
            stats['skipped_files'] += 1
            print(f"⏭️  Skipped (no Scaffold): {file_path}")
            return
        
        # Check if already has AppBackground
        if has_app_background_import(original_content):
            stats['skipped_files'] += 1
            print(f"⏭️  Skipped (already has AppBackground): {file_path}")
            return
        
        # Process the file
        content = original_content
        
        # Add import
        import_path = get_import_path(file_path)
        content = add_app_background_import(content, import_path)
        
        # Wrap Scaffold body
        content = wrap_scaffold_body(content)
        
        # Only write if content changed
        if content != original_content:
            with open(file_path, 'w', encoding='utf-8') as f:
                f.write(content)
            stats['modified_files'] += 1
            print(f"✅ Modified: {file_path}")
        else:
            stats['skipped_files'] += 1
            print(f"⏭️  Skipped (no changes needed): {file_path}")
            
    except Exception as e:
        stats['errors'] += 1
        print(f"❌ Error processing {file_path}: {e}")

def main():
    """Main execution"""
    print("🚀 Starting AppBackground application script...\n")
    
    # Get workspace root
    workspace_root = Path(__file__).parent
    
    # Process all Dart files in screen directories
    for screen_dir in SCREEN_DIRS:
        dir_path = workspace_root / screen_dir
        if not dir_path.exists():
            print(f"⚠️  Directory not found: {dir_path}")
            continue
        
        print(f"\n📁 Processing directory: {screen_dir}")
        
        # Find all .dart files recursively
        dart_files = list(dir_path.rglob('*.dart'))
        print(f"   Found {len(dart_files)} Dart files\n")
        
        for dart_file in sorted(dart_files):
            process_file(dart_file)
    
    # Print summary
    print("\n" + "="*60)
    print("📊 SUMMARY")
    print("="*60)
    print(f"Total files processed: {stats['total_files']}")
    print(f"✅ Modified: {stats['modified_files']}")
    print(f"⏭️  Skipped: {stats['skipped_files']}")
    print(f"❌ Errors: {stats['errors']}")
    print("="*60)
    
    if stats['modified_files'] > 0:
        print("\n✨ Background styling applied successfully!")
        print("📝 Run 'flutter analyze' to check for any issues")
        print("🧪 Test the app to ensure everything works correctly")
    else:
        print("\n⚠️  No files were modified. All files may already have AppBackground.")

if __name__ == '__main__':
    main()
