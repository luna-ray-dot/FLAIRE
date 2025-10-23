#!/usr/bin/env python3
"""
Batch transform AppBars to glass morphism style
"""
import os
import re
from pathlib import Path

BASE_DIR = Path("/home/kali/Desktop/FLAIRE")

SCREENS = [
    "lib/screens/ai_tutor/ai_tutor_advanced_screen.dart",
    "lib/screens/ai_tutor/ai_tutor_chat_screen.dart",
    "lib/screens/ai_tutor/ai_tutor_history_screen.dart",
    "lib/screens/ai_tutor/ai_tutor_main_screen.dart",
    "lib/screens/ai_tutor/image_analysis_screen.dart",
    "lib/screens/ai_tutor/practice_session_screen.dart",
    "lib/screens/ai_tutor/problem_solving_screen.dart",
    "lib/screens/battle/battle_results_screen.dart",
    "lib/screens/battle/create_enhanced_battle_screen.dart",
    "lib/screens/battle/enhanced_battle_results_screen.dart",
    "lib/screens/battle/enhanced_battle_screen.dart",
    "lib/screens/battle/waiting_room_screen.dart",
]

def transform_appbar(filepath):
    """Transform AppBar to glass style"""
    full_path = BASE_DIR / filepath
    
    with open(full_path, 'r', encoding='utf-8') as f:
        content = f.read()
    
    original = content
    
    # Pattern 1: Simple title with const Text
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
    
    content = re.sub(pattern1, replace1, content)
    
    # Pattern 2: Simple title with Text (no const)
    pattern2 = r'appBar:\s+AppBar\(\s+title:\s+Text\(([^)]+)\),'
    def replace2(m):
        title_expr = m.group(1).strip()
        if 'style:' not in title_expr:  # Only if not already styled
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
        return m.group(0)
    
    content = re.sub(pattern2, replace2, content)
    
    # Remove old backgroundColor/foregroundColor if present
    content = re.sub(r',\s+backgroundColor:\s+Colors\.\w+', '', content)
    content = re.sub(r',\s+foregroundColor:\s+Colors\.\w+', '', content)
    
    if content != original:
        with open(full_path, 'w', encoding='utf-8') as f:
            f.write(content)
        print(f"✅ AppBar transformed: {filepath}")
        return True
    else:
        print(f"⏭️  No AppBar changes: {filepath}")
        return False

def main():
    print("🎨 Transforming AppBars...\n")
    count = 0
    for screen in SCREENS:
        if transform_appbar(screen):
            count += 1
    print(f"\n✨ {count}/{len(SCREENS)} AppBars transformed!")

if __name__ == "__main__":
    main()
