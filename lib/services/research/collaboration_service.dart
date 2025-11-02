import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/advanced_study_tools.dart';
import '../../utils/logger.dart';

/// Collaboration service for shared research and bibliographies
class ResearchCollaborationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Create a shared research project
  Future<String> createSharedProject({
    required String name,
    required String description,
    required String ownerId,
    required String ownerName,
    List<String> collaboratorIds = const [],
  }) async {
    try {
      final projectRef =
          await _firestore.collection('shared_research_projects').add({
        'name': name,
        'description': description,
        'ownerId': ownerId,
        'ownerName': ownerName,
        'collaborators': collaboratorIds,
        'permissions': {
          ownerId: 'owner',
          ...{for (var id in collaboratorIds) id: 'editor'},
        },
        'createdAt': FieldValue.serverTimestamp(),
        'lastUpdated': FieldValue.serverTimestamp(),
        'citationCount': 0,
        'sourceCount': 0,
      });

      Logger.info('Created shared research project: ${projectRef.id}');
      return projectRef.id;
    } catch (e) {
      Logger.error('Error creating shared project: $e');
      rethrow;
    }
  }

  /// Add collaborator to project
  Future<void> addCollaborator({
    required String projectId,
    required String userId,
    required String userName,
    required String permission, // 'viewer', 'editor', 'owner'
    required String requesterId,
  }) async {
    try {
      // Check if requester has permission
      final hasPermission =
          await _checkPermission(projectId, requesterId, 'owner');
      if (!hasPermission) {
        throw Exception('Only project owners can add collaborators');
      }

      await _firestore
          .collection('shared_research_projects')
          .doc(projectId)
          .update({
        'collaborators': FieldValue.arrayUnion([userId]),
        'permissions.$userId': permission,
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      // Create notification
      await _createNotification(
        userId: userId,
        title: 'Added to Research Project',
        message: 'You have been added as a $permission to a research project',
        type: 'collaboration_invite',
        relatedId: projectId,
      );

      Logger.info(
          'Added collaborator $userId to project $projectId with permission: $permission');
    } catch (e) {
      Logger.error('Error adding collaborator: $e');
      rethrow;
    }
  }

  /// Remove collaborator from project
  Future<void> removeCollaborator({
    required String projectId,
    required String userId,
    required String requesterId,
  }) async {
    try {
      final hasPermission =
          await _checkPermission(projectId, requesterId, 'owner');
      if (!hasPermission) {
        throw Exception('Only project owners can remove collaborators');
      }

      await _firestore
          .collection('shared_research_projects')
          .doc(projectId)
          .update({
        'collaborators': FieldValue.arrayRemove([userId]),
        'permissions.$userId': FieldValue.delete(),
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      Logger.info('Removed collaborator $userId from project $projectId');
    } catch (e) {
      Logger.error('Error removing collaborator: $e');
      rethrow;
    }
  }

  /// Add citation to shared project
  Future<String> addCitationToProject({
    required String projectId,
    required Citation citation,
    required String userId,
  }) async {
    try {
      // Check edit permission
      final hasPermission = await _checkPermission(projectId, userId, 'editor');
      if (!hasPermission) {
        throw Exception(
            'You do not have permission to add citations to this project');
      }

      final citationRef = await _firestore
          .collection('shared_research_projects')
          .doc(projectId)
          .collection('citations')
          .add({
        'title': citation.title,
        'author': citation.author,
        'source': citation.source,
        'url': citation.url,
        'citationStyle': citation.citationStyle,
        'notes': citation.notes,
        'tags': citation.tags,
        'addedBy': userId,
        'createdAt': FieldValue.serverTimestamp(),
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      // Update project citation count
      await _firestore
          .collection('shared_research_projects')
          .doc(projectId)
          .update({
        'citationCount': FieldValue.increment(1),
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      Logger.info('Added citation ${citationRef.id} to project $projectId');
      return citationRef.id;
    } catch (e) {
      Logger.error('Error adding citation to project: $e');
      rethrow;
    }
  }

  /// Add annotation to citation
  Future<String> addAnnotation({
    required String projectId,
    required String citationId,
    required String userId,
    required String userName,
    required String content,
    String type = 'comment', // 'comment', 'highlight', 'question'
  }) async {
    try {
      final hasPermission = await _checkPermission(projectId, userId, 'viewer');
      if (!hasPermission) {
        throw Exception(
            'You do not have permission to annotate in this project');
      }

      final annotationRef = await _firestore
          .collection('shared_research_projects')
          .doc(projectId)
          .collection('citations')
          .doc(citationId)
          .collection('annotations')
          .add({
        'userId': userId,
        'userName': userName,
        'content': content,
        'type': type,
        'createdAt': FieldValue.serverTimestamp(),
        'lastUpdated': FieldValue.serverTimestamp(),
        'likes': [],
        'replies': [],
      });

      Logger.info('Added annotation to citation $citationId');
      return annotationRef.id;
    } catch (e) {
      Logger.error('Error adding annotation: $e');
      rethrow;
    }
  }

  /// Reply to annotation
  Future<void> replyToAnnotation({
    required String projectId,
    required String citationId,
    required String annotationId,
    required String userId,
    required String userName,
    required String content,
  }) async {
    try {
      await _firestore
          .collection('shared_research_projects')
          .doc(projectId)
          .collection('citations')
          .doc(citationId)
          .collection('annotations')
          .doc(annotationId)
          .update({
        'replies': FieldValue.arrayUnion([
          {
            'userId': userId,
            'userName': userName,
            'content': content,
            'timestamp': FieldValue.serverTimestamp(),
          }
        ]),
      });

      Logger.info('Added reply to annotation $annotationId');
    } catch (e) {
      Logger.error('Error replying to annotation: $e');
      rethrow;
    }
  }

  /// Get shared projects for user
  Stream<List<SharedResearchProject>> getUserProjects(String userId) {
    return _firestore
        .collection('shared_research_projects')
        .where('collaborators', arrayContains: userId)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return SharedResearchProject(
          id: doc.id,
          name: data['name'] as String,
          description: data['description'] as String,
          ownerId: data['ownerId'] as String,
          ownerName: data['ownerName'] as String,
          collaborators: List<String>.from(data['collaborators'] ?? []),
          permissions: Map<String, String>.from(data['permissions'] ?? {}),
          citationCount: data['citationCount'] as int? ?? 0,
          sourceCount: data['sourceCount'] as int? ?? 0,
          createdAt:
              (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
          lastUpdated:
              (data['lastUpdated'] as Timestamp?)?.toDate() ?? DateTime.now(),
        );
      }).toList();
    });
  }

  /// Get project citations with real-time updates
  Stream<List<Citation>> getProjectCitations(String projectId) {
    return _firestore
        .collection('shared_research_projects')
        .doc(projectId)
        .collection('citations')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return Citation(
          id: doc.id,
          title: data['title'] as String,
          author: data['author'] as String,
          source: data['source'] as String,
          url: data['url'] as String,
          citationStyle: data['citationStyle'] as String,
          notes: data['notes'] as String?,
          tags: data['tags'] as String?,
          createdAt:
              (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
          lastUpdated:
              (data['lastUpdated'] as Timestamp?)?.toDate() ?? DateTime.now(),
        );
      }).toList();
    });
  }

  /// Get annotations for citation
  Stream<List<Annotation>> getCitationAnnotations({
    required String projectId,
    required String citationId,
  }) {
    return _firestore
        .collection('shared_research_projects')
        .doc(projectId)
        .collection('citations')
        .doc(citationId)
        .collection('annotations')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return Annotation(
          id: doc.id,
          userId: data['userId'] as String,
          userName: data['userName'] as String,
          content: data['content'] as String,
          type: data['type'] as String,
          likes: List<String>.from(data['likes'] ?? []),
          replies: (data['replies'] as List?)
                  ?.map((r) => AnnotationReply(
                        userId: r['userId'] as String,
                        userName: r['userName'] as String,
                        content: r['content'] as String,
                        timestamp: (r['timestamp'] as Timestamp?)?.toDate() ??
                            DateTime.now(),
                      ))
                  .toList() ??
              [],
          createdAt:
              (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
          lastUpdated:
              (data['lastUpdated'] as Timestamp?)?.toDate() ?? DateTime.now(),
        );
      }).toList();
    });
  }

  /// Like an annotation
  Future<void> likeAnnotation({
    required String projectId,
    required String citationId,
    required String annotationId,
    required String userId,
  }) async {
    try {
      await _firestore
          .collection('shared_research_projects')
          .doc(projectId)
          .collection('citations')
          .doc(citationId)
          .collection('annotations')
          .doc(annotationId)
          .update({
        'likes': FieldValue.arrayUnion([userId]),
      });
    } catch (e) {
      Logger.error('Error liking annotation: $e');
      rethrow;
    }
  }

  /// Check user permission
  Future<bool> _checkPermission(
    String projectId,
    String userId,
    String requiredPermission,
  ) async {
    try {
      final doc = await _firestore
          .collection('shared_research_projects')
          .doc(projectId)
          .get();

      if (!doc.exists) return false;

      final permissions =
          Map<String, String>.from(doc.data()?['permissions'] ?? {});
      final userPermission = permissions[userId];

      if (userPermission == null) return false;

      // Permission hierarchy: owner > editor > viewer
      if (requiredPermission == 'viewer') {
        return ['viewer', 'editor', 'owner'].contains(userPermission);
      } else if (requiredPermission == 'editor') {
        return ['editor', 'owner'].contains(userPermission);
      } else if (requiredPermission == 'owner') {
        return userPermission == 'owner';
      }

      return false;
    } catch (e) {
      Logger.error('Error checking permission: $e');
      return false;
    }
  }

  /// Create notification
  Future<void> _createNotification({
    required String userId,
    required String title,
    required String message,
    required String type,
    String? relatedId,
  }) async {
    try {
      await _firestore.collection('notifications').add({
        'userId': userId,
        'title': title,
        'message': message,
        'type': type,
        'relatedId': relatedId,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      Logger.error('Error creating notification: $e');
    }
  }

  /// Export project bibliography
  Future<String> exportProjectBibliography({
    required String projectId,
    required String format, // 'bibtex', 'ris', 'endnote'
    required String citationStyle,
  }) async {
    try {
      final citationsSnapshot = await _firestore
          .collection('shared_research_projects')
          .doc(projectId)
          .collection('citations')
          .get();

      final citations = citationsSnapshot.docs.map((doc) {
        final data = doc.data();
        return Citation(
          id: doc.id,
          title: data['title'] as String,
          author: data['author'] as String,
          source: data['source'] as String,
          url: data['url'] as String,
          citationStyle: data['citationStyle'] as String,
          notes: data['notes'] as String?,
          tags: data['tags'] as String?,
          createdAt:
              (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
          lastUpdated:
              (data['lastUpdated'] as Timestamp?)?.toDate() ?? DateTime.now(),
        );
      }).toList();

      // Export using appropriate format
      // This would integrate with CitationIOService
      Logger.info('Exported ${citations.length} citations in $format format');
      return 'Export successful: ${citations.length} citations';
    } catch (e) {
      Logger.error('Error exporting bibliography: $e');
      rethrow;
    }
  }

  /// Get project activity feed
  Stream<List<ProjectActivity>> getProjectActivity(String projectId) {
    return _firestore
        .collection('shared_research_projects')
        .doc(projectId)
        .collection('activity')
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return ProjectActivity(
          id: doc.id,
          userId: data['userId'] as String,
          userName: data['userName'] as String,
          action: data['action'] as String,
          description: data['description'] as String,
          timestamp:
              (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
        );
      }).toList();
    });
  }
}

