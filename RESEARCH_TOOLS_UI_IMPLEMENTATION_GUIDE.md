# Research Tools UI Implementation Guide

## Quick Start - Replace Mock with Real Implementation

### Step 1: Update Imports in `research_tools_screen.dart`

```dart
// Add these imports at the top
import 'package:firebase_auth/firebase_auth.dart';
import '../../../services/research/enterprise_research_service.dart';
import '../../../services/research/citation_service.dart';
import '../../../services/research/plagiarism_service.dart';
import '../../../services/research/source_verification_service.dart';
```

### Step 2: Replace State Variables

```dart
class _ResearchToolsScreenState extends State<ResearchToolsScreen> {
  // REPLACE OLD SERVICE
  // final AdvancedStudyToolsService _researchService = AdvancedStudyToolsService();
  
  // WITH NEW ENTERPRISE SERVICE
  final EnterpriseResearchService _enterpriseService = EnterpriseResearchService();
  final _user = FirebaseAuth.instance.currentUser!;
  
  // Remove these old state variables (now using Firestore streams)
  // List<Citation> _citations = [];
  // List<ResearchSource> _sources = [];
  // List<BibliographyEntry> _bibliography = [];
}
```

### Step 3: Replace Citations Tab with Real-Time Stream

**OLD CODE (Remove this)**:
```dart
// Don't use this anymore
Future<void> _loadData() async {
  final citations = await _researchService.getCitations();
  setState(() {
    _citations = citations;
  });
}
```

**NEW CODE (Use this)**:
```dart
Widget _buildCitationsTab() {
  return StreamBuilder<List<Citation>>(
    stream: _enterpriseService.getCitations(_user.uid),
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return Center(child: CircularProgressIndicator());
      }
      
      if (snapshot.hasError) {
        return Center(child: Text('Error: ${snapshot.error}'));
      }
      
      final citations = snapshot.data ?? [];
      
      if (citations.isEmpty) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.library_books, size: 64, color: Colors.grey),
              SizedBox(height: 16),
              Text('No citations yet'),
              SizedBox(height: 8),
              ElevatedButton.icon(
                icon: Icon(Icons.add),
                label: Text('Add Citation'),
                onPressed: _showAddCitationOptions,
              ),
            ],
          ),
        );
      }
      
      return ListView.builder(
        itemCount: citations.length,
        itemBuilder: (context, index) {
          final citation = citations[index];
          return _buildCitationCard(citation);
        },
      );
    },
  );
}
```

### Step 4: Replace "Add Sample Citation" with Real Options

**REMOVE THIS** (Mock data button):
```dart
ElevatedButton(
  onPressed: () async {
    await _researchService.addCitation(
      title: 'Sample Research Paper',  // FAKE DATA
      author: 'John Doe',
      // ...
    );
  },
  child: Text('Add Sample Citation'),
)
```

**ADD THIS** (Real options):
```dart
void _showAddCitationOptions() {
  showModalBottomSheet(
    context: context,
    builder: (context) => Container(
      padding: EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: Icon(Icons.link, color: Theme.of(context).primaryColor),
            title: Text('Import from URL'),
            subtitle: Text('Automatically extract citation from webpage'),
            onTap: () {
              Navigator.pop(context);
              _showImportFromUrlDialog();
            },
          ),
          ListTile(
            leading: Icon(Icons.search, color: Theme.of(context).primaryColor),
            title: Text('Search Academic Papers'),
            subtitle: Text('Find papers from CrossRef, Semantic Scholar'),
            onTap: () {
              Navigator.pop(context);
              _showAcademicSearchDialog();
            },
          ),
          ListTile(
            leading: Icon(Icons.edit, color: Theme.of(context).primaryColor),
            title: Text('Manual Entry'),
            subtitle: Text('Enter citation details manually'),
            onTap: () {
              Navigator.pop(context);
              _showManualEntryDialog();
            },
          ),
        ],
      ),
    ),
  );
}
```

### Step 5: Add Import from URL Dialog

