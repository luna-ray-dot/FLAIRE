#!/usr/bin/env python3
"""
Comprehensive batch transform all remaining screens
"""
import os
import re
import sys
from pathlib import Path

BASE_DIR = Path("/home/kali/Desktop/FLAIRE")

def get_all_screens_with_static_gradients():
    """Find all screens with static gradients"""
    import subprocess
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
                    if 'decoration: const BoxDecoration' in content:
                        screens.append(file)
            except:
                pass
    
    return screens

def transform_file(filepath):
    """Comprehensive transformation"""
    full_path = BASE_DIR / filepath
    
    with open(full_path, 'r', encoding='utf-8') as f:
        content = f.read()
    
    original = content
    changed = False
    
    # 1. Add dart:ui if missing
    if 'import \'dart:ui\';' not in content and 'import "dart:ui";' not in content:
        dart_import_match = re.search(r'(import\s+[\'"]dart:[^\'"]+[\'"];)', content)
        if dart_import_match:
            last_dart = dart_import_match.group(0)
            content = content.replace(last_dart, f"{last_dart}\nimport 'dart:ui';", 1)
            changed = True
        else:
            first_import = re.search(r'^(import\s+)', content, re.MULTILINE)
            if first_import:
                content = content[:first_import.start()] + "import 'dart:ui';\n" + content[first_import.start():]
                changed = True
    
    # 2. Add glass_card import if missing  
    if 'glass_card.dart' not in content:
        widget_import = re.search(r'(import\s+[\'"]\.\.\/\.\.\/widgets\/[^\'"]+[\'"];)', content)
        if widget_import:
            last_widget = widget_import.group(0)
            content = content.replace(last_widget, f"{last_widget}\nimport '../../widgets/ui/glass_card.dart';", 1)
            changed = True
    
    # 3. Transform static gradients to dynamic
    static_gradient_pattern = r'decoration:\s+const\s+BoxDecoration\(\s+gradient:\s+LinearGradient\([^)]+\),\s+\)'
    if re.search(static_gradient_pattern, content, re.DOTALL):
        content = re.sub(
            static_gradient_pattern,
            'decoration: BoxDecoration(\\n          gradient: gradientProvider.currentGradient,\\n        )',
            content,
            flags=re.DOTALL
        )
        changed = True
    
    # 4. Transform AppBars - Simple const Text pattern
    appbar_pattern1 = r"(appBar:\s+AppBar\(\s+)(title:\s+const\s+Text\('([^']+)'\),)"
    def replace_appbar1(m):
        indent = m.group(1)
        title = m.group(3)
        return f"""{indent}title: Text(
          '{title}',
          style: glassTextStyle(
            Theme.of(context).textTheme.titleLarge!,
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),"""
    
    if re.search(appbar_pattern1, content):
        content = re.sub(appbar_pattern1, replace_appbar1, content)
        changed = True
    
    # 5. Remove old AppBar colors
    content = re.sub(r',\s+backgroundColor:\s+Colors\.\w+\n', ',\n', content)
    content = re.sub(r',\s+foregroundColor:\s+Colors\.\w+\n', ',\n', content)
    
    if content != original:
        with open(full_path, 'w', encoding='utf-8') as f:
            f.write(content)
        return True
    return False

def main():
    print("🚀 Comprehensive batch transformation starting...\n")
    
    screens = get_all_screens_with_static_gradients()
    print(f"📊 Found {len(screens)} screens to transform\n")
    
    transformed = 0
    for screen in screens:
        if transform_file(screen):
            print(f"✅ {screen}")
            transformed += 1
        else:
            print(f"⏭️  {screen}")
    
    print(f"\n✨ Completed! {transformed}/{len(screens)} screens transformed")

if __name__ == "__main__":
    main()
