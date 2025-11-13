# 🚀 Quick Start Guide - GPT-4o Voice Chat

## ⚡ Installation (5 minutes)

### Step 1: Install Dependencies
```bash
cd /home/kali/Desktop/FLAIRE
flutter pub get
```

### Step 2: Verify Configuration
Ensure `lib/config/environment_config.dart` has your OpenAI API key:
```dart
static const String openAIApiKey = 'sk-...'; // Your key
```

### Step 3: Build & Run
```bash
# For Android
flutter run

# For iOS
flutter run -d ios

# For debug build
flutter build apk --debug
```

## 🎤 Usage

### Access Voice Chat
1. Open FLAIRE app
2. Navigate to **AI Tutor**
3. Tap **Live Voice Chat** button
4. Grant microphone permission (first time)

### Basic Controls
- **Tap Mic Button**: Start/stop listening (manual mode)
- **Continuous Mode**: Auto-listen after AI responds
- **Voice Selector**: Tap to change voice persona
- **Menu Button**: Access settings and stats

### Voice Personas
| Voice | Style | Best For |
|-------|-------|----------|
| **Alloy** | Neutral | Default, balanced |
| **Echo** | Warm | Friendly chat |
| **Fable** | Expressive | Storytelling |
| **Onyx** | Deep | Professional |
| **Nova** | Energetic | Upbeat topics |
| **Shimmer** | Soft | Calm learning |

## 🎨 UI Elements

### Header
- **Back Button**: Return to AI Tutor
- **Title**: "Live Voice Chat"
- **Voice Selector**: Horizontal scroll of personas
- **Menu**: Settings & export options

### Main Area
- **Circular Waveform**: Real-time audio visualization
- **Status Text**: "Listening...", "Thinking...", "Speaking..."
- **Transcript**: Live text display

### Controls (Bottom)
- **Mic Button**: Manual control (if not continuous)
- **Mode Indicator**: Auto/Manual status
- **Conversation Count**: Number of exchanges

## 📊 Monitoring (Optional)

### Connection Quality
Tap the connection indicator to see:
- Latency (ms)
- Jitter (connection stability)
- Packet Loss (%)
- Bitrate
- Server Region
- Uptime

### Audio Stats (Future Integration)
- Frequency Spectrum (32 bands)
- Input/Output Buffer Status
- Voice Activity Detection
- Confidence Levels

## 🐛 Troubleshooting

### Common Issues

#### "Microphone permission denied"
**Solution**: Go to device Settings → Apps → FLAIRE → Permissions → Enable Microphone

#### "Failed to connect to AI service"
**Cause**: Network or API key issue  
**Solution**:
1. Check internet connection
2. Verify API key in `environment_config.dart`
3. Check OpenAI API status

#### "No audio playback"
**Cause**: Audio service not initialized  
**Solution**:
1. Restart the voice chat screen
2. Check device audio settings
3. Try a different voice persona

#### High latency (>1 second)
**Cause**: Network issues  
**Solution**:
1. Check Wi-Fi signal strength
2. Close other apps using network
3. Move closer to router

#### App crashes on start
**Cause**: Missing dependencies  
**Solution**:
```bash
flutter pub get
flutter clean
flutter pub get
flutter run
```

## 🔧 Advanced Configuration

### Adjust Settings
Edit `lib/config/environment_config.dart`:

```dart
// Auto-listen after AI responds
static const bool liveChatAutoListen = true;

// Silence detection timeout (ms)
static const int silenceTimeout = 3000;

// Audio sample rate
static const int audioSampleRate = 24000;

// Buffer size
static const int audioBufferSize = 8192;
```

### Debug Mode
Enable verbose logging:
```dart
// In lib/utils/logger.dart
static void setLevel(LogLevel level) {
  _currentLevel = LogLevel.debug; // Change to debug
}
```

## 📱 Platform-Specific Notes

### Android
- **Minimum SDK**: 21 (Android 5.0)
- **Permissions**: Microphone, Internet
- **Audio Latency**: ~100-200ms additional
- **Background**: May pause in background

### iOS
- **Minimum Version**: iOS 12.0
- **Permissions**: Microphone, Network
- **Audio Latency**: ~50-100ms additional
- **Background**: Limited background audio

## 🎯 Performance Tips

### For Best Experience
1. ✅ Use Wi-Fi (not cellular)
2. ✅ Close other apps
3. ✅ Ensure good microphone placement
4. ✅ Speak clearly, moderate volume
5. ✅ Use headphones to avoid echo
6. ✅ Keep device charged (>20%)

### Reduce Latency
- Use wired headphones (not Bluetooth)
- Position closer to router
- Close background apps
- Use continuous mode

## 📈 Usage Patterns

### Casual Conversation
```
Mode: Continuous
Voice: Echo or Nova
Setting: Relaxed environment
```

### Learning Session
```
Mode: Manual (better control)
Voice: Alloy or Onyx
Setting: Quiet room
```

### Creative Writing
```
Mode: Continuous
Voice: Fable
Setting: Inspiration mode
```

## 🔐 Privacy & Security

### Data Handling
- Audio streams directly to OpenAI
- No local storage of recordings
- Conversations saved in Firestore (text only)
- API key secured in environment config

### Best Practices
1. Don't share API keys
2. Use secure network (not public Wi-Fi)
3. Review OpenAI's data policy
4. Export and delete old conversations

## 📚 Additional Resources

### Documentation
- **Phase 1-5 Guides**: See `PHASE_*_COMPLETE.md` files
- **Implementation Plan**: `REAL_TIME_VOICE_CHAT_IMPLEMENTATION_PLAN.md`
- **Complete Summary**: `GPT4O_VOICE_CHAT_COMPLETE_SUMMARY.md`

### API Documentation
- OpenAI Real-Time API: https://platform.openai.com/docs/guides/realtime
- WebSocket Protocol: https://developer.mozilla.org/en-US/docs/Web/API/WebSocket

### Support
- Check device logs: `flutter logs`
- Report issues with: `flutter doctor -v`
- OpenAI Status: https://status.openai.com/

## ⚠️ Known Limitations

### Current Version
- ⚠️ No offline mode
- ⚠️ No conversation recording (audio)
- ⚠️ No multi-language real-time translation
- ⚠️ Requires stable internet connection
- ⚠️ API costs based on usage

### Future Enhancements (Planned)
- 📋 Advanced audio stats integration
- 📋 Conversation playback
- 📋 Custom voice training
- 📋 Multi-language support
- 📋 Offline caching

## 🎉 Success Checklist

### First Run
- [ ] Dependencies installed (`flutter pub get`)
- [ ] App builds without errors
- [ ] Microphone permission granted
- [ ] Voice chat screen loads
- [ ] WebSocket connects
- [ ] Audio visualization shows activity
- [ ] AI responds with voice
- [ ] Voice persona switching works
- [ ] Conversation history saves

### Ready for Production
- [ ] All tests pass (Phase 6)
- [ ] No memory leaks
- [ ] Performance acceptable (<500ms)
- [ ] UI/UX polished
- [ ] Error handling robust
- [ ] Documentation complete

---

**Quick Start Complete! 🚀**

Need help? Check the detailed documentation in:
- `GPT4O_VOICE_CHAT_COMPLETE_SUMMARY.md`
- Individual phase completion documents

**Happy Voice Chatting! 🎤✨**
