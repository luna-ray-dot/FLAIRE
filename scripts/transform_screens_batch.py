#!/usr/bin/env python3
"""
Batch transform screens to glass morphism style
"""
import os
import re
from pathlib import Path

SCREENS_TO_TRANSFORM = [
    "lib/screens/ai_tutor/ai_tutor_advanced_screen.dart",
    "lib/screens/ai_tutor/ai_tutor_chat_screen.dart",
    "lib/screens/ai_tutor/ai_tutor_history_screen.dart",
    "lib/screens/ai_tutor/ai_tutor_main_screen.dart",
    "lib/screens/ai_tutor/ai_tutor_settings_screen.dart",
    "lib/screens/ai_tutor/image_analysis_screen.dart",
    "lib/screens/ai_tutor/practice_session_screen.dart",
    "lib/screens/ai_tutor/problem_solving_screen.dart",
    "lib/screens/battle/battle_results_screen.dart",
    "lib/screens/battle/create_enhanced_battle_screen.dart",
    "lib/screens/battle/enhanced_battle_results_screen.dart",
    "lib/screens/battle/enhanced_battle_screen.dart",
    "lib/screens/battle/waiting_room_screen.dart",
]

BASE_DIR = Path("/home/kali/Desktop/FLAIRE")

def transform_file(filepath):
    """Transform a single screen file"""
    full_path = BASE_DIR / filepath
    
    if not full_path.exists():
        print(f"⚠️  File not found: {filepath}")
        return False
    
    with open(full_path, 'r', encoding='utf-8') as f:
        content = f.read()
    
    original_content = content
    
    # Check if already has dart:ui
    if 'import \'dart:ui\';' not in content and 'import "dart:ui";' not in content:
        # Add dart:ui import at the beginning after any existing dart imports
        dart_import_pattern = r'(import\s+[\'"]dart:[^\'"]+[\'"];)'
        dart_imports = re.findall(dart_import_pattern, content)
        if dart_imports:
            last_dart_import = dart_imports[-1]
            content = content.replace(last_dart_import, f"{last_dart_import}\nimport 'dart:ui';", 1)
        else:
            # No dart imports, add before first import
            first_import_match = re.search(r'^(import\s+)', content, re.MULTILINE)
            if first_import_match:
                insert_pos = first_import_match.start()
                content = content[:insert_pos] + "import 'dart:ui';\n" + content[insert_pos:]
    
    # Check if already has glass_card import
    if 'glass_card.dart' not in content:
        # Add glass_card import after providers/widgets imports
        widget_import_pattern = r'(import\s+[\'"]\.\.\/\.\.\/widgets\/[^\'"]+[\'"];)'
        widget_imports = re.findall(widget_import_pattern, content)
        if widget_imports:
            last_widget_import = widget_imports[-1]
            content = content.replace(last_widget_import, f"{last_widget_import}\nimport '../../widgets/ui/glass_card.dart';", 1)
        else:
            # Try after provider imports
            provider_import_pattern = r'(import\s+[\'"]\.\.\/\.\.\/providers\/[^\'"]+[\'"];)'
            provider_imports = re.findall(provider_import_pattern, content)
            if provider_imports:
                last_provider_import = provider_imports[-1]
                content = content.replace(last_provider_import, f"{last_provider_import}\nimport '../../widgets/ui/glass_card.dart';", 1)
    
    # Transform static gradient to dynamic
    gradient_pattern = r'decoration:\s+const\s+BoxDecoration\(\s+gradient:\s+LinearGradient\([^)]+\),\s+\)'
    if re.search(gradient_pattern, content, re.DOTALL):
        content = re.sub(
            gradient_pattern,
            'decoration: BoxDecoration(\\n          gradient: gradientProvider.currentGradient,\\n        )',
            content,
            flags=re.DOTALL
        )
    
    if content != original_content:
        with open(full_path, 'w', encoding='utf-8') as f:
            f.write(content)
        print(f"✅ Transformed: {filepath}")
        return True
    else:
        print(f"⏭️  Skipped (no changes): {filepath}")
        return False

def main():
    print("🚀 Starting batch screen transformation...\n")
    
    transformed = 0
    for screen in SCREENS_TO_TRANSFORM:
        if transform_file(screen):
            transformed += 1
    
    print(f"\n✨ Transformation complete! {transformed}/{len(SCREENS_TO_TRANSFORM)} screens transformed.")

if __name__ == "__main__":
    main()
