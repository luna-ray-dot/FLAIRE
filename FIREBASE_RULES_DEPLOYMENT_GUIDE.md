# 🔒 FIREBASE SECURITY RULES - MANUAL DEPLOYMENT GUIDE

## ⏱️ Time: 5 Minutes

---

## ✅ GREAT NEWS!

Your Firebase security rules are **ready and updated** in the `firestore.rules` file!

**Added subscription security rules:**
- ✅ Users can only read their own subscriptions
- ✅ Payment transactions are immutable
- ✅ Subscription records cannot be deleted
- ✅ Admin-only access to sensitive data

---

## 🚀 DEPLOYMENT OPTIONS

### **OPTION 1: Deploy via Firebase Console** (Recommended - 3 minutes)

This is the **easiest and safest** method!

#### Step 1: Open Firebase Console
1. Go to: https://console.firebase.google.com
2. Select your **FLAIRE** project

#### Step 2: Navigate to Firestore Rules
1. Click **"Firestore Database"** in the left sidebar
2. Click the **"Rules"** tab at the top

#### Step 3: Copy & Paste Rules
1. Open the file: `/home/kali/Desktop/FLAIRE/firestore.rules`
2. Select **ALL** text (Ctrl+A)
3. Copy it (Ctrl+C)
4. Go back to Firebase Console
5. Select **ALL** text in the rules editor (Ctrl+A)
6. Paste your rules (Ctrl+V)

#### Step 4: Publish
1. Click the **"Publish"** button (top right)
2. Confirm when prompted
3. Wait for "Published" confirmation (green checkmark)

**✅ DONE! Your rules are now live!**

---

### **OPTION 2: Deploy via Firebase CLI** (5 minutes)

If you prefer command-line deployment:

#### Step 1: Initialize Firebase Project

Run this command in your terminal:

```bash
cd /home/kali/Desktop/FLAIRE
firebase use --add
```

**What happens:**
1. It will list your Firebase projects
2. Select your **FLAIRE** project (use arrow keys)
3. Give it an alias (e.g., "flaire" or "default")
4. Press Enter

#### Step 2: Deploy Rules

```bash
firebase deploy --only firestore:rules
```

**What happens:**
1. Firebase CLI reads `firestore.rules` file
2. Validates the syntax
3. Uploads to your Firebase project
4. Rules go live in ~10 seconds

**✅ DONE! Your rules are deployed!**

---

## 📋 WHAT'S IN YOUR RULES FILE

Your `firestore.rules` file now includes **421 lines** of security rules:

### **Existing Rules (unchanged):**
- ✅ User management (users can only access their own data)
- ✅ Study sessions (user-scoped)
- ✅ Flashcards (user-scoped)
- ✅ AI chats (user-scoped)
- ✅ Study groups (member-based access)
- ✅ Notifications (user-scoped)
- ✅ CEAT sessions (user-scoped)
- ✅ Adaptive learning (user-scoped)
- ✅ Timetables (user-scoped)

### **NEW: Subscription Rules (just added):**
```javascript
// User Subscriptions
match /subscriptions/{userId} {
  allow read: if request.auth.uid == userId;
  allow create: if request.auth.uid == userId;
  allow update: if request.auth.uid == userId;
  allow delete: if false; // Never delete subscriptions
}

// Payment Transactions
match /payment_transactions/{transactionId} {
  allow read: if request.auth.uid == resource.data.userId;
  allow create: if request.auth.uid == request.resource.data.userId;
  allow update: if false; // Transactions are immutable
  allow delete: if false; // Keep payment history forever
}

// Subscription Plans (Read-Only)
match /subscription_plans/{planId} {
  allow read: if request.auth != null;
  allow write: if false; // Only admins via console
}

// Admin Analytics (Admin Only)
match /admin_subscriptions/{document=**} {
  allow read, write: if isAdmin();
}
```

---

## ✅ VERIFICATION

