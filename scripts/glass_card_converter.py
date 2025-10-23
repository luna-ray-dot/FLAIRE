#!/usr/bin/env python3
"""
GLASS CARD CONVERTER - Intelligent Card → GlassCard Transformation
Processes Flutter screens with sophisticated pattern matching
Author: GitHub Copilot
Date: October 11, 2025
"""

import os
import re
import sys
import json
from pathlib import Path
from typing import List, Dict, Tuple
from concurrent.futures import ThreadPoolExecutor, as_completed
from datetime import datetime

# Configuration
WORKSPACE = Path("/home/kali/Desktop/FLAIRE")
SCREENS_DIR = WORKSPACE / "lib" / "screens"
BACKUP_DIR = WORKSPACE / ".glass_backups" / datetime.now().strftime("%Y%m%d_%H%M%S")
LOG_FILE = WORKSPACE / "scripts" / "glass_converter.log"
BATCH_SIZE = 30

# Color codes for terminal output
class Colors:
    CYAN = '\033[0;36m'
    GREEN = '\033[0;32m'
    YELLOW = '\033[1;33m'
    RED = '\033[0;31m'
    BLUE = '\033[0;34m'
    MAGENTA = '\033[0;35m'
    NC = '\033[0m'  # No Color
    BOLD = '\033[1m'

def log(message: str, color: str = Colors.NC):
    """Log message to console and file"""
    colored_msg = f"{color}{message}{Colors.NC}"
    print(colored_msg)
    with open(LOG_FILE, 'a') as f:
        f.write(f"{message}\n")

def backup_file(file_path: Path) -> bool:
    """Create backup of file before modification"""
    try:
        BACKUP_DIR.mkdir(parents=True, exist_ok=True)
        backup_path = BACKUP_DIR / file_path.name
        backup_path.write_text(file_path.read_text())
        return True
    except Exception as e:
        log(f"Backup failed for {file_path.name}: {e}", Colors.RED)
        return False

def has_glass_imports(content: str) -> bool:
    """Check if file already has glass imports"""
    return 'glass_card.dart' in content

def has_gradient(content: str) -> bool:
    """Check if file already has gradient"""
    return any(term in content for term in ['gradientProvider', 'LinearGradient', 'AnimatedContainer'])

def calculate_relative_path(file_path: Path, target: str) -> str:
    """Calculate correct relative path based on file depth"""
    screens_path = WORKSPACE / "lib" / "screens"
    relative = file_path.relative_to(screens_path)
    depth = len(relative.parts) - 1  # Subtract the file itself
    
    prefix = '../' * (depth + 1)
    
    if target == 'glass_card':
        return f"{prefix}widgets/ui/glass_card.dart"
    elif target == 'gradient_provider':
        return f"{prefix}providers/gradient_theme_provider.dart"
    return ""

def add_glass_imports(file_path: Path) -> Tuple[bool, str]:
    """Add glass card imports to file"""
    try:
        content = file_path.read_text()
        
        if has_glass_imports(content):
            return True, "Already has glass imports"
        
        # Calculate correct paths
        glass_path = calculate_relative_path(file_path, 'glass_card')
        gradient_path = calculate_relative_path(file_path, 'gradient_provider')
        
        # Add imports after material import
        import_block = f"""import 'dart:ui';
import '{glass_path}';
import '{gradient_path}';
"""
        
        # Find the first import statement
        pattern = r"(import 'package:flutter/material\.dart';)"
        if re.search(pattern, content):
            content = re.sub(pattern, f"\\1\n{import_block}", content, count=1)
        else:
            # Add at the beginning
            content = import_block + "\n" + content
        
        file_path.write_text(content)
        return True, "Added glass imports"
        
    except Exception as e:
        return False, f"Error: {e}"

