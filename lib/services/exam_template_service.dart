import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flaire/models/exam_template.dart';
import 'package:flaire/utils/logger.dart';

/// Service for managing exam templates in Firestore
/// Provides CRUD operations, search, filtering, and template usage tracking
class ExamTemplateService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  static const String _collectionName = 'exam_templates';

  /// Get current user ID
  String get _currentUserId => _auth.currentUser?.uid ?? '';

  /// Create a new exam template
  Future<String> createTemplate(ExamTemplate template) async {
    try {
      Logger.info('Creating new exam template: ${template.title}');

      final docRef = await _firestore.collection(_collectionName).add(
            template
                .copyWith(
                  createdBy: _currentUserId,
                  createdAt: DateTime.now(),
                  updatedAt: DateTime.now(),
                )
                .toMap(),
          );

      Logger.info('Template created with ID: ${docRef.id}');
      return docRef.id;
    } catch (e) {
      Logger.error('Failed to create template: $e');
      throw Exception('Failed to create template: $e');
    }
  }

  /// Update an existing template
  Future<void> updateTemplate(ExamTemplate template) async {
    try {
      Logger.info('Updating template: ${template.id}');

      await _firestore
          .collection(_collectionName)
          .doc(template.id)
          .update(template.copyWith(updatedAt: DateTime.now()).toMap());

      Logger.info('Template updated successfully');
    } catch (e) {
      Logger.error('Failed to update template: $e');
      throw Exception('Failed to update template: $e');
    }
  }

  /// Delete a template (hard delete)
  Future<void> deleteTemplate(String templateId) async {
    try {
      Logger.info('Deleting template: $templateId');

      await _firestore.collection(_collectionName).doc(templateId).delete();

      Logger.info('Template deleted successfully');
    } catch (e) {
      Logger.error('Failed to delete template: $e');
      throw Exception('Failed to delete template: $e');
    }
  }

  /// Archive a template (soft delete)
  Future<void> archiveTemplate(String templateId) async {
    try {
      Logger.info('Archiving template: $templateId');

      await _firestore.collection(_collectionName).doc(templateId).update({
        'isArchived': true,
        'updatedAt': Timestamp.now(),
      });

      Logger.info('Template archived successfully');
    } catch (e) {
      Logger.error('Failed to archive template: $e');
      throw Exception('Failed to archive template: $e');
    }
  }

  /// Restore an archived template
  Future<void> restoreTemplate(String templateId) async {
    try {
      Logger.info('Restoring template: $templateId');

      await _firestore.collection(_collectionName).doc(templateId).update({
        'isArchived': false,
        'updatedAt': Timestamp.now(),
      });

      Logger.info('Template restored successfully');
    } catch (e) {
      Logger.error('Failed to restore template: $e');
      throw Exception('Failed to restore template: $e');
    }
  }

  /// Duplicate a template
  Future<String> duplicateTemplate(String templateId, String newTitle) async {
    try {
      Logger.info('Duplicating template: $templateId');

      // Get original template
      final doc =
          await _firestore.collection(_collectionName).doc(templateId).get();

      if (!doc.exists) {
        throw Exception('Template not found');
      }

      final originalTemplate = ExamTemplate.fromFirestore(doc);

      // Create duplicate
      final duplicate = originalTemplate.duplicate(newTitle: newTitle);
      final newId = await createTemplate(duplicate);

      Logger.info('Template duplicated with new ID: $newId');
      return newId;
    } catch (e) {
      Logger.error('Failed to duplicate template: $e');
      throw Exception('Failed to duplicate template: $e');
    }
  }

  /// Get a single template by ID
  Future<ExamTemplate?> getTemplate(String templateId) async {
    try {
      final doc =
          await _firestore.collection(_collectionName).doc(templateId).get();

      if (!doc.exists) {
        Logger.warning('Template not found: $templateId');
        return null;
      }

      return ExamTemplate.fromFirestore(doc);
    } catch (e) {
      Logger.error('Failed to get template: $e');
      throw Exception('Failed to get template: $e');
    }
  }

  /// Get all templates created by current user
  Future<List<ExamTemplate>> getMyTemplates(
      {bool includeArchived = false}) async {
    try {
      Logger.info('Fetching templates for user: $_currentUserId');

      var query = _firestore
          .collection(_collectionName)
          .where('createdBy', isEqualTo: _currentUserId);

      if (!includeArchived) {
        query = query.where('isArchived', isEqualTo: false);
      }

      final snapshot = await query.orderBy('updatedAt', descending: true).get();

      final templates =
          snapshot.docs.map((doc) => ExamTemplate.fromFirestore(doc)).toList();

      Logger.info('Fetched ${templates.length} templates');
      return templates;
    } catch (e) {
      Logger.error('Failed to fetch templates: $e');
      throw Exception('Failed to fetch templates: $e');
    }
  }

  /// Get all public templates (from other teachers)
  Future<List<ExamTemplate>> getPublicTemplates() async {
    try {
      Logger.info('Fetching public templates');

      final snapshot = await _firestore
          .collection(_collectionName)
          .where('isPublic', isEqualTo: true)
          .where('isArchived', isEqualTo: false)
          .orderBy('usageCount', descending: true)
          .get();

      final templates =
          snapshot.docs.map((doc) => ExamTemplate.fromFirestore(doc)).toList();

      Logger.info('Fetched ${templates.length} public templates');
      return templates;
    } catch (e) {
      Logger.error('Failed to fetch public templates: $e');
      throw Exception('Failed to fetch public templates: $e');
    }
  }

  /// Search templates by query string
  Future<List<ExamTemplate>> searchTemplates(String query,
      {bool includePublic = true}) async {
    try {
      Logger.info('Searching templates: $query');

      // Get all templates (this could be optimized with Algolia/Elasticsearch in production)
      final myTemplates = await getMyTemplates();
      final publicTemplates =
          includePublic ? await getPublicTemplates() : <ExamTemplate>[];

      final allTemplates = [...myTemplates, ...publicTemplates];

      // Filter by search query
      final results =
          allTemplates.where((t) => t.matchesSearch(query)).toList();

      Logger.info('Found ${results.length} matching templates');
      return results;
    } catch (e) {
      Logger.error('Failed to search templates: $e');
      throw Exception('Failed to search templates: $e');
    }
  }

  /// Filter templates by subject, difficulty, and tags
  Future<List<ExamTemplate>> filterTemplates({
    String? subject,
    String? difficulty,
    List<String>? tags,
    bool includePublic = true,
  }) async {
    try {
      Logger.info(
          'Filtering templates: subject=$subject, difficulty=$difficulty, tags=$tags');

      // Get all templates
      final myTemplates = await getMyTemplates();
      final publicTemplates =
          includePublic ? await getPublicTemplates() : <ExamTemplate>[];

      final allTemplates = [...myTemplates, ...publicTemplates];

      // Apply filters
      final results = allTemplates
          .where((t) => t.matchesFilters(
                subject: subject,
                difficulty: difficulty,
                tags: tags,
              ))
          .toList();

      Logger.info('Found ${results.length} matching templates');
      return results;
    } catch (e) {
      Logger.error('Failed to filter templates: $e');
      throw Exception('Failed to filter templates: $e');
    }
  }

  /// Get templates by subject
  Future<List<ExamTemplate>> getTemplatesBySubject(String subject) async {
    try {
      Logger.info('Fetching templates for subject: $subject');

      final snapshot = await _firestore
          .collection(_collectionName)
          .where('subject', isEqualTo: subject)
          .where('isArchived', isEqualTo: false)
          .orderBy('updatedAt', descending: true)
          .get();

      final templates =
          snapshot.docs.map((doc) => ExamTemplate.fromFirestore(doc)).toList();

      Logger.info('Fetched ${templates.length} templates for $subject');
      return templates;
    } catch (e) {
      Logger.error('Failed to fetch templates by subject: $e');
      throw Exception('Failed to fetch templates by subject: $e');
    }
  }

  /// Increment usage count when template is used to create an exam
  Future<void> incrementTemplateUsage(String templateId) async {
    try {
      Logger.info('Incrementing usage count for template: $templateId');

      await _firestore.collection(_collectionName).doc(templateId).update({
        'usageCount': FieldValue.increment(1),
        'updatedAt': Timestamp.now(),
      });

      Logger.info('Template usage incremented');
    } catch (e) {
      Logger.error('Failed to increment template usage: $e');
      throw Exception('Failed to increment template usage: $e');
    }
  }

  /// Get template statistics
  Future<ExamTemplateStats> getTemplateStats() async {
    try {
      Logger.info('Calculating template statistics');

      final templates = await getMyTemplates(includeArchived: true);
      final stats = ExamTemplateStats.fromTemplates(templates);

      Logger.info('Template statistics calculated');
      return stats;
    } catch (e) {
      Logger.error('Failed to get template stats: $e');
      throw Exception('Failed to get template stats: $e');
    }
  }

  /// Get most used templates (trending)
  Future<List<ExamTemplate>> getTrendingTemplates({int limit = 10}) async {
    try {
      Logger.info('Fetching trending templates');

      final snapshot = await _firestore
          .collection(_collectionName)
          .where('isPublic', isEqualTo: true)
          .where('isArchived', isEqualTo: false)
          .orderBy('usageCount', descending: true)
          .limit(limit)
          .get();

      final templates =
          snapshot.docs.map((doc) => ExamTemplate.fromFirestore(doc)).toList();

      Logger.info('Fetched ${templates.length} trending templates');
      return templates;
    } catch (e) {
      Logger.error('Failed to fetch trending templates: $e');
      throw Exception('Failed to fetch trending templates: $e');
    }
  }

  /// Get recently created/updated templates
  Future<List<ExamTemplate>> getRecentTemplates({int limit = 10}) async {
    try {
      Logger.info('Fetching recent templates');

      final snapshot = await _firestore
          .collection(_collectionName)
          .where('createdBy', isEqualTo: _currentUserId)
          .where('isArchived', isEqualTo: false)
          .orderBy('updatedAt', descending: true)
          .limit(limit)
          .get();

      final templates =
          snapshot.docs.map((doc) => ExamTemplate.fromFirestore(doc)).toList();

      Logger.info('Fetched ${templates.length} recent templates');
      return templates;
    } catch (e) {
      Logger.error('Failed to fetch recent templates: $e');
      throw Exception('Failed to fetch recent templates: $e');
    }
  }

  /// Toggle template visibility (public/private)
  Future<void> toggleTemplateVisibility(
      String templateId, bool isPublic) async {
    try {
      Logger.info('Toggling visibility for template: $templateId to $isPublic');

      await _firestore.collection(_collectionName).doc(templateId).update({
        'isPublic': isPublic,
        'updatedAt': Timestamp.now(),
      });

      Logger.info('Template visibility updated');
    } catch (e) {
      Logger.error('Failed to toggle template visibility: $e');
      throw Exception('Failed to toggle template visibility: $e');
    }
  }

  /// Stream of template changes for real-time updates
  Stream<List<ExamTemplate>> streamMyTemplates({bool includeArchived = false}) {
    try {
      var query = _firestore
          .collection(_collectionName)
          .where('createdBy', isEqualTo: _currentUserId);

      if (!includeArchived) {
        query = query.where('isArchived', isEqualTo: false);
      }

      return query.orderBy('updatedAt', descending: true).snapshots().map(
            (snapshot) => snapshot.docs
                .map((doc) => ExamTemplate.fromFirestore(doc))
                .toList(),
          );
    } catch (e) {
      Logger.error('Failed to stream templates: $e');
      throw Exception('Failed to stream templates: $e');
    }
  }

  /// Get all unique subjects from templates
  Future<List<String>> getAllSubjects() async {
    try {
      Logger.info('Fetching all unique subjects');

      final snapshot = await _firestore
          .collection(_collectionName)
          .where('isArchived', isEqualTo: false)
          .get();

      final subjects = <String>{};
      for (final doc in snapshot.docs) {
        final subject = doc.data()['subject'] as String?;
        if (subject != null) {
          subjects.add(subject);
        }
      }

      final sortedSubjects = subjects.toList()..sort();
      Logger.info('Found ${sortedSubjects.length} unique subjects');
      return sortedSubjects;
    } catch (e) {
      Logger.error('Failed to fetch subjects: $e');
      throw Exception('Failed to fetch subjects: $e');
    }
  }

  /// Get all unique tags from templates
  Future<List<String>> getAllTags() async {
    try {
      Logger.info('Fetching all unique tags');

      final snapshot = await _firestore
          .collection(_collectionName)
          .where('isArchived', isEqualTo: false)
          .get();

      final tags = <String>{};
      for (final doc in snapshot.docs) {
        final templateTags = doc.data()['tags'] as List<dynamic>?;
        if (templateTags != null) {
          tags.addAll(templateTags.cast<String>());
        }
      }

      final sortedTags = tags.toList()..sort();
      Logger.info('Found ${sortedTags.length} unique tags');
      return sortedTags;
    } catch (e) {
      Logger.error('Failed to fetch tags: $e');
      throw Exception('Failed to fetch tags: $e');
    }
  }

  /// Batch delete multiple templates
  Future<void> batchDeleteTemplates(List<String> templateIds) async {
    try {
      Logger.info('Batch deleting ${templateIds.length} templates');

      final batch = _firestore.batch();

      for (final id in templateIds) {
        batch.delete(_firestore.collection(_collectionName).doc(id));
      }

      await batch.commit();

      Logger.info('Batch deleted ${templateIds.length} templates');
    } catch (e) {
      Logger.error('Failed to batch delete templates: $e');
      throw Exception('Failed to batch delete templates: $e');
    }
  }

  /// Batch archive multiple templates
  Future<void> batchArchiveTemplates(List<String> templateIds) async {
    try {
      Logger.info('Batch archiving ${templateIds.length} templates');

      final batch = _firestore.batch();

      for (final id in templateIds) {
        batch.update(_firestore.collection(_collectionName).doc(id), {
          'isArchived': true,
          'updatedAt': Timestamp.now(),
        });
      }

      await batch.commit();

      Logger.info('Batch archived ${templateIds.length} templates');
    } catch (e) {
      Logger.error('Failed to batch archive templates: $e');
      throw Exception('Failed to batch archive templates: $e');
    }
  }
}