```dart
void _showImportFromUrlDialog() {
  final urlController = TextEditingController();
  
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Import Citation from URL'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: urlController,
            decoration: InputDecoration(
              labelText: 'URL or DOI',
              hintText: 'https://example.com/paper or 10.1234/abcd',
              prefixIcon: Icon(Icons.link),
            ),
            keyboardType: TextInputType.url,
          ),
          SizedBox(height: 16),
          Text(
            'We\'ll automatically extract citation information from the URL',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () async {
            final url = urlController.text.trim();
            if (url.isEmpty) return;
            
            Navigator.pop(context);
            
            // Show loading
            showDialog(
              context: context,
              barrierDismissible: false,
              builder: (context) => Center(child: CircularProgressIndicator()),
            );
            
            // Import citation
            final citation = await _enterpriseService.importCitationFromUrl(
              userId: _user.uid,
              url: url,
              citationStyle: 'APA',
            );
            
            Navigator.pop(context); // Close loading
            
            if (citation != null) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('✅ Citation imported successfully!'),
                  backgroundColor: Colors.green,
                ),
              );
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('❌ Could not extract citation from URL'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          },
          child: Text('Import'),
        ),
      ],
    ),
  );
}
```

### Step 6: Add Academic Search Dialog

```dart
void _showAcademicSearchDialog() {
  final searchController = TextEditingController();
  
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Search Academic Papers'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: searchController,
            decoration: InputDecoration(
              labelText: 'Search Query',
              hintText: 'e.g., machine learning education',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          SizedBox(height: 16),
          Text(
            'Search across CrossRef, Semantic Scholar, and OpenAlex',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () async {
            final query = searchController.text.trim();
            if (query.isEmpty) return;
            
            Navigator.pop(context);
            
            // Show loading
            showDialog(
              context: context,
              barrierDismissible: false,
              builder: (context) => Center(child: CircularProgressIndicator()),
            );
            
            // Search and add citations
            final citations = await _enterpriseService.searchAndAddCitations(
              userId: _user.uid,
              query: query,
              citationStyle: 'APA',
            );
            
            Navigator.pop(context); // Close loading
            
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('✅ Found ${citations.length} papers and added to library'),
                backgroundColor: Colors.green,
              ),
            );
          },
          child: Text('Search'),
        ),
      ],
    ),
  );
}
```

### Step 7: Replace Plagiarism Check

**OLD CODE (Remove)**:
```dart
final result = await _researchService.checkPlagiarism(text, sources);
```

**NEW CODE (Use this)**:
```dart
Future<void> _checkPlagiarism(String text) async {
  if (text.isEmpty || text.length < 50) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Text must be at least 50 characters')),
    );
    return;
  }
  
  // Show loading
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Checking for plagiarism...', style: TextStyle(color: Colors.white)),
        ],
      ),
    ),
  );
  
  // Perform check
  final result = await _enterpriseService.checkPlagiarism(
    userId: _user.uid,
    text: text,
  );
  
  Navigator.pop(context); // Close loading
  
  // Show results
  _showPlagiarismResultDialog(result);
}

void _showPlagiarismResultDialog(PlagiarismCheckResult result) {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Row(
        children: [
          Icon(
            result.isPlagiarized ? Icons.warning : Icons.check_circle,
            color: result.isPlagiarized ? Colors.red : Colors.green,
          ),
          SizedBox(width: 8),
          Text(result.isPlagiarized ? 'Plagiarism Detected' : 'Original Content'),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Similarity Score
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: result.isPlagiarized ? Colors.red[50] : Colors.green[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Similarity Score'),
                        Text(
                          '${result.plagiarismPercentage.toStringAsFixed(1)}%',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: result.isPlagiarized ? Colors.red : Colors.green,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    result.isPlagiarized ? Icons.trending_up : Icons.trending_down,
                    color: result.isPlagiarized ? Colors.red : Colors.green,
                    size: 48,
                  ),
                ],
              ),
            ),
            
            SizedBox(height: 16),
            
            // Matches
            if (result.matches.isNotEmpty) ...[
              Text('Matches Found:', style: TextStyle(fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              ...result.matches.map((match) => Card(
                margin: EdgeInsets.symmetric(vertical: 4),
                child: ListTile(
                  title: Text(match.source),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        match.matchedText,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (match.url.isNotEmpty)
                        Text(match.url, style: TextStyle(fontSize: 10)),
                    ],
                  ),
                  trailing: Container(
                    padding: EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.orange,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '${(match.similarity * 100).toStringAsFixed(0)}%',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              )).toList(),
            ],
            
            SizedBox(height: 16),
            
            // Recommendations
            Text('Recommendations:', style: TextStyle(fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            ...result.suggestions.map((suggestion) => Padding(
              padding: EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('• ', style: TextStyle(fontSize: 16)),
                  Expanded(child: Text(suggestion)),
                ],
              ),
            )).toList(),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Close'),
        ),
      ],
    ),
  );
}
```