def transform_appbar(file_path: Path) -> Tuple[bool, str]:
    """Transform AppBar to use glass styling"""
    try:
        content = file_path.read_text()
        
        if 'glassTextStyle' in content:
            return True, "AppBar already uses glassTextStyle"
        
        # Pattern to match AppBar with title
        # This handles various AppBar formats
        appbar_patterns = [
            # Pattern 1: Simple AppBar with const Text
            (
                r'(appBar:\s*AppBar\s*\(\s*title:\s*)const\s+Text\s*\(\s*["\']([^"\']+)["\']\s*\)',
                lambda m: f"{m.group(1)}Text(\n          '{m.group(2)}',\n          style: glassTextStyle(\n            Theme.of(context).textTheme.titleLarge!,\n            color: Colors.white,\n          ),\n        )"
            ),
            # Pattern 2: AppBar with Text (no const)
            (
                r'(appBar:\s*AppBar\s*\(\s*title:\s*)Text\s*\(\s*["\']([^"\']+)["\']\s*\)',
                lambda m: f"{m.group(1)}Text(\n          '{m.group(2)}',\n          style: glassTextStyle(\n            Theme.of(context).textTheme.titleLarge!,\n            color: Colors.white,\n          ),\n        )"
            ),
        ]
        
        modified = False
        for pattern, replacement in appbar_patterns:
            if re.search(pattern, content):
                content = re.sub(pattern, replacement, content)
                modified = True
                break
        
        if not modified:
            return True, "AppBar format not recognized (manual review needed)"
        
        # Add transparent background and white icons if not present
        if 'backgroundColor:' not in content[content.find('appBar:'):content.find('appBar:') + 300]:
            content = re.sub(
                r'(appBar:\s*AppBar\s*\([^)]*?title:[^)]*?\))',
                lambda m: m.group(0)[:-1] + ',\n        backgroundColor: Colors.transparent,\n        elevation: 0,\n        iconTheme: const IconThemeData(color: Colors.white),\n      )',
                content
            )
        
        file_path.write_text(content)
        return True, "Transformed AppBar"
        
    except Exception as e:
        return False, f"Error: {e}"

def convert_card_to_glass(file_path: Path) -> Tuple[bool, str, int]:
    """Convert Card widgets to GlassCard"""
    try:
        content = file_path.read_text()
        
        # Count Card occurrences
        card_count = len(re.findall(r'\bCard\s*\(', content))
        
        if card_count == 0:
            return True, "No Card widgets found", 0
        
        converted = 0
        
        # Pattern 1: Card with child and padding inside
        # Card(child: Padding(padding: ..., child: ...))
        # → GlassCard(padding: ..., child: ...)
        pattern1 = r'Card\s*\(\s*child:\s*Padding\s*\(\s*padding:\s*([^,]+),\s*child:\s*'
        if re.search(pattern1, content):
            content = re.sub(pattern1, r'GlassCard(\n        padding: \1,\n        child: ', content)
            converted += len(re.findall(pattern1, content))
        
        # Pattern 2: Card with elevation and child
        # Card(elevation: X, child: ...) → GlassCard(child: ...)
        pattern2 = r'Card\s*\(\s*elevation:\s*[0-9.]+,\s*child:\s*'
        if re.search(pattern2, content):
            content = re.sub(pattern2, 'GlassCard(\n        child: ', content)
            converted += len(re.findall(pattern2, content))
        
        # Pattern 3: Simple Card with just child
        # Card(child: ...) → GlassCard(child: ...)
        pattern3 = r'Card\s*\(\s*child:\s*'
        remaining = len(re.findall(pattern3, content))
        if remaining > 0:
            content = re.sub(pattern3, 'GlassCard(\n        child: ', content)
            converted += remaining
        
        file_path.write_text(content)
        return True, f"Converted {converted} Card widgets", converted
        
    except Exception as e:
        return False, f"Error: {e}", 0

