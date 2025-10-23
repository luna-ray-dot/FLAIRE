#!/usr/bin/env python3
"""Remove unused key parameters from widget constructors"""

import re

files_and_lines = [
    ("lib/widgets/accessibility/accessibility_widgets.dart", [137, 209]),
    ("lib/widgets/analytics/analytics_widgets.dart", [66, 169, 198, 305, 391, 435, 548, 604]),
    ("lib/widgets/leaderboard/leaderboard_widgets.dart", [142, 174, 215, 258, 491, 543, 572]),
    ("lib/widgets/offline/offline_widgets.dart", [420]),
    ("lib/widgets/quests/quest_widgets.dart", [418]),
    ("lib/widgets/scheduler/scheduler_widgets.dart", [128, 315, 514]),
    ("lib/widgets/theme/theme_widgets.dart", [106, 267]),
    ("lib/widgets/xp/xp_widgets.dart", [145]),
]

for file_path, lines in files_and_lines:
    with open(file_path, 'r') as f:
        content = f.readlines()
    
    # Sort lines in reverse to avoid index shifting
    for line_num in sorted(lines, reverse=True):
        line_idx = line_num - 1  # Convert to 0-indexed
        line = content[line_idx]
        
        # Remove super.key parameter
        # Patterns: {super.key}, {super.key,}, or just super.key
        new_line = re.sub(r'\{\s*super\.key\s*,?\s*\}', '()', line)
        new_line = re.sub(r',?\s*super\.key\s*,?', '', new_line)
        
        # If only whitespace between (), make it empty
        new_line = re.sub(r'\(\s+\)', '()', new_line)
        
        # Clean up double commas
        new_line = re.sub(r',\s*,', ',', new_line)
        # Remove trailing comma before )
        new_line = re.sub(r',\s*\)', ')', new_line)
        
        content[line_idx] = new_line
    
    with open(file_path, 'w') as f:
        f.writelines(content)
    
    print(f"✅ Fixed {len(lines)} unused parameters in {file_path}")

print("\n✅ All unused key parameters removed!")
