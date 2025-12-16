# 🔧 Voice Chat Troubleshooting Guide

## Common Issues & Solutions

### Issue: "Connection timeout" message
**Cause**: Network is slow or unavailable
**Solution**:
1. Check internet connection
2. Wait 30 seconds for automatic retry
3. System will retry up to 5 times with exponential backoff
4. If all retries fail, restart voice chat from main menu

**Prevention**: Ensure stable Wi-Fi or mobile data before starting voice chat

---

### Issue: "Listening..." stuck indefinitely
**Cause**: Microphone permission denied or audio capture timeout
**Solution**:
1. Check app permissions in device settings
2. Grant microphone permission
3. Restart the app
4. System has 5-second timeout, will show error if mic fails

**Prevention**: Grant microphone permission when first prompted

---

### Issue: "Reconnecting... (X/5)" repeatedly
**Cause**: Poor network connection or server issues
**Solution**:
1. Move to area with better signal
2. Switch from Wi-Fi to mobile data (or vice versa)
3. System uses exponential backoff: 2s, 4s, 6s, 8s, 10s between attempts
4. After 5 attempts, restart voice chat manually

**Prevention**: Check connection strength indicator before starting

---

### Issue: Layout overflow (content cut off)
**Cause**: Small screen or keyboard open
**Solution**:
- Now fixed! Content automatically scrolls and adjusts size
- Waveform scales from 200-280px based on screen height
- Transcript box has max height with scrolling

**Technical Details**: Using `LayoutBuilder` and responsive sizing

---

### Issue: "Microphone error" during conversation
**Cause**: Audio stream interruption (call, notification, etc.)
**Solution**:
- Tap microphone button to restart listening
- System now resilient to single-chunk errors
- Audio stream stays alive with `cancelOnError: false`

**Prevention**: Minimize interruptions (close other audio apps)

---

### Issue: AI stops responding mid-conversation
**Cause**: WebSocket connection lost
**Solution**:
1. System automatically detects disconnect
2. Shows "Connection error. Attempting to reconnect..."
3. Waits through exponential backoff
4. Resumes conversation when reconnected
5. Continuous mode auto-restarts listening

**Technical**: Event stream monitors for `RealtimeEventType.error`

---

## Debug Information

### Connection States
- `_isInitialized`: WebSocket session established
- `_isOffline`: No connection detected
- `_isReconnecting`: Currently attempting reconnection
- `_reconnectAttempts`: Current retry count (max 5)

### Timeouts
- Initial connection: 30 seconds
- Voice update: 10 seconds
- Microphone start: 5 seconds
- Reconnection: 30 seconds per attempt

### Retry Strategy
- Attempt 1: 2 seconds delay
- Attempt 2: 4 seconds delay
- Attempt 3: 6 seconds delay
- Attempt 4: 8 seconds delay
- Attempt 5: 10 seconds delay
- **Total max retry time**: ~30 seconds

### Audio Stream Settings
- Sample rate: 16kHz
- Bit depth: 16-bit
- Channels: Mono
- Format: PCM
- Chunk size: Variable (optimized for network)

---

## Performance Tips

### For Best Experience
1. ✅ Use stable Wi-Fi connection
2. ✅ Close other voice/video apps
3. ✅ Grant microphone permission
4. ✅ Ensure at least 50% battery
5. ✅ Keep phone screen on during session

### Battery Optimization
- Continuous mode uses more battery
- Consider disabling for short sessions
- Background processing optimized

### Network Usage
- ~100 KB/min for voice data
- Uses WebSocket for efficiency
- Adaptive quality based on connection

---

## Error Messages Explained

| Message | Meaning | Auto-Recovery |
|---------|---------|---------------|
| "Connection timeout - please check your internet connection" | Initial 30s connection failed | Yes (5 attempts) |
| "Microphone initialization timeout" | Mic didn't start in 5s | No (restart manually) |
| "No internet connection. Please connect and try again." | Network adapter reports offline | Yes (waits 5s, retries) |
| "Connection timeout. Retrying... (X/5)" | Reconnection timeout | Yes (exponential backoff) |
| "Unable to reconnect after 5 attempts" | All retries exhausted | No (restart required) |
| "Cannot start listening - no connection. Reconnecting..." | User tried to speak while offline | Yes (triggers reconnect) |
| "Microphone error: [details]" | Audio stream error | Partial (stops current session) |

---

## Advanced Debugging

### Enable Verbose Logging
1. Check terminal/logcat for detailed logs
2. Look for patterns:
   - `🔊 Received Gemini audio` - AI responding
   - `🎤 Listening to you...` - Mic active
   - `✅ Reconnection successful` - Recovered from error
   - `⚠️ Connection lost` - Problem detected

### Log Markers
- `🚀` - Auto-start/continuous mode
- `✅` - Success operation
- `⚠️` - Warning (non-critical)
- `❌` - Error (requires attention)
- `🔊` - Audio output
- `🎤` - Audio input
- `🤔` - Processing state

### Network Analysis
```bash
# Check WebSocket connection
# Look for "WebSocket session active" in logs

# Monitor reconnection attempts
# Search for "Reconnection attempt X/5"

# Verify audio streaming
# Look for "Native audio streaming started"
```

---

## When to Report a Bug

Report if you experience:
1. ❗ Crash during voice chat
2. ❗ More than 5 connection attempts always fail
3. ❗ Layout overflow on modern devices
4. ❗ Audio completely silent despite "speaking" state
5. ❗ Memory usage constantly increasing

**How to Report**:
1. Note the error message shown
2. Copy relevant logs from terminal
3. Mention your device model and OS version
4. Describe steps to reproduce

---

## Quick Fix Checklist

Before reporting issues, try:
- [ ] Check internet connection strength
- [ ] Grant microphone permission in settings
- [ ] Close other voice apps
- [ ] Restart the app
- [ ] Clear app cache (Settings → Apps → Axiora)
- [ ] Update to latest app version
- [ ] Reboot device

---

## Contact Support

If issues persist after following this guide:
- Email: support@axiora.app
- Include: Device model, OS version, error message
- Attach: Screenshot if possible

---

**Last Updated**: December 14, 2025
**Version**: 1.0.0 (Voice Chat v2 - Gemini Live API)
