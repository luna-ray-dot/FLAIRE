# Localization Usage Guide

## Overview
This guide demonstrates how to use the deeply implemented language system in FLAIRE. When users switch languages, **the entire app rebuilds** with the new locale, updating all text throughout the interface.

## How It Works

### 1. Architecture Flow
```
User selects language
    ↓
LanguageProvider.changeLanguage(newLocale)
    ↓
Saves to SharedPreferences + notifyListeners()
    ↓
Consumer2<ThemeProvider, LanguageProvider> detects change
    ↓
MaterialApp rebuilds with new locale
    ↓
All widgets using AppLocalizations get updated text
    ↓
System widgets update via Global*Localizations delegates
```

### 2. Supported Languages (8 Total)
- 🇺🇸 English (en_US) - ✅ 100% complete
- 🇪🇸 Spanish (es_ES) - ✅ 100% complete  
- 🇫🇷 French (fr_FR) - ✅ 100% complete
- 🇩🇪 German (de_DE) - ⏳ 85% complete (needs 40+ new keys)
- 🇨🇳 Chinese (zh_CN) - ⏳ 85% complete (needs 40+ new keys)
- 🇯🇵 Japanese (ja_JP) - ⏳ 85% complete (needs 40+ new keys)
- 🇧🇷 Portuguese (pt_BR) - ⏳ 85% complete (needs 40+ new keys)
- 🇸🇦 Arabic (ar_SA) - ⏳ 85% complete (needs 40+ new keys, RTL supported)

## Using Localization in Widgets

### Basic Pattern
```dart
import 'package:flaire/l10n/app_localizations.dart';

class MyWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    
    return Text(
      localizations?.marketplace ?? 'Marketplace',
      style: TextStyle(fontSize: 18),
    );
  }
}
```

### Best Practices

#### ✅ DO: Use null-aware operators with fallback
```dart
Text(AppLocalizations.of(context)?.welcome ?? 'Welcome')
```

#### ✅ DO: Cache AppLocalizations for multiple uses
```dart
final loc = AppLocalizations.of(context);
Column(
  children: [
    Text(loc?.marketplace ?? 'Marketplace'),
    Text(loc?.buyNotes ?? 'Buy Notes'),
    Text(loc?.sellNotes ?? 'Sell Notes'),
  ],
)
```

#### ❌ DON'T: Hardcode strings directly
```dart
// Bad - no localization
Text('Marketplace')

// Good - localized
Text(AppLocalizations.of(context)?.marketplace ?? 'Marketplace')
```

#### ❌ DON'T: Call AppLocalizations.of(context) in loops
```dart
// Bad - multiple lookups
for (var item in items) {
  Text(AppLocalizations.of(context)?.title ?? 'Title');
}

// Good - cache outside loop
final loc = AppLocalizations.of(context);
for (var item in items) {
  Text(loc?.title ?? 'Title');
}
```

## Available Translation Keys

### Marketplace (19 keys) - NEW ✨
```dart
marketplace          // "Marketplace" / "Mercado" / "Marché"
buyNotes            // "Buy Notes" / "Comprar Apuntes" / "Acheter des Notes"
sellNotes           // "Sell Notes" / "Vender Notas" / "Vendre des Notes"
myEarnings          // "My Earnings" / "Mis Ganancias" / "Mes Gains"
publishNote         // "Publish Note" / "Publicar Nota" / "Publier Note"
noteTitle           // "Note Title" / "Título de Nota" / "Titre de Note"
noteDescription     // "Note Description" / "Descripción" / "Description"
priceInLP           // "Price in LP" / "Precio en LP" / "Prix en LP"
uploadFile          // "Upload File" / "Subir Archivo" / "Télécharger Fichier"
selectSubject       // "Select Subject" / "Seleccionar Materia" / "Sélectionner Sujet"
trending            // "Trending" / "Tendencias" / "Tendances"
recent              // "Recent" / "Reciente" / "Récent"
topRated            // "Top Rated" / "Mejor Valorado" / "Mieux Noté"
myPurchases         // "My Purchases" / "Mis Compras" / "Mes Achats"
unlockNote          // "Unlock Note" / "Desbloquear Nota" / "Débloquer Note"
noteDetails         // "Note Details" / "Detalles de Nota" / "Détails de Note"
sellerInfo          // "Seller Info" / "Info del Vendedor" / "Info Vendeur"
purchaseSuccess     // "Purchase Successful" / "Compra Exitosa" / "Achat Réussi"
insufficientBalance // "Insufficient Balance" / "Saldo Insuficiente" / "Solde Insuffisant"
```

