import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/group_resource_folder.dart';
import '../utils/logger.dart';

/// Service for managing group resource folders and organization
class GroupResourceOrganizationService {
  final FirebaseFirestore _firestore;

  GroupResourceOrganizationService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  // ============================================================================
  // FOLDER MANAGEMENT
  // ============================================================================

  /// Create a new folder
  Future<GroupResourceFolder> createFolder({
    required String groupId,
    required String userId,
    required String name,
    String? description,
    String? parentFolderId,
    String? icon,
    String? color,
  }) async {
    try {
      // Validate folder name
      if (name.trim().isEmpty) {
        throw ArgumentError('Folder name cannot be empty');
      }

      // Check if user has permission to create folders
      final canCreate =
          await _checkPermission(groupId, userId, 'manageFolders');
      if (!canCreate) {
        throw Exception('User does not have permission to create folders');
      }

      // Check if parent folder exists (if specified)
      if (parentFolderId != null) {
        final parentExists = await _folderExists(groupId, parentFolderId);
        if (!parentExists) {
          throw Exception('Parent folder not found');
        }
      }

      // Create folder document
      final folderRef = _firestore
          .collection('groups')
          .doc(groupId)
          .collection('resource_folders')
          .doc();

      final folder = GroupResourceFolder(
        id: folderRef.id,
        groupId: groupId,
        name: name.trim(),
        description: description?.trim(),
        parentFolderId: parentFolderId,
        createdBy: userId,
        createdAt: DateTime.now(),
        icon: icon ?? '📁', // Default icon
        color: color ?? '#5C6BC0', // Default indigo color
      );

      await folderRef.set(folder.toFirestore());

      // Update parent folder's subfolder count if applicable
      if (parentFolderId != null) {
        await _incrementSubfolderCount(groupId, parentFolderId, 1);
      }

      Logger.info(
          'Created folder "${folder.name}" in group $groupId by user $userId');

      return folder;
    } catch (e) {
      Logger.error('Error creating folder: $e');
      rethrow;
    }
  }

  /// Get folder by ID
  Future<GroupResourceFolder?> getFolder(
    String groupId,
    String folderId,
  ) async {
    try {
      final doc = await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('resource_folders')
          .doc(folderId)
          .get();

      if (!doc.exists) {
        return null;
      }

      return GroupResourceFolder.fromFirestore(doc);
    } catch (e) {
      Logger.error('Error getting folder: $e');
      return null;
    }
  }

  /// Get all folders in a group (root level only)
  Future<List<GroupResourceFolder>> getRootFolders(String groupId) async {
    try {
      final snapshot = await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('resource_folders')
          .where('parentFolderId', isNull: true)
          .orderBy('sortOrder')
          .orderBy('name')
          .get();

      return snapshot.docs
          .map((doc) => GroupResourceFolder.fromFirestore(doc))
          .toList();
    } catch (e) {
      Logger.error('Error getting root folders: $e');
      return [];
    }
  }

  /// Get subfolders of a specific folder
  Future<List<GroupResourceFolder>> getSubfolders(
    String groupId,
    String parentFolderId,
  ) async {
    try {
      final snapshot = await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('resource_folders')
          .where('parentFolderId', isEqualTo: parentFolderId)
          .orderBy('sortOrder')
          .orderBy('name')
          .get();

      return snapshot.docs
          .map((doc) => GroupResourceFolder.fromFirestore(doc))
          .toList();
    } catch (e) {
      Logger.error('Error getting subfolders: $e');
      return [];
    }
  }

  /// Get all folders in a group (including subfolders)
  Future<List<GroupResourceFolder>> getFoldersInGroup(String groupId) async {
    try {
      final snapshot = await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('resource_folders')
          .orderBy('name')
          .get();

      return snapshot.docs
          .map((doc) => GroupResourceFolder.fromFirestore(doc))
          .toList();
    } catch (e) {
      Logger.error('Error getting all folders: $e');
      return [];
    }
  }

  /// Get folder breadcrumb path
  Future<List<GroupResourceFolder>> getFolderPath(
    String groupId,
    String folderId,
  ) async {
    try {
      final path = <GroupResourceFolder>[];
      String? currentId = folderId;

      while (currentId != null) {
        final folder = await getFolder(groupId, currentId);
        if (folder == null) break;

        path.insert(0, folder);
        currentId = folder.parentFolderId;
      }

      return path;
    } catch (e) {
      Logger.error('Error getting folder path: $e');
      return [];
    }
  }

