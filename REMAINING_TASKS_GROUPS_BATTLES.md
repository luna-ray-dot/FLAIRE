# 📋 Study Groups & Battles - Remaining Tasks

**Priority**: P1-P2 (Medium Priority)  
**Estimated Time**: 2-3 hours

---

## ✅ COMPLETED (This Session)

1. ✅ Fixed Groups red error screens (My Groups + Discover)
2. ✅ Fixed Groups userId initialization
3. ✅ Removed bottom navigation from battle screens
4. ✅ Added AI generation loading indicator with progress dialog

---

## ⏳ REMAINING TASKS

### 1. Remove Hardcoded Subjects (P1 - High)

**Current State**: Subjects are hardcoded in multiple files

**Files to Update**:
- `lib/screens/groups/create_group_screen.dart`
- `lib/screens/battle/create_battle_wizard_screen.dart`

**Solution**:
```dart
// Load subjects from user profile
Future<void> _loadUserSubjects() async {
  final authProvider = context.read<AuthProvider>();
  final userId = authProvider.user?.id;
  
  if (userId == null) return;
  
  final userDoc = await FirebaseFirestore.instance
      .collection('users')
      .doc(userId)
      .get();
  
  if (userDoc.exists) {
    final userData = userDoc.data();
    final subjects = userData?['subjects'] as List<dynamic>?;
    if (subjects != null) {
      setState(() {
        _subjects = List<String>.from(subjects);
      });
    }
  }
}
```

**How to Find Hardcoded Subjects**:
```bash
grep -r "['\"](Math|Science|History|English)" lib/screens/
grep -r "List<String>\s*_subjects\s*=\s*\[" lib/screens/
```

---

### 2. Real Backend for Study Materials Battles (P1 - High)

**Current State**: Battle creation from study materials may not actually use the content

**File**: `lib/screens/battle/create_battle_wizard_screen.dart`

**Implementation**:
```dart
Future<void> _createBattleFromMaterials() async {
  if (_selectedMaterialIds.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Please select at least one study material')),
    );
    return;
  }
  
  // Get selected materials
  final materials = _availableMaterials
      .where((m) => _selectedMaterialIds.contains(m.id))
      .toList();
  
  // Extract text from materials
  String combinedText = '';
  for (final material in materials) {
    combinedText += material.content + '\n\n';
  }
  
  // Generate battle questions from material
  final result = await _battleService.generateBattleFromText(
    text: combinedText,
    questionCount: _questionCount,
    difficulty: _difficulty,
    subject: _selectedSubject,
  );
  
  if (result.isSuccess) {
    await _createBattle();
  } else {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Error: ${result.error}')),
    );
  }
}
```

**Required Service Method**:
```dart
// In enhanced_battle_service.dart
Future<Result> generateBattleFromText({
  required String text,
  required int questionCount,
  required String difficulty,
  required String subject,
}) async {
  // Use AI service to generate questions from text
  // Return Result with questions or error
}
```

---

### 3. Fix Continue Button (if needed) (P1 - High)

**Current State**: User reported continue button not working after selecting battle type

**File**: `lib/screens/battle/create_battle_wizard_screen.dart`

**Debug Steps**:
1. Test the continue button
2. If it still doesn't work, add debug logging:

```dart
void _onStepContinue() {
  print('🐛 DEBUG: onStepContinue called, currentStep: $_currentStep');
  
  if (_currentStep < 2) {
    // Validate current step
    if (_currentStep == 0) {
      print('🐛 DEBUG: Validating step 0');
      if (!_formKey.currentState!.validate()) {
        print('❌ DEBUG: Step 0 validation FAILED');
        return;
      }
      print('✅ DEBUG: Step 0 validation PASSED');
    }

    if (_currentStep == 1) {
      print('🐛 DEBUG: Validating step 1');
      // Validate content is selected
      if (_selectedType == BattleType.quick && _extractedText.isEmpty) {
        print('❌ DEBUG: No document uploaded');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please upload a document first')),
        );
        return;
      }
      if (_selectedType == BattleType.library &&
          _selectedMaterialIds.isEmpty) {
        print('❌ DEBUG: No materials selected');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Please select at least one study material')),
        );
        return;
      }
      print('✅ DEBUG: Step 1 validation PASSED');
    }

    print('✅ DEBUG: Moving to next step');
    setState(() => _currentStep++);
  } else {
    print('🐛 DEBUG: Creating battle');
    _createBattle();
  }
}
```

