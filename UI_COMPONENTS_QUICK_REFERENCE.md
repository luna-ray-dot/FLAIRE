# FLAIRE UI Component Library - Quick Reference Guide

## 🎨 Component Overview

A comprehensive, beautiful UI component system for FLAIRE with 48 components across 8 libraries.

---

## 1️⃣ Buttons (`flaire_button.dart`)

### FlaireButton
```dart
// Primary button
FlaireButton(
  onPressed: () {},
  variant: FlaireButtonVariant.primary,
  size: FlaireButtonSize.medium,
  child: Text('Click Me'),
)

// With icons
FlaireButton(
  onPressed: () {},
  leadingIcon: Icons.download,
  trailingIcon: Icons.arrow_forward,
  child: Text('Download'),
)

// Loading state
FlaireButton(
  onPressed: () {},
  isLoading: true,
  child: Text('Saving...'),
)
```

**Variants:** primary, secondary, outlined, ghost, danger  
**Sizes:** small, medium, large

### FlaireIconButton
```dart
FlaireIconButton(
  icon: Icons.favorite,
  onPressed: () {},
  shape: FlaireIconButtonShape.circular,
)
```

### FlaireFAB
```dart
FlaireFAB(
  icon: Icons.add,
  label: 'Create',
  isExtended: true,
  onPressed: () {},
)
```

---

## 2️⃣ Cards (`flaire_card.dart`)

### FlaireCard
```dart
// Elevated card
FlaireCard(
  variant: FlaireCardVariant.elevated,
  child: Text('Content'),
)

// Glass effect
FlaireCard(
  variant: FlaireCardVariant.glass,
  child: Text('Content'),
)
```

**Variants:** elevated, outlined, glass, gradient

### FlaireStatsCard
```dart
FlaireStatsCard(
  title: 'Study Streak',
  value: '12 days',
  icon: Icons.local_fire_department,
  gradient: DesignTokens.sunsetGradient,
  trend: TrendDirection.up,
  trendValue: '+3',
)
```

### FlaireFeatureCard
```dart
FlaireFeatureCard(
  title: 'AI Tutor',
  description: 'Get personalized help',
  icon: Icons.psychology,
  gradient: DesignTokens.primaryGradient,
  onTap: () {},
)
```

---

## 3️⃣ Inputs (`flaire_input.dart`)

### FlaireInput
```dart
FlaireInput(
  label: 'Email',
  placeholder: 'Enter your email',
  prefixIcon: Icons.email,
  validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
  helperText: 'We\'ll never share your email',
)
```

### FlairePasswordInput
```dart
FlairePasswordInput(
  label: 'Password',
  showStrengthIndicator: true,
  validator: passwordValidator,
)
```

### FlaireSearchInput
```dart
FlaireSearchInput(
  placeholder: 'Search...',
  onChanged: (query) => search(query),
)
```

### FlaireTextArea
```dart
FlaireTextArea(
  label: 'Description',
  maxLength: 500,
  minLines: 3,
  maxLines: 6,
)
```

---

## 4️⃣ Badges (`flaire_badge.dart`)

### FlaireBadge
```dart
FlaireBadge(
  label: 'Active',
  variant: FlaireBadgeVariant.success,
  icon: Icons.check_circle,
)
```

**Variants:** primary, secondary, success, warning, error, info, neutral, + light versions

### FlaireNotificationBadge
```dart
FlaireNotificationBadge(
  count: 5,
  position: FlaireNotificationBadgePosition.topRight,
  child: Icon(Icons.notifications),
)

// Dot indicator
FlaireNotificationBadge(
  showDot: true,
  child: Icon(Icons.message),
)
```

### FlaireStatusDot
```dart
FlaireStatusDot(
  status: FlaireStatusDotStatus.online,
  animate: true,
)
```

### FlaireTag
```dart
FlaireTag(
  label: 'Mathematics',
  icon: Icons.calculate,
  variant: FlaireTagVariant.primary,
  onRemove: () {},
)
```

---

## 5️⃣ Modals & Dialogs (`flaire_modal.dart`)

### FlaireAlertDialog
```dart
showFlaireDialog(
  context: context,
  child: FlaireAlertDialog(
    title: 'Success!',
    content: 'Your changes have been saved.',
    icon: Icons.check_circle,
    variant: FlaireDialogVariant.success,
    actions: [
      FlaireButton(
        onPressed: () => Navigator.pop(context),
        child: Text('OK'),
      ),
    ],
  ),
);
```

