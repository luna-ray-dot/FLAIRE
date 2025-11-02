import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Provider to manage Battle-related settings and state.
///
/// Currently implements minimal settings for battle invites used by
/// `BattleInvitesScreen`:
/// - getBattleInviteSettings(userId)
/// - updateBattleInviteSettings(userId, settings)
class BattleProvider extends ChangeNotifier {
  BattleProvider({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  static const Map<String, dynamic> _defaultInviteSettings = {
    'allowInvites': true,
    'allowFromFriends': true,
    'allowFromStrangers': false,
    'allowFromGroups': true,
    'notifyOnInvite': true,
    'autoAcceptFromFriends': false,
    'inviteFilter': 'All',
  };

  DocumentReference<Map<String, dynamic>> _settingsDoc(String userId) {
    return _db
        .collection('users')
        .doc(userId)
        .collection('settings')
        .doc('battleInvites');
  }

  /// Fetch battle invite settings for a user. If not set, returns defaults.
  Future<Map<String, dynamic>> getBattleInviteSettings(String userId) async {
    final doc = await _settingsDoc(userId).get();
    final data = doc.data() ?? const <String, dynamic>{};

    // Merge stored values over defaults to ensure all keys exist.
    return {
      ..._defaultInviteSettings,
      ...data,
    };
  }

  /// Update battle invite settings for a user (merge with existing).
  Future<void> updateBattleInviteSettings(
    String userId,
    Map<String, dynamic> settings,
  ) async {
    await _settingsDoc(userId).set(settings, SetOptions(merge: true));
    // Use PostFrameCallback to prevent setState during build
    SchedulerBinding.instance.addPostFrameCallback((_) {
      notifyListeners();
    });
  }
}