### Common UI (13 keys) - NEW ✨
```dart
search              // "Search" / "Buscar" / "Rechercher"
filter              // "Filter" / "Filtrar" / "Filtrer"
sort                // "Sort" / "Ordenar" / "Trier"
apply               // "Apply" / "Aplicar" / "Appliquer"
reset               // "Reset" / "Restablecer" / "Réinitialiser"
close               // "Close" / "Cerrar" / "Fermer"
confirm             // "Confirm" / "Confirmar" / "Confirmer"
viewAll             // "View All" / "Ver Todo" / "Voir Tout"
selectLanguage      // "Select Language" / "Seleccionar Idioma" / "Sélectionner Langue"
languageChanged     // "Language Changed" / "Idioma Cambiado" / "Langue Changée"
darkMode            // "Dark Mode" / "Modo Oscuro" / "Mode Sombre"
lightMode           // "Light Mode" / "Modo Claro" / "Mode Clair"
notifications       // "Notifications" / "Notificaciones" / "Notifications"
```

### Core App (30+ existing keys)
```dart
appName, welcome, login, signup, email, password, forgotPassword,
dashboard, study, exams, review, analytics, chat, settings, profile,
flashcards, aiTutor, studySession, practiceQuiz, progressTracking,
examSchedule, performanceMetrics, streakCounter, achievements,
leaderboard, studyGroups, resources, calendar, notes, bookmarks,
favorites, history, help, about, termsOfService, privacyPolicy,
licenses, version, error, success, loading, retry, cancel, save, delete,
edit, create, update, share, export, import, upload, download
```

## Example: Converting Marketplace Screen

### Before (Hardcoded Strings)
```dart
AppBar(
  title: Text('Marketplace'),
  actions: [
    IconButton(
      icon: Icon(Icons.search),
      onPressed: _showSearch,
    ),
  ],
)

// Tabs
TabBar(
  controller: _tabController,
  tabs: [
    Tab(text: 'Trending'),
    Tab(text: 'Recent'),
  ],
)

// Section header
Text(
  'Top Rated Notes',
  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
)

// Button
ElevatedButton(
  onPressed: _publishNote,
  child: Text('Publish Note'),
)
```

### After (Fully Localized) ✅
```dart
AppBar(
  title: Text(AppLocalizations.of(context)?.marketplace ?? 'Marketplace'),
  actions: [
    IconButton(
      icon: Icon(Icons.search),
      tooltip: AppLocalizations.of(context)?.search ?? 'Search',
      onPressed: _showSearch,
    ),
  ],
)

// Tabs
final loc = AppLocalizations.of(context);
TabBar(
  controller: _tabController,
  tabs: [
    Tab(text: loc?.trending ?? 'Trending'),
    Tab(text: loc?.recent ?? 'Recent'),
  ],
)

// Section header
Text(
  AppLocalizations.of(context)?.topRated ?? 'Top Rated Notes',
  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
)

// Button
ElevatedButton(
  onPressed: _publishNote,
  child: Text(AppLocalizations.of(context)?.publishNote ?? 'Publish Note'),
)
```

## Testing Language Switching

### Method 1: Using Language Selector Widget
```dart
// In settings or app bar
LanguageQuickSelector()  // Dropdown selector

// Or floating action button
LanguageFAB()

// Or app bar indicator
LanguageAppBarIndicator()
```

### Method 2: Programmatic Switch
```dart
import 'package:provider/provider.dart';
import 'package:flaire/providers/language_provider.dart';

// Switch to Spanish
Provider.of<LanguageProvider>(context, listen: false)
  .changeLanguage(Locale('es', 'ES'));

// Switch to French
Provider.of<LanguageProvider>(context, listen: false)
  .changeLanguage(Locale('fr', 'FR'));
```

