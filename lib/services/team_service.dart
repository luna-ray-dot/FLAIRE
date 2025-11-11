import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/battle_team.dart';
import '../utils/logger.dart';

/// Service for managing battle teams
class TeamService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Collection references
  CollectionReference get _teamsCollection => _firestore.collection('teams');
  CollectionReference get _invitationsCollection =>
      _firestore.collection('teamInvitations');

  // ============================================================================
  // TEAM MANAGEMENT
  // ============================================================================

  /// Create a new team
  Future<BattleTeam> createTeam({
    required String teamName,
    required String captainId,
    required String captainUsername,
    required int teamSize,
    String? teamIcon,
    TeamType type = TeamType.casual,
    bool isPermanent = false, // NEW: Permanent team flag
    String? teamDescription, // NEW: Team description
  }) async {
    try {
      // Validate team size
      if (teamSize < 2 || teamSize > 4) {
        throw Exception('Team size must be between 2 and 4');
      }

      // Create captain as first member
      final captain = TeamMember(
        userId: captainId,
        username: captainUsername,
        role: TeamRole.captain,
        joinedAt: DateTime.now(),
        isReady: false,
      );

      // Create team document
      final teamDoc = await _teamsCollection.add({
        'teamName': teamName,
        'teamIcon': teamIcon,
        'members': [captain.toMap()],
        'memberIds': [captainId],
        'captainId': captainId,
        'createdAt': FieldValue.serverTimestamp(),
        'type': type.name,
        'status': TeamStatus.forming.name,
        'teamSize': teamSize,
        'isPermanent': isPermanent,
        'teamDescription': teamDescription,
        'teamSettings': {}, // Empty settings initially
        'lastActiveAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Team created: ${teamDoc.id} (permanent: $isPermanent)');

      // Fetch and return the created team
      final snapshot = await teamDoc.get();
      return BattleTeam.fromFirestore(snapshot);
    } catch (e) {
      Logger.error('Error creating team: $e');
      rethrow;
    }
  }

  /// Get team by ID
  Future<BattleTeam?> getTeam(String teamId) async {
    try {
      final doc = await _teamsCollection.doc(teamId).get();
      if (!doc.exists) return null;
      return BattleTeam.fromFirestore(doc);
    } catch (e) {
      Logger.error('Error getting team: $e');
      return null;
    }
  }

  /// Watch team changes in real-time
  Stream<BattleTeam?> watchTeam(String teamId) {
    return _teamsCollection.doc(teamId).snapshots().map((snapshot) {
      if (!snapshot.exists) return null;
      return BattleTeam.fromFirestore(snapshot);
    });
  }

  /// Get all teams for a user
  Future<List<BattleTeam>> getUserTeams(String userId) async {
    try {
      final snapshot = await _teamsCollection
          .where('memberIds', arrayContains: userId)
          .where('status', whereIn: [
            TeamStatus.forming.name,
            TeamStatus.ready.name,
            TeamStatus.inQueue.name,
            TeamStatus.inBattle.name,
          ])
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs.map((doc) => BattleTeam.fromFirestore(doc)).toList();
    } catch (e) {
      Logger.error('Error getting user teams: $e');
      return [];
    }
  }

  /// Join a team (from invitation or auto-match)
  Future<void> joinTeam({
    required String teamId,
    required String userId,
    required String username,
    String? avatarUrl,
  }) async {
    try {
      final team = await getTeam(teamId);
      if (team == null) {
        throw Exception('Team not found');
      }

      // Check if team is full
      if (team.isFull) {
        throw Exception('Team is full');
      }

      // Check if user already in team
      if (team.isMember(userId)) {
        throw Exception('User already in team');
      }

      // Check if team is in valid state to join
      if (team.status != TeamStatus.forming) {
        throw Exception('Team is not accepting new members');
      }

      // Create new member
      final newMember = TeamMember(
        userId: userId,
        username: username,
        avatarUrl: avatarUrl,
        role: TeamRole.member,
        joinedAt: DateTime.now(),
        isReady: false,
      );

      // Update team with new member
      await _teamsCollection.doc(teamId).update({
        'members': FieldValue.arrayUnion([newMember.toMap()]),
        'memberIds': FieldValue.arrayUnion([userId]),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('User $userId joined team $teamId');
    } catch (e) {
      Logger.error('Error joining team: $e');
      rethrow;
    }
  }

  /// Leave a team
  Future<void> leaveTeam({
    required String teamId,
    required String userId,
  }) async {
    try {
      final team = await getTeam(teamId);
      if (team == null) {
        throw Exception('Team not found');
      }

      // Check if user is in team
      if (!team.isMember(userId)) {
        throw Exception('User not in team');
      }

      // If captain is leaving, handle captain transfer or disband
      if (team.isCaptain(userId)) {
        if (team.members.length == 1) {
          // Last member, disband team
          await disbandTeam(teamId, userId);
          return;
        } else {
          // Transfer captain to next member
          final newCaptain = team.members.firstWhere((m) => m.userId != userId);
          await _transferCaptain(teamId, newCaptain.userId);
        }
      }

      // Remove member from team
      final memberToRemove = team.members.firstWhere((m) => m.userId == userId);
      await _teamsCollection.doc(teamId).update({
        'members': FieldValue.arrayRemove([memberToRemove.toMap()]),
        'memberIds': FieldValue.arrayRemove([userId]),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('User $userId left team $teamId');
    } catch (e) {
      Logger.error('Error leaving team: $e');
      rethrow;
    }
  }

  /// Disband a team (captain only)
  Future<void> disbandTeam(String teamId, String userId) async {
    try {
      final team = await getTeam(teamId);
      if (team == null) {
        throw Exception('Team not found');
      }

      // Check if user is captain
      if (!team.isCaptain(userId)) {
        throw Exception('Only captain can disband team');
      }

      // Update team status to disbanded
      await _teamsCollection.doc(teamId).update({
        'status': TeamStatus.disbanded.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Team $teamId disbanded by captain $userId');
    } catch (e) {
      Logger.error('Error disbanding team: $e');
      rethrow;
    }
  }

  /// Transfer captain role to another member
  Future<void> _transferCaptain(String teamId, String newCaptainId) async {
    try {
      final team = await getTeam(teamId);
      if (team == null) {
        throw Exception('Team not found');
      }

      // Update members list with new roles
      final updatedMembers = team.members.map((member) {
        if (member.userId == newCaptainId) {
          return member.copyWith(role: TeamRole.captain);
        } else if (member.userId == team.captainId) {
          return member.copyWith(role: TeamRole.member);
        }
        return member;
      }).toList();

      await _teamsCollection.doc(teamId).update({
        'captainId': newCaptainId,
        'members': updatedMembers.map((m) => m.toMap()).toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Captain transferred to $newCaptainId in team $teamId');
    } catch (e) {
      Logger.error('Error transferring captain: $e');
      rethrow;
    }
  }

  // ============================================================================
  // READY CHECK
  // ============================================================================

  /// Set user's ready status
  Future<void> setReady({
    required String teamId,
    required String userId,
    required bool isReady,
  }) async {
    try {
      final team = await getTeam(teamId);
      if (team == null) {
        throw Exception('Team not found');
      }

      // Check if user is in team
      if (!team.isMember(userId)) {
        throw Exception('User not in team');
      }

      // Update member's ready status
      final updatedMembers = team.members.map((member) {
        if (member.userId == userId) {
          return member.copyWith(isReady: isReady);
        }
        return member;
      }).toList();

      await _teamsCollection.doc(teamId).update({
        'members': updatedMembers.map((m) => m.toMap()).toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('User $userId set ready=$isReady in team $teamId');
    } catch (e) {
      Logger.error('Error setting ready status: $e');
      rethrow;
    }
  }

  /// Update team status
  Future<void> updateTeamStatus(String teamId, TeamStatus status) async {
    try {
      await _teamsCollection.doc(teamId).update({
        'status': status.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Team $teamId status updated to ${status.name}');
    } catch (e) {
      Logger.error('Error updating team status: $e');
      rethrow;
    }
  }

  /// Update team name (captain only)
  Future<void> updateTeamName({
    required String teamId,
    required String userId,
    required String newName,
  }) async {
    try {
      final team = await getTeam(teamId);
      if (team == null) {
        throw Exception('Team not found');
      }

      // Check if user is captain
      if (!team.isCaptain(userId)) {
        throw Exception('Only captain can change team name');
      }

      await _teamsCollection.doc(teamId).update({
        'teamName': newName,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Team $teamId name updated to $newName');
    } catch (e) {
      Logger.error('Error updating team name: $e');
      rethrow;
    }
  }

  // ============================================================================
  // INVITATIONS
  // ============================================================================

  /// Send team invitation
  Future<void> sendInvitation({
    required String teamId,
    required String teamName,
    required String fromUserId,
    required String fromUsername,
    required String toUserId,
  }) async {
    try {
      // Check if team exists and has space
      final team = await getTeam(teamId);
      if (team == null) {
        throw Exception('Team not found');
      }

      if (team.isFull) {
        throw Exception('Team is full');
      }

      // Check if user already invited
      final existingInvites = await _invitationsCollection
          .where('teamId', isEqualTo: teamId)
          .where('toUserId', isEqualTo: toUserId)
          .where('status', isEqualTo: InvitationStatus.pending.name)
          .get();

      if (existingInvites.docs.isNotEmpty) {
        throw Exception('User already invited to this team');
      }

      // Create invitation (expires in 24 hours)
      await _invitationsCollection.add({
        'teamId': teamId,
        'teamName': teamName,
        'fromUserId': fromUserId,
        'fromUsername': fromUsername,
        'toUserId': toUserId,
        'sentAt': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(
          DateTime.now().add(const Duration(hours: 24)),
        ),
        'status': InvitationStatus.pending.name,
      });

      Logger.info(
          'Invitation sent from $fromUserId to $toUserId for team $teamId');
    } catch (e) {
      Logger.error('Error sending invitation: $e');
      rethrow;
    }
  }

  /// Get user's pending invitations
  Future<List<TeamInvitation>> getPendingInvitations(String userId) async {
    try {
      final snapshot = await _invitationsCollection
          .where('toUserId', isEqualTo: userId)
          .where('status', isEqualTo: InvitationStatus.pending.name)
          .orderBy('sentAt', descending: true)
          .get();

      final invitations = snapshot.docs
          .map((doc) => TeamInvitation.fromFirestore(doc))
          .where((inv) => !inv.isExpired)
          .toList();

      return invitations;
    } catch (e) {
      Logger.error('Error getting pending invitations: $e');
      return [];
    }
  }

  /// Accept team invitation
  Future<void> acceptInvitation(String invitationId, String userId,
      String username, String? avatarUrl) async {
    try {
      // Get invitation
      final invDoc = await _invitationsCollection.doc(invitationId).get();
      if (!invDoc.exists) {
        throw Exception('Invitation not found');
      }

      final invitation = TeamInvitation.fromFirestore(invDoc);

      // Check if expired
      if (invitation.isExpired) {
        throw Exception('Invitation expired');
      }

      // Join team
      await joinTeam(
        teamId: invitation.teamId,
        userId: userId,
        username: username,
        avatarUrl: avatarUrl,
      );

      // Update invitation status
      await _invitationsCollection.doc(invitationId).update({
        'status': InvitationStatus.accepted.name,
      });

      Logger.info('Invitation $invitationId accepted by $userId');
    } catch (e) {
      Logger.error('Error accepting invitation: $e');
      rethrow;
    }
  }

  /// Decline team invitation
  Future<void> declineInvitation(String invitationId) async {
    try {
      await _invitationsCollection.doc(invitationId).update({
        'status': InvitationStatus.declined.name,
      });

      Logger.info('Invitation $invitationId declined');
    } catch (e) {
      Logger.error('Error declining invitation: $e');
      rethrow;
    }
  }

  // ============================================================================
  // VALIDATION
  // ============================================================================

  /// Check if team is full
  bool isTeamFull(BattleTeam team) => team.isFull;

  /// Check if all members are ready
  bool areAllMembersReady(BattleTeam team) => team.allReady;

  /// Check if user is in team
  bool isUserInTeam(BattleTeam team, String userId) => team.isMember(userId);

  // ============================================================================
  // PERMANENT TEAM MANAGEMENT
  // ============================================================================

  /// Update team after battle completion (permanent teams stay active)
  Future<void> updateTeamAfterBattle({
    required String teamId,
    required bool won,
  }) async {
    try {
      final teamDoc = await _teamsCollection.doc(teamId).get();
      if (!teamDoc.exists) {
        throw Exception('Team not found');
      }

      final team = BattleTeam.fromFirestore(teamDoc);

      if (team.isPermanent) {
        // Permanent teams: Reset to ready status, keep team intact
        await _teamsCollection.doc(teamId).update({
          'status': TeamStatus.ready.name,
          'lastActiveAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        Logger.info('Permanent team $teamId reset to ready');
      } else {
        // Temporary teams: Disband after battle
        await disbandTeam(teamId, team.captainId);
        Logger.info('Temporary team $teamId disbanded after battle');
      }
    } catch (e) {
      Logger.error('Error updating team after battle: $e');
      rethrow;
    }
  }

  /// Update team settings (captain only)
  Future<void> updateTeamSettings({
    required String teamId,
    required String userId,
    required Map<String, dynamic> settings,
  }) async {
    try {
      final teamDoc = await _teamsCollection.doc(teamId).get();
      if (!teamDoc.exists) {
        throw Exception('Team not found');
      }

      final team = BattleTeam.fromFirestore(teamDoc);

      // Verify captain
      if (!team.isCaptain(userId)) {
        throw Exception('Only captain can update team settings');
      }

      await _teamsCollection.doc(teamId).update({
        'teamSettings': settings,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Team $teamId settings updated');
    } catch (e) {
      Logger.error('Error updating team settings: $e');
      rethrow;
    }
  }

  /// Update team description (captain only)
  Future<void> updateTeamDescription({
    required String teamId,
    required String userId,
    required String description,
  }) async {
    try {
      final teamDoc = await _teamsCollection.doc(teamId).get();
      if (!teamDoc.exists) {
        throw Exception('Team not found');
      }

      final team = BattleTeam.fromFirestore(teamDoc);

      // Verify captain
      if (!team.isCaptain(userId)) {
        throw Exception('Only captain can update team description');
      }

      await _teamsCollection.doc(teamId).update({
        'teamDescription': description,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Team $teamId description updated');
    } catch (e) {
      Logger.error('Error updating team description: $e');
      rethrow;
    }
  }

  /// Convert temporary team to permanent (captain only)
  Future<void> makeTeamPermanent({
    required String teamId,
    required String userId,
  }) async {
    try {
      final teamDoc = await _teamsCollection.doc(teamId).get();
      if (!teamDoc.exists) {
        throw Exception('Team not found');
      }

      final team = BattleTeam.fromFirestore(teamDoc);

      // Verify captain
      if (!team.isCaptain(userId)) {
        throw Exception('Only captain can make team permanent');
      }

      if (team.isPermanent) {
        throw Exception('Team is already permanent');
      }

      await _teamsCollection.doc(teamId).update({
        'isPermanent': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Team $teamId converted to permanent');
    } catch (e) {
      Logger.error('Error making team permanent: $e');
      rethrow;
    }
  }

  /// Dissolve permanent team (captain only, requires confirmation)
  Future<void> dissolvePermanentTeam({
    required String teamId,
    required String userId,
  }) async {
    try {
      final teamDoc = await _teamsCollection.doc(teamId).get();
      if (!teamDoc.exists) {
        throw Exception('Team not found');
      }

      final team = BattleTeam.fromFirestore(teamDoc);

      // Verify captain
      if (!team.isCaptain(userId)) {
        throw Exception('Only captain can dissolve team');
      }

      if (!team.isPermanent) {
        throw Exception('Only permanent teams can be dissolved');
      }

      // Disband the permanent team
      await disbandTeam(teamId, userId);

      Logger.info('Permanent team $teamId dissolved by captain');
    } catch (e) {
      Logger.error('Error dissolving permanent team: $e');
      rethrow;
    }
  }

  /// Get user's permanent teams
  Future<List<BattleTeam>> getUserPermanentTeams(String userId) async {
    try {
      final snapshot = await _teamsCollection
          .where('memberIds', arrayContains: userId)
          .where('isPermanent', isEqualTo: true)
          .where('status',
              whereIn: [TeamStatus.forming.name, TeamStatus.ready.name]).get();

      return snapshot.docs.map((doc) => BattleTeam.fromFirestore(doc)).toList();
    } catch (e) {
      Logger.error('Error getting user permanent teams: $e');
      return [];
    }
  }
}