### FlaireConfirmDialog
```dart
showFlaireDialog(
  context: context,
  child: FlaireConfirmDialog(
    title: 'Delete Item?',
    content: 'This action cannot be undone.',
    icon: Icons.delete,
    isDestructive: true,
    onConfirm: () => deleteItem(),
    confirmText: 'Delete',
  ),
);
```

### FlaireBottomSheet
```dart
showFlaireBottomSheet(
  context: context,
  title: 'Options',
  child: Column(children: [...]),
  initialChildSize: 0.5,
);
```

### FlaireActionSheet
```dart
showFlaireActionSheet(
  context: context,
  title: 'Choose an action',
  actions: [
    FlaireActionSheetItem(
      label: 'Edit',
      icon: Icons.edit,
      onPressed: () => edit(),
    ),
    FlaireActionSheetItem(
      label: 'Delete',
      icon: Icons.delete,
      isDestructive: true,
      onPressed: () => delete(),
    ),
  ],
);
```

---

## 6️⃣ Notifications (`flaire_notification.dart`)

### FlaireToast
```dart
showFlaireToast(
  context,
  message: 'Changes saved successfully!',
  variant: FlaireToastVariant.success,
  action: FlaireToastAction(
    label: 'Undo',
    onPressed: () => undo(),
  ),
);
```

**Variants:** success, warning, error, info

### FlaireSnackbar
```dart
showFlaireSnackbar(
  context,
  message: 'Network connection restored',
  variant: FlaireSnackbarVariant.success,
  icon: Icons.wifi,
);
```

### FlaireBanner
```dart
FlaireBanner(
  message: 'New updates available!',
  variant: FlaireBannerVariant.info,
  action: FlaireBannerAction(
    label: 'Update',
    onPressed: () => update(),
  ),
  onDismiss: () => dismissBanner(),
)
```

### FlaireNotificationCard
```dart
FlaireNotificationCard(
  title: 'New Message',
  message: 'You have a new message from John',
  time: '2m ago',
  isUnread: true,
  onTap: () => openMessage(),
  onDismiss: () => dismissNotification(),
)
```

---

## 7️⃣ Loading States (`flaire_loading.dart`)

### FlaireLoader
```dart
FlaireLoader(
  size: FlaireLoaderSize.medium,
  color: DesignTokens.primaryBase,
)
```

### FlaireProgressBar
```dart
FlaireProgressBar(
  value: 0.65, // 0.0 to 1.0
  showLabel: true,
  gradient: DesignTokens.primaryGradient,
)
```

### FlaireSkeleton
```dart
FlaireSkeleton(
  width: 200,
  height: 20,
)

// Or use prebuilt skeletons
FlaireSkeletonListItem(
  showAvatar: true,
  lines: 3,
)

FlaireSkeletonCard(
  showImage: true,
  lines: 3,
)
```

### FlaireShimmer
```dart
FlaireShimmer(
  child: Container(
    width: 200,
    height: 100,
    color: Colors.grey[300],
  ),
)
```

### FlaireDotsLoader
```dart
FlaireDotsLoader(
  color: DesignTokens.primaryBase,
  size: 8.0,
)
```

### FlaireLoadingOverlay
```dart
FlaireLoadingOverlay(
  message: 'Loading...',
  showProgress: true,
  progress: 0.75,
)
```

### FlairePulseLoader
```dart
FlairePulseLoader(
  color: DesignTokens.primaryBase,
  size: 48.0,
)
```

---

## 8️⃣ Empty States (`flaire_empty_state.dart`)

### FlaireNoDataState
```dart
FlaireNoDataState(
  title: 'No flashcards yet',
  description: 'Create your first flashcard to get started',
  action: FlaireEmptyStateAction(
    label: 'Create Flashcard',
    icon: Icons.add,
    onPressed: () => createFlashcard(),
  ),
)
```

### FlaireNoResultsState
```dart
FlaireNoResultsState(
  searchQuery: 'mathematics',
  onClear: () => clearSearch(),
)
```

### FlaireErrorState
```dart
FlaireErrorState(
  title: 'Failed to load data',
  description: 'An error occurred while loading',
  onRetry: () => retry(),
)
```

### FlaireNetworkErrorState
```dart
FlaireNetworkErrorState(
  onRetry: () => retry(),
)
```

