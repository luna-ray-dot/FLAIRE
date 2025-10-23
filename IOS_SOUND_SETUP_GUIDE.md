# 🎵 iOS Sound Setup Guide for Xcode

## ✅ **Your Sound Files Are Ready**

All 6 `.aiff` sound files are already generated in:
```
ios/Runner/
├── message_received.aiff
├── mention.aiff
├── achievement.aiff
├── levelup.aiff
├── alert.aiff
└── notification.aiff
```

---

## 📱 **Step-by-Step: Add Sounds to Xcode**

### **Method 1: Using Terminal (Easiest)**

If Xcode didn't open automatically, run:
```bash
cd /home/kali/Desktop/FLAIRE
open ios/Runner.xcworkspace
```

### **Method 2: Manual Xcode Steps**

#### **Step 1: Open the Xcode Project**
```bash
cd /home/kali/Desktop/FLAIRE
open ios/Runner.xcworkspace
```
⚠️ **Important**: Open `.xcworkspace`, NOT `.xcodeproj`!

#### **Step 2: Wait for Xcode to Fully Load**
- Wait for "Indexing..." to complete (top of Xcode window)
- You'll see the Runner project in the left sidebar

#### **Step 3: Locate the Sound Files**
In Finder, navigate to:
```
/home/kali/Desktop/FLAIRE/ios/Runner/
```
You should see 6 `.aiff` files

#### **Step 4: Add Files to Xcode**

**Option A: Drag & Drop (Simplest)**
1. In Xcode, locate the **"Runner"** folder in the left sidebar (blue icon)
2. Open a Finder window showing `ios/Runner/` with the `.aiff` files
3. **Drag all 6 `.aiff` files** from Finder into the **Runner folder** in Xcode
4. A dialog will appear with options:

   **✅ CHECK THESE:**
   - ☑️ **"Copy items if needed"**
   - ☑️ **"Create groups"** (NOT "Create folder references")
   - ☑️ **"Add to targets: Runner"** (make sure Runner is checked)

5. Click **"Finish"**

**Option B: Right-Click Method**
1. In Xcode's left sidebar, **right-click** on the **"Runner"** folder (blue icon)
2. Select **"Add Files to Runner..."**
3. Navigate to `/home/kali/Desktop/FLAIRE/ios/Runner/`
4. **Select all 6 `.aiff` files** (hold Cmd and click each file)
5. At the bottom of the dialog:
   
   **✅ CHECK THESE:**
   - ☑️ **"Copy items if needed"**
   - ☑️ **"Create groups"**
   - ☑️ **"Add to targets: Runner"**

6. Click **"Add"**

#### **Step 5: Verify Files Were Added**

1. In Xcode's left sidebar, expand the **Runner** folder
2. You should see all 6 `.aiff` files listed:
   ```
   Runner/
   ├── AppDelegate.swift
   ├── Assets.xcassets
   ├── Base.lproj
   ├── Info.plist
   ├── achievement.aiff ✅
   ├── alert.aiff ✅
   ├── levelup.aiff ✅
   ├── mention.aiff ✅
   ├── message_received.aiff ✅
   └── notification.aiff ✅
   ```

3. Click on any `.aiff` file in Xcode
4. In the right sidebar (File Inspector), verify:
   - **Target Membership** → ☑️ Runner (checked)

#### **Step 6: Verify in Build Phases**

1. Click on **Runner** (the blue project icon at the top of the sidebar)
2. Select the **Runner target** (under "TARGETS")
3. Click the **"Build Phases"** tab
4. Expand **"Copy Bundle Resources"**
5. Verify all 6 `.aiff` files are listed:
   ```
   Copy Bundle Resources
   ├── Assets.xcassets
   ├── Base.lproj/LaunchScreen.storyboard
   ├── Base.lproj/Main.storyboard
   ├── achievement.aiff ✅
   ├── alert.aiff ✅
   ├── levelup.aiff ✅
   ├── mention.aiff ✅
   ├── message_received.aiff ✅
   └── notification.aiff ✅
   ```

---

## 🔧 **Troubleshooting**

### **Problem: Xcode Won't Open**
```bash
# On macOS:
open ios/Runner.xcworkspace

# Or launch Xcode first, then:
# File → Open → Select "ios/Runner.xcworkspace"
```

### **Problem: "No such file" Error**
Make sure you're in the FLAIRE directory:
```bash
cd /home/kali/Desktop/FLAIRE
ls ios/Runner/*.aiff  # Should show 6 files
```

### **Problem: Files Added but Not Showing in Build Phases**
1. Select each `.aiff` file in the sidebar
2. In the right panel (File Inspector), check **"Target Membership"**
3. Make sure **Runner** is checked ☑️

### **Problem: Sounds Not Playing in App**
1. Verify files are in "Copy Bundle Resources" (Build Phases)
2. Check file names match exactly (case-sensitive):
   - `message_received.aiff`
   - `mention.aiff`
   - `achievement.aiff`
   - `levelup.aiff`
   - `alert.aiff`
   - `notification.aiff`

---

## 🧪 **Test the Sounds**

After adding the sounds to Xcode:

1. **Build the iOS app:**
   ```bash
   cd /home/kali/Desktop/FLAIRE
   flutter build ios
   ```

2. **Run on simulator or device:**
   ```bash
   flutter run -d ios
   ```

3. **Test notifications:**
   - Navigate to the NotificationTestScreen in your app
   - Or run: `await NotificationTestingHelper.testSounds();`

---

## ✅ **Success Indicators**

You'll know it worked when:
- ✅ All 6 `.aiff` files appear in Xcode's Runner folder
- ✅ Files have a checkmark next to "Runner" in Target Membership
- ✅ Files appear in Build Phases → Copy Bundle Resources
- ✅ App builds without errors
- ✅ Notifications play sound on iOS device/simulator

---

## 🎯 **Quick Verification Checklist**

```
☐ Opened ios/Runner.xcworkspace in Xcode
☐ Added all 6 .aiff files to Runner folder
☐ Checked "Copy items if needed"
☐ Checked "Add to targets: Runner"
☐ Verified files appear in Runner folder in sidebar
☐ Verified files in Build Phases → Copy Bundle Resources
☐ Built and ran app successfully
☐ Tested notification sounds
```

---

## 📚 **Related Documentation**

- **Main Guide**: `NOTIFICATION_IMPLEMENTATION_GUIDE.md`
- **Testing**: `lib/screens/notification_test_screen.dart`
- **Sound Details**: `ios/Runner/SOUNDS_README.md`

---

## 💡 **Alternative: Command Line Method (Advanced)**

If you prefer editing Xcode project files directly:

```bash
# This requires manually editing ios/Runner.xcodeproj/project.pbxproj
# Not recommended - use the GUI method above instead
```

---

## 🆘 **Still Having Issues?**

If sounds still don't work after following this guide:

1. **Check Info.plist:**
   ```xml
   <!-- Should already be configured by NotificationService -->
   <key>UIBackgroundModes</key>
   <array>
     <string>remote-notification</string>
   </array>
   ```

2. **Verify notification permissions:**
   - Settings → FLAIRE → Notifications → Allow Notifications
   - Enable "Sounds"

3. **Check device volume:**
   - Make sure iOS device isn't on silent mode
   - Check volume is turned up

---

## 🎊 **You're Done!**

Once the sounds are added to Xcode:
- ✅ iOS notifications will have custom sounds
- ✅ Android notifications already have sounds (auto-detected from res/raw/)
- ✅ Your notification system is 100% complete!

**Happy coding! 🚀**