def add_white_text_styling(file_path: Path) -> Tuple[bool, str]:
    """Add white color to important text elements"""
    try:
        content = file_path.read_text()
        
        # Pattern: Text widgets without style in titles/labels
        # This is conservative - only adds to obvious cases
        
        # SwitchListTile titles
        pattern1 = r'(SwitchListTile\s*\([^)]*?title:\s*)Text\s*\(\s*(["\'][^"\']+["\'])\s*\)'
        if re.search(pattern1, content):
            content = re.sub(
                pattern1,
                lambda m: f"{m.group(1)}Text(\n              {m.group(2)},\n              style: glassTextStyle(\n                Theme.of(context).textTheme.bodyLarge!,\n                color: Colors.white,\n              ),\n            )",
                content
            )
        
        # Add white activeColor to Switch widgets
        if 'SwitchListTile' in content and 'activeColor:' not in content:
            content = re.sub(
                r'(SwitchListTile\s*\([^)]*?value:[^,]+,)',
                r'\1\n          activeColor: Colors.white,',
                content
            )
        
        file_path.write_text(content)
        return True, "Added white text styling"
        
    except Exception as e:
        return False, f"Error: {e}"

def process_screen(file_path: Path) -> Dict:
    """Process a single screen file"""
    result = {
        'file': file_path.name,
        'path': str(file_path),
        'success': True,
        'steps': []
    }
    
    log(f"\n{Colors.CYAN}Processing: {file_path.name}{Colors.NC}")
    
    # Backup
    if not backup_file(file_path):
        result['success'] = False
        result['steps'].append(('Backup', False, 'Backup failed'))
        return result
    result['steps'].append(('Backup', True, 'Created backup'))
    
    # Step 1: Add imports
    success, msg = add_glass_imports(file_path)
    result['steps'].append(('Imports', success, msg))
    log(f"  {'✓' if success else '✗'} Imports: {msg}", Colors.GREEN if success else Colors.RED)
    
    # Step 2: Transform AppBar
    success, msg = transform_appbar(file_path)
    result['steps'].append(('AppBar', success, msg))
    log(f"  {'✓' if success else '✗'} AppBar: {msg}", Colors.GREEN if success else Colors.YELLOW)
    
    # Step 3: Convert Cards
    success, msg, count = convert_card_to_glass(file_path)
    result['steps'].append(('Cards', success, msg))
    log(f"  {'✓' if success else '✗'} Cards: {msg}", Colors.GREEN if success else Colors.RED)
    
    # Step 4: Add white text styling
    success, msg = add_white_text_styling(file_path)
    result['steps'].append(('Styling', success, msg))
    log(f"  {'✓' if success else '✗'} Styling: {msg}", Colors.GREEN if success else Colors.RED)
    
    return result

def get_batch_screens() -> List[Path]:
    """Get list of screens to process in this batch"""
    screens = [
        # Settings
        "settings/sound_settings_screen.dart",
        "notifications/smart_notification_settings_screen.dart",
        "settings/ai_tutor_settings_screen.dart",
        "settings/study_preferences_screen.dart",
        "settings/study_goals_screen.dart",
        
        # Profile
        "profile/edit_profile_screen.dart",
        "profile/achievements_screen.dart",
        "profile/study_stats_screen.dart",
        "profile/help_support_screen.dart",
        "profile/live_chat_screen.dart",
        
        # Study
        "study/study_screen.dart",
        "study/subjects_screen.dart",
        "study/add_subject_screen.dart",
        "study/flashcard_player_screen.dart",
        "study/flashcard_session_screen.dart",
        "study/study_plan_builder_screen.dart",
        
        # Exams
        "exams/exams_screen.dart",
        "exams/exam_creation_screen.dart",
        "exams/exam_taking_screen.dart",
        "exams/exam_results_screen.dart",
        "exams/exam_editing_screen.dart",
        "exams/exam_management_screen.dart",
        "exams/question_management_screen.dart",
        "exams/add_edit_question_screen.dart",
        
        # Social
        "social/friends_screen.dart",
        "social/study_buddy_matching_screen.dart",
        "social/collaborative_notes_screen.dart",
        "social/collaborative_note_editor_screen.dart",
        "study_rooms/study_rooms_screen.dart",
        "groups/groups_screen.dart",
    ]
    
    # Convert to Path objects and filter existing
    paths = []
    for screen in screens:
        path = SCREENS_DIR / screen
        if path.exists():
            paths.append(path)
        else:
            log(f"⚠ Not found: {screen}", Colors.YELLOW)
    
    return paths[:BATCH_SIZE]