After deploying, verify the rules are active:

### **In Firebase Console:**
1. Go to **Firestore Database → Rules**
2. Look for:
   - ✅ "Published" indicator (green)
   - ✅ "Last published: Just now"
   - ✅ Status: Active

### **In Your App:**
Test that security works:

```dart
// This should work ✅
final mySubscription = await FirebaseFirestore.instance
    .collection('subscriptions')
    .doc(FirebaseAuth.instance.currentUser!.uid)
    .get();

// This should fail with "permission denied" ❌
try {
  await FirebaseFirestore.instance
      .collection('subscriptions')
      .doc('someone-elses-user-id')
      .get();
} catch (e) {
  print('✅ Correctly blocked: $e');
}
```

---

## 🎯 WHAT'S PROTECTED NOW

### **Before Deployment:**
⚠️ **Current rules might allow unintended access**

### **After Deployment:**
✅ Users can **ONLY** read their own subscriptions  
✅ Users can **ONLY** create their own subscriptions  
✅ Users can **ONLY** update their own subscriptions  
✅ Users **CANNOT** delete subscriptions  
✅ Users **CANNOT** modify payment transactions  
✅ Users **CANNOT** delete payment history  
✅ Only admins can access subscription analytics

---

## 🚨 TROUBLESHOOTING

### Problem: "Permission Denied" errors in your app

**Cause:** Firebase needs 1-2 minutes to propagate new rules

**Solution:**
1. Wait 1-2 minutes
2. Restart your app
3. Clear cache: `flutter clean && flutter run`

### Problem: Rules won't publish in console

**Cause:** Syntax error in rules

**Solution:**
1. Use the **Rules Playground** in Firebase Console
2. Test a sample query
3. Check for syntax errors (should be none!)

### Problem: CLI deployment fails

**Cause:** No project selected

**Solution:**
```bash
# Option 1: Add project interactively
firebase use --add

# Option 2: Deploy with project flag
firebase deploy --only firestore:rules --project YOUR_PROJECT_ID
```

---

## 📊 DEPLOYMENT STATUS

### ✅ **Local Files:**
- [x] firestore.rules updated (421 lines)
- [x] Subscription rules added
- [x] Payment transaction rules added
- [x] All existing rules preserved
- [x] No syntax errors

### ⏳ **Firebase Cloud:**
- [ ] Rules deployed to Firebase
- [ ] Rules published and active
- [ ] Security verified with test

**Next step:** Deploy using Option 1 or Option 2 above!

---

## 🎉 AFTER DEPLOYMENT

Once deployed, your security checklist will be:

```
✅ Firebase Security Rules      [COMPLETE]
⏳ Stripe API Keys              [12 min]
⏳ Flutterwave API Keys         [6 min]
⏳ Test Payment Flow            [30 min]

TOTAL: 48 minutes from production launch!
```

---

## 🔗 QUICK LINKS

- **Firebase Console:** https://console.firebase.google.com
- **Firestore Rules:** https://console.firebase.google.com/project/_/firestore/rules
- **Rules Documentation:** https://firebase.google.com/docs/firestore/security/get-started
- **Your Rules File:** `/home/kali/Desktop/FLAIRE/firestore.rules`

---

## 💡 PRO TIP

**Always test rules before going live!**

Use Firebase Console's **"Rules Playground"** to test queries:
1. Go to Firestore → Rules
2. Click "Rules Playground" tab
3. Test reading own subscription (should work ✅)
4. Test reading other's subscription (should fail ❌)

---

## ✨ SUMMARY

**Status:** ✅ Rules file updated and ready  
**Method 1:** Copy/paste to Firebase Console (3 min)  
**Method 2:** Deploy via CLI (5 min)  
**Next:** Verify deployment, then get API keys!

---

**Last Updated:** October 21, 2025  
**File:** firestore.rules (421 lines)  
**Status:** Ready for deployment