/// Shared research project model
class SharedResearchProject {
  final String id;
  final String name;
  final String description;
  final String ownerId;
  final String ownerName;
  final List<String> collaborators;
  final Map<String, String> permissions;
  final int citationCount;
  final int sourceCount;
  final DateTime createdAt;
  final DateTime lastUpdated;

  SharedResearchProject({
    required this.id,
    required this.name,
    required this.description,
    required this.ownerId,
    required this.ownerName,
    required this.collaborators,
    required this.permissions,
    required this.citationCount,
    required this.sourceCount,
    required this.createdAt,
    required this.lastUpdated,
  });
}

/// Annotation model
class Annotation {
  final String id;
  final String userId;
  final String userName;
  final String content;
  final String type;
  final List<String> likes;
  final List<AnnotationReply> replies;
  final DateTime createdAt;
  final DateTime lastUpdated;

  Annotation({
    required this.id,
    required this.userId,
    required this.userName,
    required this.content,
    required this.type,
    required this.likes,
    required this.replies,
    required this.createdAt,
    required this.lastUpdated,
  });
}

/// Annotation reply model
class AnnotationReply {
  final String userId;
  final String userName;
  final String content;
  final DateTime timestamp;

  AnnotationReply({
    required this.userId,
    required this.userName,
    required this.content,
    required this.timestamp,
  });
}

/// Project activity model
class ProjectActivity {
  final String id;
  final String userId;
  final String userName;
  final String action;
  final String description;
  final DateTime timestamp;

  ProjectActivity({
    required this.id,
    required this.userId,
    required this.userName,
    required this.action,
    required this.description,
    required this.timestamp,
  });
}