  /// Update folder details
  Future<void> updateFolder({
    required String groupId,
    required String userId,
    required String folderId,
    String? name,
    String? description,
    String? icon,
  }) async {
    try {
      // Check permission
      final canUpdate =
          await _checkPermission(groupId, userId, 'manageFolders');
      if (!canUpdate) {
        throw Exception('User does not have permission to update folders');
      }

      final updates = <String, dynamic>{
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (name != null && name.trim().isNotEmpty) {
        updates['name'] = name.trim();
      }
      if (description != null) {
        updates['description'] = description.trim();
      }
      if (icon != null) {
        updates['icon'] = icon;
      }

      await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('resource_folders')
          .doc(folderId)
          .update(updates);

      Logger.info('Updated folder $folderId in group $groupId');
    } catch (e) {
      Logger.error('Error updating folder: $e');
      rethrow;
    }
  }

  /// Move folder to a different parent
  Future<void> moveFolder({
    required String groupId,
    required String userId,
    required String folderId,
    String? newParentId,
  }) async {
    try {
      // Check permission
      final canMove = await _checkPermission(groupId, userId, 'manageFolders');
      if (!canMove) {
        throw Exception('User does not have permission to move folders');
      }

      // Get current folder
      final folder = await getFolder(groupId, folderId);
      if (folder == null) {
        throw Exception('Folder not found');
      }

      // Prevent moving folder into itself or its descendants
      if (newParentId != null) {
        final isDescendant =
            await _isDescendant(groupId, newParentId, folderId);
        if (isDescendant || newParentId == folderId) {
          throw Exception('Cannot move folder into itself or its descendants');
        }
      }

      // Update counts for old and new parents
      if (folder.parentFolderId != null) {
        await _incrementSubfolderCount(groupId, folder.parentFolderId!, -1);
      }
      if (newParentId != null) {
        await _incrementSubfolderCount(groupId, newParentId, 1);
      }

      // Move folder
      await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('resource_folders')
          .doc(folderId)
          .update({
        'parentFolderId': newParentId,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Moved folder $folderId to parent $newParentId');
    } catch (e) {
      Logger.error('Error moving folder: $e');
      rethrow;
    }
  }

  /// Delete folder (and optionally its contents)
  Future<void> deleteFolder({
    required String groupId,
    required String userId,
    required String folderId,
    bool deleteContents = false,
  }) async {
    try {
      // Check permission
      final canDelete =
          await _checkPermission(groupId, userId, 'manageFolders');
      if (!canDelete) {
        throw Exception('User does not have permission to delete folders');
      }

      final folder = await getFolder(groupId, folderId);
      if (folder == null) {
        throw Exception('Folder not found');
      }

      if (deleteContents) {
        // Delete all resources in folder
        await _deleteResourcesInFolder(groupId, folderId);

        // Recursively delete subfolders
        final subfolders = await getSubfolders(groupId, folderId);
        for (final subfolder in subfolders) {
          await deleteFolder(
            groupId: groupId,
            userId: userId,
            folderId: subfolder.id,
            deleteContents: true,
          );
        }
      } else {
        // Move contents to parent folder
        await _moveContentsToParent(groupId, folderId, folder.parentFolderId);
      }

      // Update parent's subfolder count
      if (folder.parentFolderId != null) {
        await _incrementSubfolderCount(groupId, folder.parentFolderId!, -1);
      }

      // Delete folder
      await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('resource_folders')
          .doc(folderId)
          .delete();

      Logger.info('Deleted folder $folderId from group $groupId');
    } catch (e) {
      Logger.error('Error deleting folder: $e');
      rethrow;
    }
  }

  // ============================================================================
  // RESOURCE ORGANIZATION
  // ============================================================================

  /// Move resource to a folder
  Future<void> moveResourceToFolder({
    required String groupId,
    required String userId,
    required String resourceId,
    String? folderId,
  }) async {
    try {
      // Check permission
      final canOrganize =
          await _checkPermission(groupId, userId, 'uploadMaterials');
      if (!canOrganize) {
        throw Exception('User does not have permission to organize resources');
      }

      // Get current resource
      final resourceDoc = await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('materials')
          .doc(resourceId)
          .get();

      if (!resourceDoc.exists) {
        throw Exception('Resource not found');
      }

      final currentFolderId = resourceDoc.data()?['folderId'] as String?;

      // Update folder counts
      if (currentFolderId != null) {
        await _incrementResourceCount(groupId, currentFolderId, -1);
      }
      if (folderId != null) {
        await _incrementResourceCount(groupId, folderId, 1);
      }

      // Move resource
      await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('materials')
          .doc(resourceId)
          .update({
        'folderId': folderId,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Moved resource $resourceId to folder $folderId');
    } catch (e) {
      Logger.error('Error moving resource to folder: $e');
      rethrow;
    }
  }

  /// Get resources in a specific folder
  Future<List<Map<String, dynamic>>> getResourcesInFolder(
    String groupId,
    String? folderId, {
    int limit = 50,
  }) async {
    try {
      Query query =
          _firestore.collection('groups').doc(groupId).collection('materials');

      if (folderId == null) {
        // Root level (no folder)
        query = query.where('folderId', isNull: true);
      } else {
        query = query.where('folderId', isEqualTo: folderId);
      }

      final snapshot = await query
          .orderBy('uploadedAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs.map((doc) {
        return {
          'id': doc.id,
          ...doc.data() as Map<String, dynamic>,
        };
      }).toList();
    } catch (e) {
      Logger.error('Error getting resources in folder: $e');
      return [];
    }
  }

  /// Search resources across all folders
  Future<List<Map<String, dynamic>>> searchResources(
    String groupId,
    String query, {
    String? folderId,
  }) async {
    try {
      Query firestoreQuery =
          _firestore.collection('groups').doc(groupId).collection('materials');

      if (folderId != null) {
        firestoreQuery = firestoreQuery.where('folderId', isEqualTo: folderId);
      }

      final snapshot = await firestoreQuery
          .orderBy('uploadedAt', descending: true)
          .limit(100)
          .get();

      final results = snapshot.docs.map((doc) {
        return {
          'id': doc.id,
          ...doc.data() as Map<String, dynamic>,
        };
      }).toList();

      // Filter by query (case-insensitive)
      final lowerQuery = query.toLowerCase();
      return results.where((resource) {
        final title = (resource['title'] as String?)?.toLowerCase() ?? '';
        final description =
            (resource['description'] as String?)?.toLowerCase() ?? '';
        return title.contains(lowerQuery) || description.contains(lowerQuery);
      }).toList();
    } catch (e) {
      Logger.error('Error searching resources: $e');
      return [];
    }
  }

  // ============================================================================
  // HELPER METHODS
  // ============================================================================

  /// Check if folder exists
  Future<bool> _folderExists(String groupId, String folderId) async {
    final doc = await _firestore
        .collection('groups')
        .doc(groupId)
        .collection('resource_folders')
        .doc(folderId)
        .get();
    return doc.exists;
  }

  /// Check if targetId is a descendant of folderId
  Future<bool> _isDescendant(
    String groupId,
    String targetId,
    String folderId,
  ) async {
    String? currentId = targetId;

    while (currentId != null) {
      if (currentId == folderId) return true;

      final folder = await getFolder(groupId, currentId);
      if (folder == null) break;

      currentId = folder.parentFolderId;
    }

    return false;
  }

  /// Increment/decrement subfolder count
  Future<void> _incrementSubfolderCount(
    String groupId,
    String folderId,
    int delta,
  ) async {
    await _firestore
        .collection('groups')
        .doc(groupId)
        .collection('resource_folders')
        .doc(folderId)
        .update({
      'subfolderCount': FieldValue.increment(delta),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Increment/decrement resource count
  Future<void> _incrementResourceCount(
    String groupId,
    String folderId,
    int delta,
  ) async {
    await _firestore
        .collection('groups')
        .doc(groupId)
        .collection('resource_folders')
        .doc(folderId)
        .update({
      'resourceCount': FieldValue.increment(delta),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Delete all resources in a folder
  Future<void> _deleteResourcesInFolder(String groupId, String folderId) async {
    final resources = await getResourcesInFolder(groupId, folderId, limit: 500);

    final batch = _firestore.batch();
    for (final resource in resources) {
      final docRef = _firestore
          .collection('groups')
          .doc(groupId)
          .collection('materials')
          .doc(resource['id'] as String);
      batch.delete(docRef);
    }

    await batch.commit();
  }

  /// Move folder contents to parent
  Future<void> _moveContentsToParent(
    String groupId,
    String folderId,
    String? newParentId,
  ) async {
    // Move resources
    final resources = await getResourcesInFolder(groupId, folderId, limit: 500);
    final batch = _firestore.batch();

    for (final resource in resources) {
      final docRef = _firestore
          .collection('groups')
          .doc(groupId)
          .collection('materials')
          .doc(resource['id'] as String);
      batch.update(docRef, {'folderId': newParentId});
    }

    await batch.commit();

    // Move subfolders
    final subfolders = await getSubfolders(groupId, folderId);
    for (final subfolder in subfolders) {
      await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('resource_folders')
          .doc(subfolder.id)
          .update({'parentFolderId': newParentId});
    }

    // Update parent counts
    if (newParentId != null) {
      await _incrementResourceCount(groupId, newParentId, resources.length);
      await _incrementSubfolderCount(groupId, newParentId, subfolders.length);
    }
  }

  /// Check user permission (simplified - should integrate with group service)
  Future<bool> _checkPermission(
    String groupId,
    String userId,
    String permission,
  ) async {
    try {
      final groupDoc = await _firestore.collection('groups').doc(groupId).get();

      if (!groupDoc.exists) return false;

      final data = groupDoc.data()!;
      final admins = List<String>.from(data['admins'] ?? []);
      final members = List<String>.from(data['members'] ?? []);

      // Admins can do everything
      if (admins.contains(userId)) return true;

      // Check if user is a member
      if (!members.contains(userId)) return false;

      // For now, allow all members to organize resources
      // In production, check specific permissions from GroupSettings
      return permission == 'uploadMaterials' || permission == 'manageFolders';
    } catch (e) {
      Logger.error('Error checking permission: $e');
      return false;
    }
  }
}
