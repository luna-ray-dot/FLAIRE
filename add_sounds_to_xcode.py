#!/usr/bin/env python3
"""
Automatically add .aiff sound files to Xcode project.
This script modifies the project.pbxproj file directly.
"""

import os
import uuid
import re

# Paths
SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
PROJECT_FILE = os.path.join(SCRIPT_DIR, "ios/Runner.xcodeproj/project.pbxproj")
SOUNDS_DIR = os.path.join(SCRIPT_DIR, "ios/Runner")

# Sound files to add
SOUND_FILES = [
    "message_received.aiff",
    "mention.aiff",
    "achievement.aiff",
    "levelup.aiff",
    "alert.aiff",
    "notification.aiff"
]

def generate_uuid():
    """Generate a 24-character uppercase hex ID (Xcode style)"""
    return uuid.uuid4().hex[:24].upper()

def backup_project_file():
    """Create a backup of the project file"""
    backup_path = PROJECT_FILE + ".backup"
    with open(PROJECT_FILE, 'r') as f:
        content = f.read()
    with open(backup_path, 'w') as f:
        f.write(content)
    print(f"✅ Created backup: {backup_path}")

def check_if_file_exists(content, filename):
    """Check if file is already in the project"""
    return filename in content

def add_sounds_to_xcode():
    """Main function to add sound files to Xcode project"""
    
    # Check if project file exists
    if not os.path.exists(PROJECT_FILE):
        print(f"❌ Error: Project file not found: {PROJECT_FILE}")
        print("   Make sure you're running this from the FLAIRE directory.")
        return False
    
    # Check if sound files exist
    missing_files = []
    for sound_file in SOUND_FILES:
        sound_path = os.path.join(SOUNDS_DIR, sound_file)
        if not os.path.exists(sound_path):
            missing_files.append(sound_file)
    
    if missing_files:
        print(f"❌ Error: Sound files not found:")
        for f in missing_files:
            print(f"   - {f}")
        return False
    
    # Backup project file
    backup_project_file()
    
    # Read project file
    with open(PROJECT_FILE, 'r') as f:
        content = f.read()
    
    # Check which files need to be added
    files_to_add = []
    for sound_file in SOUND_FILES:
        if not check_if_file_exists(content, sound_file):
            files_to_add.append(sound_file)
        else:
            print(f"⏭️  {sound_file} already in project, skipping...")
    
    if not files_to_add:
        print("\n✅ All sound files are already in the Xcode project!")
        return True
    
    print(f"\n📝 Adding {len(files_to_add)} sound files to Xcode project...\n")
    
    # Generate UUIDs for each file (need 2 per file: PBXFileReference and PBXBuildFile)
    file_refs = {}
    build_files = {}
    for sound_file in files_to_add:
        file_refs[sound_file] = generate_uuid()
        build_files[sound_file] = generate_uuid()
    
    # Find the PBXFileReference section
    pbx_file_ref_pattern = r'(/\* Begin PBXFileReference section \*/)'
    
    # Add PBXFileReference entries
    file_ref_entries = []
    for sound_file in files_to_add:
        entry = f"\t\t{file_refs[sound_file]} /* {sound_file} */ = {{isa = PBXFileReference; lastKnownFileType = audio.aiff; path = {sound_file}; sourceTree = \"<group>\"; }};"
        file_ref_entries.append(entry)
        print(f"   + Adding file reference: {sound_file}")
    
    file_ref_block = "\n".join(file_ref_entries) + "\n"
    content = re.sub(pbx_file_ref_pattern, r'\1\n' + file_ref_block, content)
    
    # Add PBXBuildFile entries
    pbx_build_file_pattern = r'(/\* Begin PBXBuildFile section \*/)'
    
    build_file_entries = []
    for sound_file in files_to_add:
        entry = f"\t\t{build_files[sound_file]} /* {sound_file} in Resources */ = {{isa = PBXBuildFile; fileRef = {file_refs[sound_file]} /* {sound_file} */; }};"
        build_file_entries.append(entry)
        print(f"   + Adding build file: {sound_file}")
    
    build_file_block = "\n".join(build_file_entries) + "\n"
    content = re.sub(pbx_build_file_pattern, r'\1\n' + build_file_block, content)
    
    # Add to Resources build phase (PBXResourcesBuildPhase)
    # Find the "Copy Bundle Resources" section
    resources_pattern = r'(files = \([^)]*?)\);.*?name = "?Resources"?;'
    
    def add_to_resources(match):
        files_list = match.group(1)
        new_entries = []
        for sound_file in files_to_add:
            new_entries.append(f"\n\t\t\t\t{build_files[sound_file]} /* {sound_file} in Resources */,")
        return files_list + "".join(new_entries) + '\n\t\t\t);' + match.group(0)[match.end(1)-match.start(0):-1]
    
    # Find and update the Resources build phase
    resources_match = re.search(r'\/\* Resources \*\/ = \{[^}]*?files = \(([^)]*)\);', content, re.DOTALL)
    if resources_match:
        old_section = resources_match.group(0)
        files_section = resources_match.group(1)
        
        new_files = []
        for sound_file in files_to_add:
            new_files.append(f"\n\t\t\t\t{build_files[sound_file]} /* {sound_file} in Resources */,")
        
        new_files_section = files_section + "".join(new_files)
        new_section = old_section.replace(files_section, new_files_section)
        content = content.replace(old_section, new_section)
        print(f"   + Added to Copy Bundle Resources")
    
    # Add to Runner group (file listing in sidebar)
    # Find the Runner group that contains other files
    runner_group_pattern = r'(97C146F01CF9000F007C117D \/\* Runner \*\/ = \{[^}]*?children = \([^)]*?)(\);)'
    
    def add_to_runner_group(match):
        children_list = match.group(1)
        new_entries = []
        for sound_file in files_to_add:
            new_entries.append(f"\n\t\t\t\t{file_refs[sound_file]} /* {sound_file} */,")
        return children_list + "".join(new_entries) + '\n\t\t\t' + match.group(2)
    
    content = re.sub(runner_group_pattern, add_to_runner_group, content, flags=re.DOTALL)
    print(f"   + Added to Runner group")
    
    # Write updated project file
    with open(PROJECT_FILE, 'w') as f:
        f.write(content)
    
    print(f"\n✅ Successfully added {len(files_to_add)} sound files to Xcode project!")
    print(f"\n📁 Modified: {PROJECT_FILE}")
    print(f"💾 Backup saved: {PROJECT_FILE}.backup")
    print(f"\n🎯 Next steps:")
    print(f"   1. Open Xcode: open ios/Runner.xcworkspace")
    print(f"   2. Verify files appear in Runner folder")
    print(f"   3. Build and test: flutter run -d ios")
    
    return True

if __name__ == "__main__":
    print("🎵 Xcode Sound File Automation Script\n")
    print("=" * 50)
    
    success = add_sounds_to_xcode()
    
    if success:
        print("\n" + "=" * 50)
        print("✅ DONE! Sound files added to Xcode project.")
    else:
        print("\n" + "=" * 50)
        print("❌ FAILED! Please check the errors above.")
        print("\nTo restore backup:")
        print(f"   cp {PROJECT_FILE}.backup {PROJECT_FILE}")
