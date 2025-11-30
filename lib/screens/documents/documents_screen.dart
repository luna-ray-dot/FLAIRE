// ignore_for_file: duplicate_import
// Removed unnecessary dart:ui import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/document_provider.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../navigation/app_router.dart';
import '../../theme/app_theme.dart';
import '../../widgets/documents/course_card.dart';
import '../../widgets/documents/upload_fab.dart';
import '../../widgets/documents/recent_uploads_list.dart';
import '../../widgets/navigation/glassmorphic_bottom_nav.dart';
import '../../l10n/app_localizations.dart';

/// Documents Screen for managing uploaded documents and courses
class DocumentsScreen extends StatefulWidget {
  const DocumentsScreen({super.key});

  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen> {
  @override
  void initState() {
    super.initState();
    _loadDocuments();
  }

  Future<void> _loadDocuments() async {
    await context.read<DocumentProvider>().loadCourses();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppTheme.backgroundColor,
          body: CustomScrollView(
            slivers: [
              // App Bar
              SliverAppBar(
                expandedHeight: 120,
                floating: false,
                pinned: true,
                backgroundColor: Colors.transparent,
                flexibleSpace: FlexibleSpaceBar(
                  title: AppTheme.gradientText(
                    AppLocalizations.of(context)?.documents ?? 'Documents',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),
                  background: Consumer<GradientThemeProvider>(
                    builder: (context, provider, child) {
                      return Container(
                        decoration: BoxDecoration(
                          gradient: provider.currentGradient,
                        ),
                      );
                    },
                  ),
                ),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.refresh, color: Colors.white),
                    onPressed: _loadDocuments,
                  ),
                ],
              ),

              // Content
              SliverPadding(
                padding: const EdgeInsets.all(AppTheme.spacingM),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // Quick Upload Section
                    _buildQuickUploadSection(),

                    const SizedBox(height: AppTheme.spacingL),

                    // Recent Uploads
                    _buildRecentUploads(),

                    const SizedBox(height: AppTheme.spacingL),

                    // Courses Section
                    _buildCoursesSection(),

                    const SizedBox(height: AppTheme.spacingXL),
                    // Bottom padding for glassmorphic nav bar
                    const SizedBox(height: 100),
                  ]),
                ),
              ),
            ],
          ),
          floatingActionButton: const UploadFAB(),
        ),
        // Glassmorphic Bottom Navigation
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: GlassmorphicBottomNav(
            currentRoute: AppRouter.documentsRoute,
          ),
        ),
      ],
    );
  }

  Widget _buildQuickUploadSection() {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      decoration: AppTheme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusM),
                ),
                child: const Icon(
                  Icons.upload_file,
                  color: AppTheme.primaryColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppTheme.spacingM),
              Text(
                l10n?.quickUpload ?? 'Quick Upload',
                style: AppTheme.headline5,
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingM),
          Text(
            l10n?.quickUploadDescription ??
                'Upload documents to create personalized study materials and courses.',
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: AppTheme.spacingL),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    AppRouter.pushNamed(context, AppRouter.documentUploadRoute);
                  },
                  icon: const Icon(Icons.upload),
                  label: Text(l10n?.uploadDocument ?? 'Upload Document'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                    padding:
                        const EdgeInsets.symmetric(vertical: AppTheme.spacingM),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppTheme.radiusL),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppTheme.spacingM),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    _showUploadOptions();
                  },
                  icon: const Icon(Icons.more_horiz),
                  label: Text(l10n?.moreOptions ?? 'More Options'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.primaryColor,
                    side: const BorderSide(color: AppTheme.primaryColor),
                    padding:
                        const EdgeInsets.symmetric(vertical: AppTheme.spacingM),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppTheme.radiusL),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRecentUploads() {
    final l10n = AppLocalizations.of(context);
    return Consumer<DocumentProvider>(
      builder: (context, documentProvider, child) {
        if (documentProvider.recentUploads.isEmpty) {
          return const SizedBox.shrink();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  l10n?.recentUploads ?? 'Recent Uploads',
                  style: AppTheme.headline5,
                ),
                TextButton(
                  onPressed: () {
                    // Navigate to upload history
                  },
                  child: Text(l10n?.viewAll ?? 'View All'),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingM),
            RecentUploadsList(
              uploads: documentProvider.recentUploads.take(3).toList(),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCoursesSection() {
    final l10n = AppLocalizations.of(context);
    return Consumer<DocumentProvider>(
      builder: (context, documentProvider, child) {
        if (documentProvider.courses.isEmpty) {
          return _buildNoCoursesCard();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  l10n?.myCourses ?? 'My Courses',
                  style: AppTheme.headline5,
                ),
                TextButton(
                  onPressed: () {
                    // Navigate to all courses
                  },
                  child: Text(l10n?.viewAll ?? 'View All'),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingM),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: AppTheme.spacingM,
                mainAxisSpacing: AppTheme.spacingM,
                childAspectRatio: 0.8,
              ),
              itemCount: documentProvider.courses.length,
              itemBuilder: (context, index) {
                final course = documentProvider.courses[index];
                return CourseCard(
                  course: course,
                  onTap: () {
                    AppRouter.pushNamed(
                      context,
                      AppRouter.courseDetailRoute,
                      arguments: {'courseId': course.id},
                    );
                  },
                );
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildNoCoursesCard() {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      decoration: AppTheme.cardDecoration,
      child: Column(
        children: [
          const Icon(
            Icons.folder_open,
            size: 64,
            color: AppTheme.textTertiary,
          ),
          const SizedBox(height: AppTheme.spacingM),
          Text(
            l10n?.noDocumentsYet ?? 'No Documents Yet',
            style: AppTheme.headline6.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: AppTheme.spacingS),
          Text(
            l10n?.uploadFirstDocument ??
                'Upload your first document to start creating personalized study materials',
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textTertiary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppTheme.spacingL),
          ElevatedButton.icon(
            onPressed: () {
              AppRouter.pushNamed(context, AppRouter.documentUploadRoute);
            },
            icon: const Icon(Icons.upload),
            label: Text(l10n?.uploadDocument ?? 'Upload Document'),
          ),
        ],
      ),
    );
  }

  void _showUploadOptions() {
    final l10n = AppLocalizations.of(context);
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n?.uploadOptions ?? 'Upload Options',
              style: AppTheme.headline6,
            ),
            const SizedBox(height: AppTheme.spacingL),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: Text(l10n?.takePhoto ?? 'Take Photo'),
              subtitle: Text(l10n?.captureDocumentWithCamera ??
                  'Capture document with camera'),
              onTap: () {
                Navigator.pop(context);
                // Implement camera capture
              },
            ),
            ListTile(
              leading: const Icon(Icons.folder),
              title: Text(l10n?.chooseFromGallery ?? 'Choose from Gallery'),
              subtitle: Text(l10n?.selectFromDeviceStorage ??
                  'Select from device storage'),
              onTap: () {
                Navigator.pop(context);
                // Implement gallery selection
              },
            ),
            ListTile(
              leading: const Icon(Icons.cloud_upload),
              title: Text(l10n?.uploadFromCloud ?? 'Upload from Cloud'),
              subtitle: Text(l10n?.importFromCloudServices ??
                  'Import from Google Drive, Dropbox'),
              onTap: () {
                Navigator.pop(context);
                // Implement cloud upload
              },
            ),
          ],
        ),
      ),
    );
  }
}
