# 🚨 402 Payment Required Error - PDF.co API Credits Exhausted

## Issue Description

**Error**: `Server error (402). Please try again later.`  
**Timestamp**: January 17, 2026  
**File**: `NANNANANANANNANAN.docx`  
**Subject**: bioloo  

## Root Cause

The document processing pipeline failed at the **PDF.co text extraction** step with a `402 Payment Required` HTTP status code. This indicates your PDF.co API account has exhausted its credits or hit a billing limit.

### Processing Flow:
```
DOCX Upload → CloudConvert (DOCX→PDF) ✅ → PDF.co (Text Extraction) ❌ 402
```

## Error Stack Trace

```dart
I/flutter (21345): ❌ Pipeline failed: Exception: Server error (402). Please try again later.
I/flutter (21345): Stack trace: #0 DocumentUploadService.processDocument 
                               (package:flaire/services/document_upload_service.dart:246:9)
```

## Affected Services

- **PDF.co API**: Text extraction from PDFs
  - Base URL: `https://api.pdf.co/v1`
  - Endpoints used:
    - `/file/upload/base64` - Upload converted PDF
    - `/pdf/convert/to/text` - Extract text content

## Solution Options

### Option 1: Add Credits to PDF.co (Recommended)

1. **Go to PDF.co Dashboard**:
   - Visit: https://app.pdf.co/
   - Login with your account

2. **Check Credit Balance**:
   - Navigate to "API Keys" or "Billing" section
   - Check remaining API credits

3. **Add Credits**:
   - Purchase additional credits or upgrade plan
   - Free tier: 300 calls/month
   - Paid plans: https://pdf.co/pricing

4. **Verify API Key**:
   - Ensure your API key in `.env` is still valid
   - Key location: `PDF_CO_API_KEY` environment variable

### Option 2: Use Alternative PDF Parser

If you need immediate functionality, consider implementing a local PDF parser:

#### Flutter Package Options:
```yaml
dependencies:
  # Option A: syncfusion_flutter_pdf (Commercial license required)
  syncfusion_flutter_pdf: ^latest
  
  # Option B: pdf (Open source, read-only)
  pdf: ^latest
  
  # Option C: native_pdf_renderer (Native performance)
  native_pdf_renderer: ^latest
```

#### Code Changes Required:
1. Update `document_upload_service.dart`:
   - Add local PDF parser fallback
   - Handle PDF extraction without external API
   
2. Benefits:
   - No API costs
   - Offline capability
   - No rate limits

3. Trade-offs:
   - More complex PDF parsing
   - Potentially slower on device
   - Limited OCR support

### Option 3: Switch to Different API Service

Alternative PDF text extraction services:

1. **Adobe PDF Services API**:
   - https://developer.adobe.com/document-services/apis/pdf-services/
   - Free tier: 1,000 transactions/month

2. **ILovePDF API**:
   - https://developer.ilovepdf.com/
   - Free tier: 250 credits/month

3. **Xodo PDF SDK**:
   - https://www.xodo.com/
   - Self-hosted option available

## Current Configuration

```dart
// lib/services/document_upload_service.dart
static const String _pdfCoBaseUrl = 'https://api.pdf.co/v1';
late final String? _pdfCoApiKey;

// Initialization from environment
_pdfCoApiKey = EnvironmentConfig.pdfCoApiKey;
```

## API Usage Tracking

To prevent future 402 errors, implement usage tracking:

```dart
// Add to document_upload_service.dart

int _apiCallsThisMonth = 0;
static const int _monthlyLimit = 300; // Adjust based on your plan

Future<void> _checkApiQuota() async {
  if (_apiCallsThisMonth >= _monthlyLimit) {
    throw Exception(
      'PDF.co monthly quota exceeded. Please upgrade your plan or wait until next month.',
    );
  }
}

// Increment counter after successful API calls
_apiCallsThisMonth++;
```

## Testing After Fix

Once you've added credits or switched APIs:

1. **Reconnect Device**:
   ```bash
   flutter run --release
   ```

2. **Test Document Upload**:
   - Upload a small DOCX/PDF file
   - Monitor logs for successful extraction
   - Expected log: `✅ Document processed successfully`

3. **Verify Course Creation**:
   - Check that chapters are created
   - Confirm flashcards are generated
   - No more 402 errors

## Prevention Measures

1. **Set Up Billing Alerts**:
   - Configure PDF.co dashboard to email when credits are low
   - Set threshold at 80% usage

2. **Implement Graceful Degradation**:
   - Add fallback to local PDF parsing if API fails
   - Show user-friendly error message with options

3. **Monitor API Usage**:
   - Track API calls in Firestore
   - Create dashboard widget showing remaining credits

4. **Upgrade Plan If Needed**:
   - Calculate average monthly usage
   - Upgrade to appropriate tier to avoid interruptions

## Related Files

- `lib/services/document_upload_service.dart` - Main service with PDF.co integration
- `lib/config/environment_config.dart` - API key configuration
- `.env` - Environment variables (PDF_CO_API_KEY)
- `lib/services/document_to_study_pipeline_service.dart` - Orchestrates document processing

## Additional Resources

- PDF.co Documentation: https://pdf.co/docs/
- PDF.co API Reference: https://apidocs.pdf.co/
- CloudConvert Documentation: https://cloudconvert.com/api/v2
- Flutter PDF Packages: https://pub.dev/packages?q=pdf

## Quick Fix Command

If you just need to add credits right now:

1. **Open PDF.co Dashboard**:
   ```bash
   # Copy this URL and open in browser
   echo "https://app.pdf.co/billing"
   ```

2. **Check Current Usage**:
   ```bash
   # Test API key (requires curl)
   curl -X GET "https://api.pdf.co/v1/account/credit-balance" \
        -H "x-api-key: YOUR_API_KEY_HERE"
   ```

---

**Status**: 🔴 BLOCKED - Requires account action  
**Priority**: HIGH - Blocking all document uploads  
**Estimated Fix Time**: 5-10 minutes (add credits) or 2-4 hours (implement alternative)
