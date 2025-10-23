#!/usr/bin/env python3
"""
Transform all 73 remaining screens to glass morphism style
Handles: imports, gradients, AppBars comprehensively
"""
import os
import re
import subprocess
from pathlib import Path

BASE_DIR = Path("/home/kali/Desktop/FLAIRE")

def get_screens_without_glass():
    """Get all screens without glassTextStyle"""
    result = subprocess.run(
        ['find', 'lib/screens', '-name', '*_screen.dart', '-type', 'f'],
        cwd=BASE_DIR,
        capture_output=True,
        text=True
    )
    
    screens = []
    for file in result.stdout.strip().split('\n'):
        if file:
            full_path = BASE_DIR / file
            try:
                with open(full_path, 'r', encoding='utf-8') as f:
                    content = f.read()
                    if 'glassTextStyle' not in content:
                        screens.append(file)
            except:
                pass
    
    return screens

def add_imports(content):
    """Add necessary imports"""
    changed = False
    
    # Add dart:ui
    if "import 'dart:ui';" not in content and 'import "dart:ui";' not in content:
        # Find last dart import
        dart_imports = list(re.finditer(r"import\s+['\"]dart:[^'\"]+['\"];", content))
        if dart_imports:
            last_dart = dart_imports[-1]
            insert_pos = last_dart.end()
            content = content[:insert_pos] + "\nimport 'dart:ui';" + content[insert_pos:]
            changed = True
        else:
            # Add before first import
            first_import = re.search(r"^import\s+", content, re.MULTILINE)
            if first_import:
                insert_pos = first_import.start()
                content = content[:insert_pos] + "import 'dart:ui';\n" + content[insert_pos:]
                changed = True
    
    # Add glass_card.dart
    if 'glass_card.dart' not in content:
        # Find last widgets import
        widget_imports = list(re.finditer(r"import\s+['\"]\.\.\/\.\.\/widgets\/[^'\"]+['\"];", content))
        if widget_imports:
            last_widget = widget_imports[-1]
            insert_pos = last_widget.end()
            content = content[:insert_pos] + "\nimport '../../widgets/ui/glass_card.dart';" + content[insert_pos:]
            changed = True
        else:
            # Try after providers
            provider_imports = list(re.finditer(r"import\s+['\"]\.\.\/\.\.\/providers\/[^'\"]+['\"];", content))
            if provider_imports:
                last_provider = provider_imports[-1]
                insert_pos = last_provider.end()
                content = content[:insert_pos] + "\nimport '../../widgets/ui/glass_card.dart';" + content[insert_pos:]
                changed = True
    
    return content, changed

def transform_gradients(content):
    """Transform static gradients to dynamic"""
    changed = False
    
    # Pattern 1: const BoxDecoration with gradient
    pattern1 = r'decoration:\s+const\s+BoxDecoration\(\s+gradient:\s+LinearGradient\([^)]+\),?\s*\)'
    if re.search(pattern1, content, re.DOTALL):
        content = re.sub(
            pattern1,
            'decoration: BoxDecoration(\n          gradient: gradientProvider.currentGradient,\n        )',
            content,
            flags=re.DOTALL
        )
        changed = True
    
    # Pattern 2: BoxDecoration with const gradient inside
    pattern2 = r'decoration:\s+BoxDecoration\(\s+gradient:\s+const\s+LinearGradient\([^)]+\),?\s*\)'
    if re.search(pattern2, content, re.DOTALL):
        content = re.sub(
            pattern2,
            'decoration: BoxDecoration(\n          gradient: gradientProvider.currentGradient,\n        )',
            content,
            flags=re.DOTALL
        )
        changed = True
    
    return content, changed

def transform_appbar(content):
    """Transform AppBar to glass style"""
    changed = False
    
    # Pattern 1: Simple const Text title
    pattern1 = r"appBar:\s+AppBar\(\s+title:\s+const\s+Text\('([^']+)'\),"
    
    def replace1(m):
        title = m.group(1)
        return f"""appBar: AppBar(
        title: Text(
          '{title}',
          style: glassTextStyle(
            Theme.of(context).textTheme.titleLarge!,
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),"""
    
    if re.search(pattern1, content):
        content = re.sub(pattern1, replace1, content)
        changed = True
    
    # Pattern 2: Text with string interpolation
    pattern2 = r'appBar:\s+AppBar\(\s+title:\s+Text\(([^,]+)\),'
    
    def replace2(m):
        title_expr = m.group(1).strip()
        # Skip if already has style
        if 'style:' in title_expr:
            return m.group(0)
        return f"""appBar: AppBar(
        title: Text(
          {title_expr},
          style: glassTextStyle(
            Theme.of(context).textTheme.titleLarge!,
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),"""
    
    if re.search(pattern2, content):
        new_content = re.sub(pattern2, replace2, content)
        if new_content != content:
            content = new_content
            changed = True
    
    # Remove old AppBar colors
    content = re.sub(r',?\s+backgroundColor:\s+Colors\.\w+,?\s*\n', '\n', content)
    content = re.sub(r',?\s+foregroundColor:\s+Colors\.\w+,?\s*\n', '\n', content)
    
    return content, changed

def transform_file(filepath):
    """Comprehensive file transformation"""
    full_path = BASE_DIR / filepath
    
    try:
        with open(full_path, 'r', encoding='utf-8') as f:
            content = f.read()
    except Exception as e:
        print(f"❌ Error reading {filepath}: {e}")
        return False
    
    original = content
    total_changed = False
    
    # 1. Add imports
    content, changed = add_imports(content)
    total_changed = total_changed or changed
    
    # 2. Transform gradients
    content, changed = transform_gradients(content)
    total_changed = total_changed or changed
    
    # 3. Transform AppBar
    content, changed = transform_appbar(content)
    total_changed = total_changed or changed
    
    if total_changed:
        try:
            with open(full_path, 'w', encoding='utf-8') as f:
                f.write(content)
            return True
        except Exception as e:
            print(f"❌ Error writing {filepath}: {e}")
            return False
    
    return False

def main():
    print("🚀 COMPREHENSIVE TRANSFORMATION - 73 Remaining Screens\n")
    print("=" * 60)
    
    screens = get_screens_without_glass()
    total = len(screens)
    
    print(f"📊 Found {total} screens to transform\n")
    
    transformed = 0
    errors = 0
    
    for i, screen in enumerate(screens, 1):
        try:
            if transform_file(screen):
                print(f"✅ [{i:2d}/{total}] {screen}")
                transformed += 1
            else:
                print(f"⏭️  [{i:2d}/{total}] {screen} (no changes needed)")
        except Exception as e:
            print(f"❌ [{i:2d}/{total}] {screen} - ERROR: {e}")
            errors += 1
    
    print("\n" + "=" * 60)
    print(f"✨ TRANSFORMATION COMPLETE!")
    print(f"   Transformed: {transformed}/{total}")
    print(f"   Errors: {errors}")
    print(f"   No changes needed: {total - transformed - errors}")
    print("=" * 60)

if __name__ == "__main__":
    main()
