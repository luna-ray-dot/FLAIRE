# Notification Sounds for FLAIRE (iOS)

This directory contains notification sound files for iOS.

## Sound Files Required

1. **message_received.aiff** - Gentle ping for messages
2. **mention.aiff** - Attention-grabbing for @mentions
3. **achievement.aiff** - Triumphant fanfare for achievements
4. **levelup.aiff** - Victory sound for level ups
5. **alert.aiff** - Urgent tone for security alerts
6. **notification.aiff** - General chime for everything else

## iOS Requirements

- Format: AIFF (.aiff) or CAF (.caf)
- Duration: 1-3 seconds (short)
- Quality: 44.1kHz, 16-bit

## Converting MP3 to AIFF

If you have MP3 files, convert them using ffmpeg:

```bash
# Install ffmpeg (if not installed)
brew install ffmpeg

# Convert all MP3 files to AIFF
for file in *.mp3; do
  ffmpeg -i "$file" -acodec pcm_s16le -ar 44100 "${file%.mp3}.aiff"
done
```

## Adding to Xcode

After creating the .aiff files:

1. Open `ios/Runner.xcworkspace` in Xcode
2. Right-click the `Runner` folder
3. Select "Add Files to Runner"
4. Select all .aiff files
5. Check "Copy items if needed"
6. Click "Add"

## Testing

Test on a real iOS device (simulator may not play custom sounds).
