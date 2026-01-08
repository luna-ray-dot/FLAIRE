# Podcast Generation Troubleshooting

## Common Issues

### "Quota Exceeded" Error

**Cause**: ElevenLabs monthly character limit reached  
**Solution**: Upgrade plan or wait for monthly reset  
**Link**: https://elevenlabs.io/app/settings/billing  

**Details**:
- Each podcast (~10 min) uses ~10,000 characters
- Free tier: 10,000 chars/month
- Starter tier: 30,000 chars/month
- Creator tier: 100,000 chars/month

### "Invalid API Key" Error

**Cause**: Missing or incorrect ELEVENLABS_API_KEY in .env  

**Solution**: 
1. Get API key from https://elevenlabs.io/app/settings/api-keys
2. Add to .env: `ELEVENLABS_API_KEY=your_key_here`
3. Restart app

**Verification**:
```bash
# Test API key
curl -H "xi-api-key: YOUR_KEY" https://api.elevenlabs.io/v1/voices
```

### "Script Generation Failed"

**Cause**: Document too short or empty  

**Solution**: Ensure document has at least 500 words of text  

**Supported Formats**:
- PDF (best quality)
- TXT, MD (plain text)
- DOCX (Microsoft Word)
- RTF (Rich Text Format)

**Tips**:
- Avoid documents with mostly images/tables
- Ensure text is readable (not scanned images)
- Use documents with clear, structured content

### "Audio Merge Failed"

**Cause**: Filesystem or FFmpeg issue  

**Solution**: 
1. Check app permissions (storage access)
2. Ensure sufficient storage space (at least 100MB free)
3. Restart the app
4. Try with a shorter document

### "Audio Synthesis Failed"

**Cause**: ElevenLabs API error or network issue  

**Solution**:
1. Check your internet connection
2. Verify ElevenLabs API key is valid
3. Wait a few minutes and try again
4. Try selecting different voices

## Google Cloud TTS as Backup

FLAIRE supports Google Cloud TTS as a cost-effective backup (91% cost savings):

**Setup**:
1. Get API key from Google Cloud Console
2. Add to .env: `GOOGLE_CLOUD_TTS_API_KEY=your_key_here`
3. App will automatically fall back if ElevenLabs fails

**Cost Comparison**:
- ElevenLabs: $2.64 per 10-min podcast
- Google Cloud TTS: $0.24 per 10-min podcast
- Quality: Google is 85% as natural as ElevenLabs

## Monitoring ElevenLabs Quota

**Dashboard**: https://elevenlabs.io/app/settings/billing

**Check Usage**:
- View current character usage
- See quota reset date
- Monitor billing and payment history

## Advanced Troubleshooting

### Enable Debug Logging

To see detailed error messages:
1. Check app logs in debug console
2. Look for lines starting with `❌` or `Error`
3. Share logs with support if needed

### Clear Cache

If experiencing persistent issues:
1. Go to Settings → Storage
2. Clear app cache
3. Restart the app
4. Try generating podcast again

### Network Issues

If getting network errors:
1. Check internet connection
2. Disable VPN if using one
3. Try switching between WiFi and mobile data
4. Ensure firewall allows app connections

## Getting Help

If problems persist:

1. **Check Status Page**: https://status.elevenlabs.io
2. **Community Discord**: Get help from other users
3. **Email Support**: support@flaire.app
4. **Include**:
   - Error message screenshot
   - Document size and format
   - App version
   - Steps to reproduce

## Best Practices

### For Reliable Podcast Generation:

✅ **Do**:
- Use PDF documents when possible
- Keep documents under 200 pages
- Ensure documents have at least 500 words
- Check API quota before generating
- Have stable internet connection

❌ **Don't**:
- Upload image-only PDFs (use OCR first)
- Use documents with mostly tables/charts
- Generate multiple podcasts simultaneously
- Use on low storage devices (< 100MB free)

## Performance Tips

### Optimize Generation Time:

1. **Short length** (~5 min): ~2-3 minutes to generate
2. **Medium length** (~10 min): ~5-7 minutes to generate
3. **Long length** (~20 min): ~10-15 minutes to generate

### Reduce API Costs:

1. Use Google Cloud TTS instead of ElevenLabs
2. Generate shorter podcasts
3. Combine multiple topics in one document
4. Share podcasts with classmates instead of regenerating

## Technical Details

### Error Types

The app uses specific error types for better debugging:

- `quotaExceeded`: ElevenLabs monthly limit reached
- `authError`: Invalid or expired API key
- `synthesisError`: Audio generation failed
- `scriptError`: Script generation failed (usually short documents)
- `mergingError`: Audio combining failed
- `apiError`: General API error

### File Validation

The app validates:
- Script must have at least 50 characters
- Script must have 2+ speakers (host dialogue)
- Merged audio must be > 1KB
- All files must exist before upload

### Retry Logic

The app automatically retries:
- Transient network errors (up to 3 times)
- API timeout errors
- Temporary service unavailability

**Note**: Quota and auth errors are NOT retried automatically.
