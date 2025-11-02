import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../../widgets/animations/animated_card.dart';
import '../../widgets/ui/glass_card.dart';
import '../../utils/logger.dart';
import 'image_analysis_screen.dart';
import 'problem_solving_screen.dart';
import 'ai_tutor_chat_screen.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../config/responsive_typography.dart';
// duplicate glass_card import removed

class AITutorAdvancedScreen extends StatefulWidget {
  const AITutorAdvancedScreen({super.key});

  @override
  State<AITutorAdvancedScreen> createState() => _AITutorAdvancedScreenState();
}

class _AITutorAdvancedScreenState extends State<AITutorAdvancedScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ImagePicker _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'AI Tutor Advanced',
          style: glassTextStyle(
            ResponsiveTypography.headline2(context),
            color: Colors.white,
          ),
        ),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.chat),
            onPressed: _openChat,
            tooltip: 'Open Chat',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(icon: Icon(Icons.camera_alt), text: 'Image Analysis'),
            Tab(icon: Icon(Icons.psychology), text: 'Problem Solving'),
            Tab(icon: Icon(Icons.auto_fix_high), text: 'Smart Features'),
            Tab(icon: Icon(Icons.settings), text: 'Settings'),
          ],
        ),
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: TabBarView(
          controller: _tabController,
          children: [
            _buildImageAnalysisTab(),
            _buildProblemSolvingTab(),
            _buildSmartFeaturesTab(),
            _buildSettingsTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildImageAnalysisTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          AnimatedListCard(
            index: 0,
            child: _buildImageAnalysisCard(),
          ),
          const SizedBox(height: 16),
          AnimatedListCard(
            index: 1,
            child: _buildRecentAnalysisCard(),
          ),
        ],
      ),
    );
  }

  Widget _buildProblemSolvingTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          AnimatedListCard(
            index: 0,
            child: _buildProblemSolvingCard(),
          ),
          const SizedBox(height: 16),
          AnimatedListCard(
            index: 1,
            child: _buildProblemHistoryCard(),
          ),
        ],
      ),
    );
  }

  Widget _buildSmartFeaturesTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          AnimatedListCard(
            index: 0,
            child: _buildSmartTutoringCard(),
          ),
          const SizedBox(height: 16),
          AnimatedListCard(
            index: 1,
            child: _buildAdaptiveLearningCard(),
          ),
          const SizedBox(height: 16),
          AnimatedListCard(
            index: 2,
            child: _buildPersonalizedContentCard(),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          AnimatedListCard(
            index: 0,
            child: _buildAISettingsCard(),
          ),
          const SizedBox(height: 16),
          AnimatedListCard(
            index: 1,
            child: _buildLearningPreferencesCard(),
          ),
        ],
      ),
    );
  }

  Widget _buildImageAnalysisCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Image Analysis',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),

            Text(
              'Upload images of problems, diagrams, or handwritten notes for AI analysis',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.7),
                  ),
            ),

            const SizedBox(height: 20),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickImage('camera'),
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('Take Photo'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickImage('gallery'),
                    icon: const Icon(Icons.photo_library),
                    label: const Text('From Gallery'),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Analysis Types
            Text(
              'Analysis Types:',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 12),

            _buildAnalysisTypeItem('Math Problems',
                'Solve equations and show steps', Icons.calculate),
            _buildAnalysisTypeItem(
                'Diagrams', 'Explain scientific diagrams', Icons.science),
            _buildAnalysisTypeItem(
                'Handwriting', 'Convert handwritten notes to text', Icons.edit),
            _buildAnalysisTypeItem('Charts & Graphs',
                'Analyze data visualizations', Icons.bar_chart),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentAnalysisCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Recent Analysis',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            _buildRecentAnalysisItem(
                'Quadratic Equation', 'Math', '2 hours ago'),
            _buildRecentAnalysisItem('Physics Diagram', 'Physics', '1 day ago'),
            _buildRecentAnalysisItem(
                'Chemistry Formula', 'Chemistry', '3 days ago'),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _viewAllAnalysis,
                child: const Text('View All Analysis'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProblemSolvingCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Problem Solving',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            Text(
              'Get step-by-step solutions and explanations for complex problems',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.7),
                  ),
            ),
            const SizedBox(height: 20),
            _buildProblemTypeItem('Mathematics', 'Algebra, Calculus, Geometry',
                Icons.calculate, Colors.blue),
            _buildProblemTypeItem(
                'Physics',
                'Mechanics, Thermodynamics, Optics',
                Icons.science,
                Colors.green),
            _buildProblemTypeItem('Chemistry', 'Organic, Inorganic, Physical',
                Icons.biotech, Colors.orange),
            _buildProblemTypeItem('Biology', 'Cell Biology, Genetics, Ecology',
                Icons.eco, Colors.purple),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _startProblemSolving,
                icon: const Icon(Icons.psychology),
                label: const Text('Start Problem Solving'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProblemHistoryCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Problem History',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            _buildProblemHistoryItem(
                'Calculus Integration', 'Solved', '95% accuracy'),
            _buildProblemHistoryItem(
                'Physics Kinematics', 'In Progress', '80% accuracy'),
            _buildProblemHistoryItem(
                'Chemistry Stoichiometry', 'Solved', '90% accuracy'),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _viewAllProblems,
                child: const Text('View All Problems'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSmartTutoringCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Smart Tutoring',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            _buildSmartFeatureItem(
              'Adaptive Difficulty',
              'AI adjusts problem difficulty based on your performance',
              Icons.tune,
              true,
            ),
            _buildSmartFeatureItem(
              'Learning Style Detection',
              'AI identifies your learning style and adapts explanations',
              Icons.psychology,
              true,
            ),
            _buildSmartFeatureItem(
              'Mistake Pattern Analysis',
              'AI identifies common mistakes and provides targeted help',
              Icons.bug_report,
              false,
            ),
            _buildSmartFeatureItem(
              'Personalized Study Plan',
              'AI creates custom study plans based on your progress',
              Icons.schedule,
              true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdaptiveLearningCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Adaptive Learning',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            Text(
              'AI continuously adapts to your learning pace and preferences',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.7),
                  ),
            ),
            const SizedBox(height: 16),
            _buildAdaptiveItem('Learning Pace', 'Medium', 0.7),
            _buildAdaptiveItem('Concept Mastery', 'High', 0.85),
            _buildAdaptiveItem('Problem Solving', 'Medium', 0.6),
            _buildAdaptiveItem('Retention Rate', 'High', 0.9),
          ],
        ),
      ),
    );
  }

  Widget _buildPersonalizedContentCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Personalized Content',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            Text(
              'AI generates custom content based on your learning needs',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.7),
                  ),
            ),
            const SizedBox(height: 16),
            _buildContentItem(
                'Practice Problems', '25 generated today', Icons.quiz),
            _buildContentItem('Study Notes', '12 topics covered', Icons.note),
            _buildContentItem(
                'Explanations', '8 concepts explained', Icons.lightbulb),
            _buildContentItem(
                'Examples', '15 examples provided', Icons.lightbulb),
          ],
        ),
      ),
    );
  }

  Widget _buildAISettingsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'AI Settings',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            _buildSettingItem(
                'AI Response Style', 'Friendly and Encouraging', Icons.chat),
            _buildSettingItem('Explanation Detail', 'Detailed', Icons.info),
            _buildSettingItem('Learning Mode', 'Adaptive', Icons.school),
            _buildSettingItem(
                'Feedback Frequency', 'After Each Problem', Icons.feedback),
          ],
        ),
      ),
    );
  }

  Widget _buildLearningPreferencesCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Learning Preferences',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            _buildPreferenceItem('Visual Learning', true, Icons.visibility),
            _buildPreferenceItem('Step-by-step Solutions', true, Icons.list),
            _buildPreferenceItem('Alternative Methods', false, Icons.alt_route),
            _buildPreferenceItem('Real-world Examples', true, Icons.public),
          ],
        ),
      ),
    );
  }

  Widget _buildAnalysisTypeItem(
      String title, String description, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blue.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.blue, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  description,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.7),
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentAnalysisItem(String title, String subject, String time) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.blue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.image, color: Colors.blue),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  '$subject • $time',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.7),
                      ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.arrow_forward_ios, size: 16),
            onPressed: () => _viewAnalysis(title),
          ),
        ],
      ),
    );
  }

  Widget _buildProblemTypeItem(
      String title, String description, IconData icon, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  description,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.7),
                      ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.arrow_forward_ios, color: color, size: 16),
            onPressed: () => _selectProblemType(title),
          ),
        ],
      ),
    );
  }

  Widget _buildProblemHistoryItem(
      String title, String status, String accuracy) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.psychology, color: Colors.green),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  '$status • $accuracy',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.7),
                      ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.arrow_forward_ios, size: 16),
            onPressed: () => _viewProblem(title),
          ),
        ],
      ),
    );
  }

  Widget _buildSmartFeatureItem(
      String title, String description, IconData icon, bool enabled) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: enabled
            ? Colors.green.withValues(alpha: 0.1)
            : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: enabled
              ? Colors.green.withValues(alpha: 0.3)
              : Colors.grey.shade300,
        ),
      ),
      child: Row(
        children: [
          Icon(icon, color: enabled ? Colors.green : Colors.grey, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: enabled ? Colors.green : Colors.grey,
                  ),
                ),
                Text(
                  description,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.7),
                      ),
                ),
              ],
            ),
          ),
          Switch(
            value: enabled,
            onChanged: (value) => _toggleSmartFeature(title, value),
            activeThumbColor: Colors.green,
          ),
        ],
      ),
    );
  }

  Widget _buildAdaptiveItem(String title, String level, double progress) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title),
              Text(
                level,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: progress,
            valueColor: const AlwaysStoppedAnimation<Color>(Colors.blue),
          ),
        ],
      ),
    );
  }

  Widget _buildContentItem(String title, String count, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blue.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.blue, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Text(
            count,
            style: const TextStyle(
              color: Colors.blue,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingItem(String title, String value, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.blue, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  value,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.7),
                      ),
                ),
              ],
            ),
          ),
          const Icon(Icons.arrow_forward_ios, size: 16),
        ],
      ),
    );
  }

  Widget _buildPreferenceItem(String title, bool enabled, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.blue, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Switch(
            value: enabled,
            onChanged: (value) => _togglePreference(title, value),
            activeThumbColor: Colors.blue,
          ),
        ],
      ),
    );
  }

  Future<void> _pickImage(dynamic source) async {
    try {
      // Map the incoming source to ImageSource
      final ImageSource imageSource;
      if (source is ImageSource) {
        imageSource = source;
      } else if (source is String) {
        imageSource = source.toLowerCase().contains('camera')
            ? ImageSource.camera
            : ImageSource.gallery;
      } else {
        imageSource = ImageSource.gallery;
      }

      // Await image picker to ensure modal is fully dismissed
      final XFile? image = await _imagePicker.pickImage(
        source: imageSource,
        imageQuality: 85,
        maxWidth: 2048,
        maxHeight: 2048,
      );

      // Check if widget is still mounted after async operation
      if (!mounted) return;

      if (image != null) {
        // ✅ FIX: Pass the selected image to ImageAnalysisScreen
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ImageAnalysisScreen(
              initialImage: File(image.path), // Pass the image!
            ),
          ),
        );
      } else {
        // User cancelled - show informative message
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No image selected'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      Logger.error('Error picking image: $e');
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error selecting image: ${e.toString()}'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  void _openChat() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AITutorChatScreen(),
      ),
    );
  }

  void _startProblemSolving() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ProblemSolvingScreen(),
      ),
    );
  }

  void _viewAllAnalysis() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Viewing all analysis...'),
      ),
    );
  }

  void _viewAnalysis(String title) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ImageAnalysisScreen(),
      ),
    );
  }

  void _selectProblemType(String type) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Selected problem type: $type'),
      ),
    );
  }

  void _viewAllProblems() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Viewing all problems...'),
      ),
    );
  }

  void _viewProblem(String title) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Viewing problem: $title'),
      ),
    );
  }

  void _toggleSmartFeature(String feature, bool enabled) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature ${enabled ? 'enabled' : 'disabled'}'),
      ),
    );
  }

  void _togglePreference(String preference, bool enabled) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$preference ${enabled ? 'enabled' : 'disabled'}'),
      ),
    );
  }
}