### Step 8: Update Source Verification

**OLD CODE (Remove)**:
```dart
await _researchService.verifyResearchSource(source);
```

**NEW CODE (Use this)**:
```dart
Future<void> _verifySource(ResearchSource source) async {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => Center(child: CircularProgressIndicator()),
  );
  
  await _enterpriseService.verifyResearchSource(source, _user.uid);
  
  Navigator.pop(context);
  
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text('✅ Source verified!'),
      backgroundColor: Colors.green,
    ),
  );
}

Widget _buildSourceCard(ResearchSource source) {
  return Card(
    child: ListTile(
      title: Text(source.title),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(source.url, maxLines: 1, overflow: TextOverflow.ellipsis),
          SizedBox(height: 4),
          Row(
            children: [
              Icon(
                source.isVerified ? Icons.verified : Icons.warning_amber,
                size: 16,
                color: source.isVerified ? Colors.green : Colors.orange,
              ),
              SizedBox(width: 4),
              Text(
                source.isVerified ? 'Verified' : 'Not Verified',
                style: TextStyle(fontSize: 12),
              ),
              SizedBox(width: 16),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: _getReliabilityColor(source.reliabilityScore),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'Reliability: ${(source.reliabilityScore * 100).toStringAsFixed(0)}%',
                  style: TextStyle(fontSize: 10, color: Colors.white),
                ),
              ),
            ],
          ),
        ],
      ),
      trailing: IconButton(
        icon: Icon(Icons.info),
        onPressed: () => _showSourceDetails(source),
      ),
    ),
  );
}

Color _getReliabilityColor(double score) {
  if (score >= 0.8) return Colors.green;
  if (score >= 0.6) return Colors.orange;
  return Colors.red;
}
```

### Step 9: Add Bibliography Generation

```dart
Future<void> _generateBibliography() async {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => Center(child: CircularProgressIndicator()),
  );
  
  final entries = await _enterpriseService.generateBibliography(
    userId: _user.uid,
    citationStyle: 'APA', // Get from settings
  );
  
  Navigator.pop(context);
  
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text('✅ Generated ${entries.length} bibliography entries'),
      backgroundColor: Colors.green,
    ),
  );
}

Widget _buildBibliographyTab() {
  return StreamBuilder<List<BibliographyEntry>>(
    stream: _enterpriseService.getBibliography(_user.uid),
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return Center(child: CircularProgressIndicator());
      }
      
      final entries = snapshot.data ?? [];
      
      if (entries.isEmpty) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.list_alt, size: 64, color: Colors.grey),
              SizedBox(height: 16),
              Text('No bibliography entries'),
              SizedBox(height: 8),
              ElevatedButton(
                onPressed: _generateBibliography,
                child: Text('Generate Bibliography'),
              ),
            ],
          ),
        );
      }
      
      return Column(
        children: [
          Padding(
            padding: EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${entries.length} entries',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                ElevatedButton.icon(
                  icon: Icon(Icons.file_download),
                  label: Text('Export BibTeX'),
                  onPressed: _exportBibTeX,
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: entries.length,
              itemBuilder: (context, index) {
                final entry = entries[index];
                return Card(
                  margin: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: Text(entry.formattedCitation),
                  ),
                );
              },
            ),
          ),
        ],
      );
    },
  );
}
```