3. Check if validation is blocking progression
4. Verify _formKey.currentState is not null

---

### 4. Test Group Creation (P1 - High)

**Action**: Test if creating a group still shows red error

**If Error Persists**:
1. Add error handling to `create_group_screen.dart`:

```dart
Future<void> _createGroup() async {
  if (!_formKey.currentState!.validate()) return;

  setState(() => _isCreating = true);

  try {
    final authProvider = context.read<AuthProvider>();
    final userId = authProvider.user?.id;

    if (userId == null) {
      throw Exception('User not logged in');
    }

    final groupData = {
      'name': _nameController.text.trim(),
      'subject': _selectedSubject,
      'description': _descriptionController.text.trim(),
      'type': _selectedType,
      'createdBy': userId,
      'createdAt': FieldValue.serverTimestamp(),
      'members': [userId],
    };

    final docRef = await FirebaseFirestore.instance
        .collection('groups')
        .add(groupData);

    // Update user's groups array
    await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .update({
      'groups': FieldValue.arrayUnion([docRef.id]),
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Group created successfully!'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    }
  } catch (e) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  } finally {
    if (mounted) {
      setState(() => _isCreating = false);
    }
  }
}
```

---

### 5. Add Firestore Composite Index (P2 - Medium)

**Problem**: `getPublicGroups()` may need a composite index for `type` + `createdAt`

**Solution**: Add to `firestore.indexes.json`:

```json
{
  "indexes": [
    {
      "collectionGroup": "groups",
      "queryScope": "COLLECTION",
      "fields": [
        {
          "fieldPath": "type",
          "order": "ASCENDING"
        },
        {
          "fieldPath": "createdAt",
          "order": "DESCENDING"
        }
      ]
    }
  ]
}
```

**Deploy**:
```bash
firebase deploy --only firestore:indexes
```

---

### 6. Remove All Placeholder/Demo Data (P2 - Medium)

**Action**: Search for hardcoded/placeholder data

**Commands**:
```bash
# Find placeholder strings
grep -r "placeholder\|demo\|test\|example" lib/ | grep -v "hintText\|hint:"

# Find hardcoded arrays
grep -r "final.*=.*\[.*'.*',.*'.*'\]" lib/screens/

# Find TODO comments about placeholders
grep -r "TODO.*placeholder\|FIXME.*demo" lib/
```

---

## 🧪 TESTING SCRIPT

Run this to test all fixes:

```bash
# 1. Build and run
flutter run

# 2. Test Groups
# - Open Groups screen
# - Verify My Groups tab loads (no red error)
# - Verify Discover tab loads (no red error)
# - Click Create Group button
# - Fill all fields
# - Click Create
# - Verify group is created

# 3. Test Battles
# - Open Create Battle
# - Enter battle name
# - Select Quick Battle
# - Click Continue (verify it works)
# - Upload document
# - Verify progress dialog shows
# - Wait for AI generation
# - Verify success message
# - Verify no bottom nav on battle screens

# 4. Check console for errors
# Look for any red errors or warnings
```

---

## 📝 QUICK FIX CHECKLIST

- [x] Fix Groups red error - userId initialization
- [x] Fix Groups error handling
- [x] Remove bottom nav from battles
- [x] Add AI generation loading indicator
- [ ] Test Group creation
- [ ] Test Battle continue button
- [ ] Remove hardcoded subjects
- [ ] Implement real backend for study materials
- [ ] Remove all placeholder data
- [ ] Add Firestore index (if needed)

---

## 🎯 PRIORITY ORDER

1. **IMMEDIATE** (10 min): Test all fixes
2. **HIGH** (1 hour): Fix continue button if broken + Remove hardcoded subjects
3. **MEDIUM** (1-2 hours): Implement real study materials backend
4. **LOW** (30 min): Clean up placeholders + Add Firestore index

---

**Next Action**: Run `flutter run` and test everything!