def generate_report(results: List[Dict], duration: float):
    """Generate markdown report"""
    report_path = WORKSPACE / "scripts" / f"glass_conversion_report_{datetime.now().strftime('%Y%m%d_%H%M%S')}.md"
    
    total = len(results)
    successful = sum(1 for r in results if r['success'])
    
    with open(report_path, 'w') as f:
        f.write(f"# Glass Card Conversion Report\n\n")
        f.write(f"**Generated:** {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}\n\n")
        f.write(f"**Duration:** {duration:.2f} seconds\n\n")
        f.write(f"**Total Screens:** {total}\n")
        f.write(f"**Successful:** {successful}\n")
        f.write(f"**Failed:** {total - successful}\n\n")
        
        f.write("## Detailed Results\n\n")
        
        for result in results:
            status = "✅" if result['success'] else "❌"
            f.write(f"### {status} {result['file']}\n\n")
            
            for step_name, success, msg in result['steps']:
                step_status = "✓" if success else "✗"
                f.write(f"- {step_status} **{step_name}:** {msg}\n")
            
            f.write("\n")
        
        f.write("## Next Steps\n\n")
        f.write("1. Run `flutter analyze` to check for errors\n")
        f.write("2. Review screens with warnings\n")
        f.write("3. Add gradient backgrounds where needed\n")
        f.write("4. Test each screen in the app\n\n")
        
        f.write(f"**Backups:** `{BACKUP_DIR}`\n")
    
    log(f"\n{Colors.GREEN}✓ Report generated: {report_path.name}{Colors.NC}")

def main():
    """Main execution"""
    print(f"{Colors.CYAN}{'='*60}{Colors.NC}")
    print(f"{Colors.CYAN}{'GLASS CARD CONVERTER v2.0':^60}{Colors.NC}")
    print(f"{Colors.CYAN}{'Intelligent Card → GlassCard Transformation':^60}{Colors.NC}")
    print(f"{Colors.CYAN}{'='*60}{Colors.NC}\n")
    
    # Setup
    LOG_FILE.parent.mkdir(parents=True, exist_ok=True)
    LOG_FILE.write_text(f"Conversion started at {datetime.now()}\n\n")
    
    # Get screens
    screens = get_batch_screens()
    log(f"{Colors.BLUE}Found {len(screens)} screens to process{Colors.NC}")
    
    if len(screens) == 0:
        log("No screens to process!", Colors.RED)
        return
    
    # Process screens
    start_time = datetime.now()
    results = []
    
    # Sequential processing (safer for file operations)
    for screen in screens:
        result = process_screen(screen)
        results.append(result)
    
    duration = (datetime.now() - start_time).total_seconds()
    
    # Generate report
    generate_report(results, duration)
    
    # Summary
    successful = sum(1 for r in results if r['success'])
    print(f"\n{Colors.CYAN}{'='*60}{Colors.NC}")
    print(f"{Colors.GREEN}✓ Processed: {successful}/{len(results)} screens{Colors.NC}")
    print(f"{Colors.BLUE}⏱ Duration: {duration:.2f} seconds{Colors.NC}")
    print(f"{Colors.YELLOW}📁 Backups: {BACKUP_DIR}{Colors.NC}")
    print(f"{Colors.CYAN}{'='*60}{Colors.NC}\n")
    
    log(f"\n{Colors.MAGENTA}Next: Run 'flutter analyze lib/screens/' to check for errors{Colors.NC}")

if __name__ == '__main__':
    main()
