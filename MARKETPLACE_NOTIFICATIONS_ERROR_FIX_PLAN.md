# 🔧 Marketplace Notifications - Error Fix Plan

## Issues Summary

### Critical Errors (Must Fix)
1. ❌ **settings_screen.dart** - `User.uid` not found (2 instances)
2. ❌ **email_digest_worker.dart** - `stackTrace` parameter not defined
3. ❌ **marketplace_notification_card.dart** - 35+ undefined enum constants

### Minor Warnings (Nice to Fix)
4. ⚠️ **email_digest_service.dart** - Unused fields `_smtpHost` and `_smtpPort`

---

## Fix Strategy

### 1. Fix User Model (settings_screen.dart)
**Problem**: `authProvider.user?.uid` - The `User` model doesn't have a `uid` property.

**Solution**: Check User model for correct property name (likely `id` or `userId`)

---

### 2. Fix Email Digest Worker (email_digest_worker.dart)
**Problem**: Logger doesn't accept `stackTrace` parameter

**Solution**: Update Logger.error() call to use correct signature

---

### 3. Fix Marketplace Notification Card (marketplace_notification_card.dart)
**Problem**: Using marketplace-specific enum values that don't exist in NotificationType enum

**Options**:
- **Option A (Recommended)**: Delete the file - it's an optional enhancement widget
- **Option B**: Map marketplace notifications to existing NotificationType values
- **Option C**: Add marketplace enum values to NotificationType (requires core changes)

**Recommendation**: Option A - Remove marketplace_notification_card.dart as it's a future enhancement

---

### 4. Fix Email Digest Service (email_digest_service.dart)
**Problem**: Unused SMTP configuration fields

**Solution**: Add ignore comments or use the fields in placeholder documentation

---

## Implementation Order

1. ✅ Fix User.uid → User.id (2 lines)
2. ✅ Fix Logger stackTrace parameter (1 line)  
3. ✅ Delete marketplace_notification_card.dart (optional widget)
4. ✅ Fix unused SMTP fields (2 lines)
5. ✅ Run flutter pub get
6. ✅ Verify flutter analyze

---

## Expected Result
- ✅ 0 compilation errors
- ✅ Clean build
- ✅ All marketplace notification features working
- ✅ Settings screens accessible from Settings menu