### FlaireAccountRequiredState
```dart
FlaireAccountRequiredState(
  featureName: 'Study Groups',
  onSignIn: () => navigateToSignIn(),
  onSignUp: () => navigateToSignUp(),
)
```

### FlairePremiumRequiredState
```dart
FlairePremiumRequiredState(
  featureName: 'Advanced Analytics',
  onUpgrade: () => navigateToUpgrade(),
)
```

### FlaireComingSoonState
```dart
FlaireComingSoonState(
  featureName: 'AI Tutor',
  description: 'Coming in the next update!',
)
```

---

## 🎨 Design Tokens Usage

### Colors
```dart
DesignTokens.primaryBase
DesignTokens.successBase
DesignTokens.neutral600
```

### Gradients
```dart
DesignTokens.primaryGradient
DesignTokens.sunsetGradient
DesignTokens.oceanGradient
DesignTokens.auroraGradient
```

### Spacing
```dart
DesignTokens.spaceXs    // 4px
DesignTokens.spaceSm    // 8px
DesignTokens.spaceBase  // 16px
DesignTokens.spaceLg    // 24px
DesignTokens.space2xl   // 48px
```

### Typography
```dart
DesignTokens.fontSizeSm
DesignTokens.fontSizeBase
DesignTokens.fontSizeLg
DesignTokens.fontWeightBold
```

### Border Radius
```dart
DesignTokens.radiusMd
DesignTokens.radiusLg
DesignTokens.radiusXl
DesignTokens.radiusFull
```

### Shadows
```dart
DesignTokens.shadowSm
DesignTokens.shadowMd
DesignTokens.shadowLg
DesignTokens.shadowXl
```

---

## 🚀 Common Patterns

### Form with Validation
```dart
Form(
  key: formKey,
  child: Column(
    children: [
      FlaireInput(
        label: 'Email',
        validator: emailValidator,
      ),
      SizedBox(height: DesignTokens.spaceBase),
      FlairePasswordInput(
        label: 'Password',
        showStrengthIndicator: true,
      ),
      SizedBox(height: DesignTokens.spaceLg),
      FlaireButton(
        onPressed: submit,
        fullWidth: true,
        child: Text('Submit'),
      ),
    ],
  ),
)
```

### Async Loading Pattern
```dart
FutureBuilder(
  future: fetchData(),
  builder: (context, snapshot) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return FlaireLoader();
    }
    if (snapshot.hasError) {
      return FlaireErrorState(onRetry: () => setState(() {}));
    }
    if (!snapshot.hasData || snapshot.data.isEmpty) {
      return FlaireNoDataState(
        title: 'No data',
        description: 'No items found',
      );
    }
    return ListView.builder(...);
  },
)
```

### Confirmation Dialog Pattern
```dart
Future<void> deleteItem() async {
  final confirmed = await showFlaireDialog<bool>(
    context: context,
    child: FlaireConfirmDialog(
      title: 'Delete Item?',
      content: 'This cannot be undone',
      isDestructive: true,
      onConfirm: () => Navigator.pop(context, true),
    ),
  );
  
  if (confirmed == true) {
    // Delete logic
    showFlaireToast(
      context,
      message: 'Item deleted',
      variant: FlaireToastVariant.success,
    );
  }
}
```

---

## 📱 Responsive Usage

```dart
LayoutBuilder(
  builder: (context, constraints) {
    final isSmall = constraints.maxWidth < DesignTokens.breakpointSm;
    final isMedium = constraints.maxWidth < DesignTokens.breakpointMd;
    
    return FlaireButton(
      size: isSmall ? FlaireButtonSize.small : FlaireButtonSize.medium,
      fullWidth: isSmall,
      child: Text('Click'),
    );
  },
)
```

---

## ✨ Best Practices

1. **Always use design tokens** for consistency
2. **Handle loading states** with proper feedback
3. **Show empty states** instead of blank screens
4. **Provide clear error messages** with retry options
5. **Use appropriate variants** for semantic meaning
6. **Test on multiple screen sizes**
7. **Consider accessibility** in all interactions
8. **Dispose animations properly** to prevent leaks

---

**Quick Tip:** All components support customization while maintaining consistency. Use the base components for standard cases, and customize when needed!

For complete documentation, see: `WEEK_7_DAY_1_COMPLETE_100_PERCENT.md`