### Step 10: Add Settings Tab with Real Sync

```dart
Widget _buildSettingsTab() {
  return StreamBuilder<ResearchSettings?>(
    stream: _enterpriseService.watchResearchSettings(_user.uid),
    builder: (context, snapshot) {
      final settings = snapshot.data ?? ResearchSettings.defaultSettings();
      
      return ListView(
        children: [
          ListTile(
            title: Text('Citation Style'),
            subtitle: Text(settings.citationStyle),
            trailing: DropdownButton<String>(
              value: settings.citationStyle,
              items: ['APA', 'MLA', 'Chicago', 'Harvard', 'IEEE', 'Vancouver']
                  .map((style) => DropdownMenuItem(
                        value: style,
                        child: Text(style),
                      ))
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  _updateSettings(settings.copyWith(citationStyle: value));
                }
              },
            ),
          ),
          SwitchListTile(
            title: Text('Auto-Save'),
            subtitle: Text('Automatically save changes'),
            value: settings.autoSave,
            onChanged: (value) {
              _updateSettings(settings.copyWith(autoSave: value));
            },
          ),
          SwitchListTile(
            title: Text('Source Verification'),
            subtitle: Text('Verify sources when adding'),
            value: settings.enableSourceVerification,
            onChanged: (value) {
              _updateSettings(settings.copyWith(enableSourceVerification: value));
            },
          ),
          SwitchListTile(
            title: Text('Plagiarism Check'),
            subtitle: Text('Check for plagiarism automatically'),
            value: settings.enablePlagiarismCheck,
            onChanged: (value) {
              _updateSettings(settings.copyWith(enablePlagiarismCheck: value));
            },
          ),
        ],
      );
    },
  );
}

Future<void> _updateSettings(ResearchSettings settings) async {
  await _enterpriseService.saveResearchSettings(
    userId: _user.uid,
    settings: settings,
  );
}
```

---

## Summary of Changes

### Files to Modify
1. **`lib/screens/advanced_study_tools/research_tools_screen.dart`** - Main UI updates

### Key Replacements
| Old (Mock) | New (Real) |
|------------|------------|
| `AdvancedStudyToolsService` | `EnterpriseResearchService` |
| `addCitation()` with hardcoded data | `importCitationFromUrl()` or `searchAndAddCitations()` |
| `List<Citation> _citations` | `Stream<List<Citation>>` from Firestore |
| SharedPreferences loading | Real-time Firestore streams |
| Basic plagiarism check | Advanced multi-algorithm check |
| Mock source verification | HTTP validation with domain authority |

### New Features Added
- ✅ Import from URL
- ✅ Academic search (3 APIs)
- ✅ Real-time sync
- ✅ BibTeX export
- ✅ Advanced plagiarism with highlighting
- ✅ Source reliability scoring
- ✅ Cloud settings sync

---

## Testing Steps

1. **Test Citation Import**:
   - Try URL: `https://doi.org/10.1145/1234567`
   - Try URL: `https://arxiv.org/abs/1234.5678`
   - Try URL: Any academic paper URL

2. **Test Academic Search**:
   - Search: "machine learning"
   - Search: "education technology"
   - Verify results appear

3. **Test Plagiarism**:
   - Paste a paragraph from Wikipedia
   - Check it detects high similarity
   - Verify recommendations appear

4. **Test Verification**:
   - Add source from `.edu` domain → Should score high
   - Add source from random blog → Should score low
   - Verify badge colors match scores

5. **Test Sync**:
   - Add citation on one device
   - Check it appears on another device
   - Verify real-time updates work

---

## Deployment Checklist

- [ ] Add Firestore security rules (see main documentation)
- [ ] Test all features in debug mode
- [ ] Test real-time sync across devices
- [ ] Verify error handling
- [ ] Test offline mode (cached data)
- [ ] Build release APK/IPA
- [ ] Submit to App Store/Play Store

---

**🎉 You're now using enterprise-grade Research Tools with real APIs and cloud backend!**