### Method 3: Using Language Selection Screen
```dart
// Navigate to full language selection
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (_) => LanguageSelectionScreen(),
  ),
);
```

## Verification Checklist

When adding localization to a screen:

- [ ] Import AppLocalizations: `import 'package:flaire/l10n/app_localizations.dart';`
- [ ] Replace all hardcoded strings with localization getters
- [ ] Use null-aware operators: `?.keyName ?? 'Fallback'`
- [ ] Cache AppLocalizations if using multiple times in build method
- [ ] Add tooltips to IconButtons using localization
- [ ] Test with at least 2 different languages (English + Spanish/French)
- [ ] Verify RTL layout for Arabic if applicable
- [ ] Check for text overflow with longer translations (German, French)

## Real-World Example

Here's how the marketplace button in the dashboard uses localization:

### Current Implementation (Needs Localization)
```dart
// lib/screens/dashboard/dashboard_screen.dart
leading: IconButton(
  icon: const Icon(Icons.storefront_outlined, color: Colors.white),
  onPressed: () {
    AppRouter.pushNamed(context, AppRouter.marketplaceRoute);
  },
),
```

### Enhanced with Localization + Tooltip
```dart
// lib/screens/dashboard/dashboard_screen.dart
leading: IconButton(
  icon: const Icon(Icons.storefront_outlined, color: Colors.white),
  tooltip: AppLocalizations.of(context)?.marketplace ?? 'Marketplace',
  onPressed: () {
    AppRouter.pushNamed(context, AppRouter.marketplaceRoute);
  },
),
```

Now when users hover over the button (or long-press on mobile), they'll see "Marketplace", "Mercado", or "Marché" depending on their selected language!

## Benefits of Deep Implementation

### ✅ What's Working Now
1. **Runtime Language Switching** - Change language without restarting app
2. **Persistent Preference** - Language selection saved across app restarts
3. **System-Level Localization** - Material widgets (date pickers, dialogs) use correct locale
4. **RTL Support** - Arabic automatically renders right-to-left
5. **Type-Safe Access** - Getters provide autocomplete and compile-time checking
6. **Fallback Protection** - Null-aware operators prevent crashes from missing translations

### 🎯 Next Steps for Full Implementation
1. Complete remaining 5 language translations (German, Chinese, Japanese, Portuguese, Arabic)
2. Wrap hardcoded strings in all screens with localization getters
3. Add backend API header support (`Accept-Language: es-ES`)
4. Implement dynamic content translation for user-generated content
5. Performance optimization (lazy loading of translation bundles)

## Performance Considerations

### ✅ Good Performance
- AppLocalizations uses simple Map lookups (O(1))
- MaterialApp rebuilds are optimized by Flutter framework
- SharedPreferences loads asynchronously
- Consumer2 only rebuilds when LanguageProvider changes

### 🚀 Optimization Tips
- Cache AppLocalizations.of(context) in variables for multiple uses
- Use `const` widgets where possible to prevent unnecessary rebuilds
- Consider code splitting for very large translation files (500+ keys)
- Use flutter_gen for compile-time translation key validation (optional)

## Common Pitfalls

### Issue: Translations not updating after language change
**Solution:** Ensure your widget tree is wrapped with Consumer2 and MaterialApp has `locale: languageProvider.currentLocale`

### Issue: Missing translation shows null
**Solution:** Always use null-aware operators with fallback: `?.key ?? 'Fallback'`

### Issue: Text overflow in French/German
**Solution:** Use `overflow: TextOverflow.ellipsis` or `maxLines: 2` for longer translations

### Issue: Arabic text not rendering RTL
**Solution:** Verify MaterialApp has GlobalWidgetsLocalizations.delegate and Directionality widget detects locale

---

**Last Updated:** 2025
**Status:** Infrastructure COMPLETE ✅ | Translations 37.5% complete ⏳
**Documentation:** Comprehensive usage guide with real examples
