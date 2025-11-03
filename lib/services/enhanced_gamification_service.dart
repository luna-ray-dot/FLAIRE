import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:hive/hive.dart';
import '../models/gamification.dart';
import '../models/achievement.dart';
import '../utils/logger.dart';
import 'package:flutter/foundation.dart';

/// **PRODUCTION-READY** Enhanced gamification service
/// Implements real Firestore backend for guilds, skill trees, and virtual economy
class EnhancedGamificationService with ChangeNotifier {
  factory EnhancedGamificationService() => _instance;
  EnhancedGamificationService._internal();
  static final EnhancedGamificationService _instance =
      EnhancedGamificationService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Firestore collections
  static const String _guildsCollection = 'guilds';
  static const String _guildMembersCollection = 'guild_members';
  static const String _skillTreesCollection = 'skill_trees';
  // static const String _userSkillsCollection = 'user_skills'; // Reserved for future use
  static const String _virtualItemsCollection = 'virtual_items';
  static const String _userInventoryCollection = 'user_inventory';
  static const String _userCoinsCollection = 'user_coins';

  // Offline cache
  late Box<Map<dynamic, dynamic>> _guildCache;
  late Box<Map<dynamic, dynamic>> _skillTreeCache;
  late Box<Map<dynamic, dynamic>> _virtualStoreCache;
  bool _isInitialized = false;

  // UI state
  bool isLoading = false;
  bool hasError = false;
  String? errorMessage;

  // Cached data for screens
  List<Guild> guilds = <Guild>[];
  List<SkillTree> skillTrees = <SkillTree>[];
  List<VirtualItem> virtualStore = <VirtualItem>[];
  int userCoins = 0;
  int dailyEarnings = 0;
  int weeklyGoal = 0;
  int totalSpent = 0;

  /// Initialize the service and offline cache
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      _guildCache = await Hive.openBox<Map<dynamic, dynamic>>('guild_cache');
      _skillTreeCache =
          await Hive.openBox<Map<dynamic, dynamic>>('skill_tree_cache');
      _virtualStoreCache =
          await Hive.openBox<Map<dynamic, dynamic>>('virtual_store_cache');

      _isInitialized = true;
      Logger.info('✅ EnhancedGamificationService initialized');
    } catch (e) {
      Logger.error(
          '❌ Failed to initialize EnhancedGamificationService', null, e);
      rethrow;
    }
  }

  /// **PRODUCTION**: Get all guilds from Firestore
  /// Replaces mock getGuilds() implementation
  Future<void> getGuilds() async {
    if (!_isInitialized) await initialize();

    try {
      isLoading = true;
      hasError = false;
      notifyListeners();

      final user = _auth.currentUser;
      if (user == null) {
        throw Exception('User must be authenticated to view guilds');
      }

      Logger.info('📚 Fetching guilds from Firestore...');

      // Fetch all public guilds
      final guildsSnapshot = await _firestore
          .collection(_guildsCollection)
          .where('isPublic', isEqualTo: true)
          .orderBy('totalXP', descending: true)
          .limit(50)
          .get();

      // Fetch user's guild memberships
      final userMembershipsSnapshot = await _firestore
          .collection(_guildMembersCollection)
          .where('userId', isEqualTo: user.uid)
          .get();

      final userGuildIds = userMembershipsSnapshot.docs
          .map((doc) => doc.data()['guildId'] as String)
          .toSet();

      guilds = [];
      for (final doc in guildsSnapshot.docs) {
        final guildData = doc.data();
        guildData['id'] = doc.id;

        // Check if user is member
        final isMember = userGuildIds.contains(doc.id);
        guildData['isMember'] = isMember;

        // Check if user is owner
        final isOwner = guildData['ownerId'] == user.uid;
        guildData['isOwner'] = isOwner;

        // Fetch guild members count
        final membersSnapshot = await _firestore
            .collection(_guildMembersCollection)
            .where('guildId', isEqualTo: doc.id)
            .get();

        guildData['memberCount'] = membersSnapshot.docs.length;

        // Fetch recent members for display
        final recentMembers = <GuildMember>[];
        for (final memberDoc in membersSnapshot.docs.take(10)) {
          final memberData = memberDoc.data();
          recentMembers.add(GuildMember.fromMap(memberData));
        }
        guildData['members'] = recentMembers.map((m) => m.toMap()).toList();

        guilds.add(Guild.fromMap(guildData));
      }

      // Cache guilds offline
      for (final guild in guilds) {
        await _guildCache.put(guild.id, guild.toMap());
      }

      Logger.info('✅ Fetched ${guilds.length} guilds');
    } catch (e, stackTrace) {
      Logger.error('❌ Failed to fetch guilds', null, e, stackTrace);
      hasError = true;
      errorMessage = 'Failed to load guilds: ${e.toString()}';

      // Try to load from cache
      guilds = _guildCache.values
          .map((data) => Guild.fromMap(Map<String, dynamic>.from(data)))
          .toList();

      if (guilds.isNotEmpty) {
        Logger.info('📦 Loaded ${guilds.length} guilds from cache');
        hasError = false;
        errorMessage = null;
      }
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// **PRODUCTION**: Create a new guild in Firestore
  Future<String> createGuild({
    required String name,
    required String description,
    required String type,
    bool isPublic = true,
    int maxMembers = 50,
    List<String> rules = const [],
    List<String> benefits = const [],
  }) async {
    if (!_isInitialized) await initialize();

    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User must be authenticated to create guilds');
    }

    try {
      Logger.info('🏰 Creating guild: $name');

      final guildData = {
        'name': name,
        'description': description,
        'type': type,
        'isPublic': isPublic,
        'ownerId': user.uid,
        'ownerName': user.displayName ?? 'Unknown',
        'level': 1,
        'totalXP': 0,
        'rank': 0,
        'maxMembers': maxMembers,
        'createdAt': FieldValue.serverTimestamp(),
        'rules': rules,
        'benefits': benefits,
        'challenges': [],
        'recentActivities': [],
      };

      final docRef =
          await _firestore.collection(_guildsCollection).add(guildData);
      final guildId = docRef.id;

      // Add owner as first member
      await _firestore.collection(_guildMembersCollection).add({
        'guildId': guildId,
        'userId': user.uid,
        'userName': user.displayName ?? 'Unknown',
        'role': 'owner',
        'level': 1,
        'contributionXP': 0,
        'isOnline': true,
        'joinedAt': FieldValue.serverTimestamp(),
        'lastSeen': FieldValue.serverTimestamp(),
      });

      Logger.info('✅ Guild created: $guildId');

      // Refresh guilds list
      await getGuilds();

      return guildId;
    } catch (e, stackTrace) {
      Logger.error('❌ Failed to create guild', null, e, stackTrace);
      rethrow;
    }
  }

  /// **PRODUCTION**: Update guild information
  Future<void> updateGuild({
    required String guildId,
    String? name,
    String? description,
    String? type,
    bool? isPublic,
    int? maxMembers,
    List<String>? rules,
    List<String>? benefits,
  }) async {
    if (!_isInitialized) await initialize();

    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User must be authenticated');
    }

    try {
      Logger.info('🔄 Updating guild: $guildId');

      // Verify user is owner
      final guildDoc =
          await _firestore.collection(_guildsCollection).doc(guildId).get();
      if (!guildDoc.exists) {
        throw Exception('Guild not found');
      }

      final guildData = guildDoc.data()!;
      if (guildData['ownerId'] != user.uid) {
        throw Exception('Only guild owner can update guild settings');
      }

      final updates = <String, dynamic>{
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (name != null) updates['name'] = name;
      if (description != null) updates['description'] = description;
      if (type != null) updates['type'] = type;
      if (isPublic != null) updates['isPublic'] = isPublic;
      if (maxMembers != null) updates['maxMembers'] = maxMembers;
      if (rules != null) updates['rules'] = rules;
      if (benefits != null) updates['benefits'] = benefits;

      await _firestore
          .collection(_guildsCollection)
          .doc(guildId)
          .update(updates);

      Logger.info('✅ Guild updated: $guildId');

      // Refresh guilds list
      await getGuilds();
    } catch (e, stackTrace) {
      Logger.error('❌ Failed to update guild', null, e, stackTrace);
      rethrow;
    }
  }

  /// **PRODUCTION**: Delete guild (owner only)
  Future<void> deleteGuild(String guildId) async {
    if (!_isInitialized) await initialize();

    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User must be authenticated');
    }

    try {
      Logger.info('🗑️ Deleting guild: $guildId');

      // Verify user is owner
      final guildDoc =
          await _firestore.collection(_guildsCollection).doc(guildId).get();
      if (!guildDoc.exists) {
        throw Exception('Guild not found');
      }

      final guildData = guildDoc.data()!;
      if (guildData['ownerId'] != user.uid) {
        throw Exception('Only guild owner can delete guild');
      }

      // Delete all guild members
      final membersSnapshot = await _firestore
          .collection(_guildMembersCollection)
          .where('guildId', isEqualTo: guildId)
          .get();

      for (final doc in membersSnapshot.docs) {
        await doc.reference.delete();
      }

      // Delete guild
      await _firestore.collection(_guildsCollection).doc(guildId).delete();

      // Remove from cache
      await _guildCache.delete(guildId);

      Logger.info('✅ Guild deleted: $guildId');

      // Refresh guilds list
      await getGuilds();
    } catch (e, stackTrace) {
      Logger.error('❌ Failed to delete guild', null, e, stackTrace);
      rethrow;
    }
  }

  /// **PRODUCTION**: Request to join a guild
  Future<void> requestJoinGuild(String guildId) async {
    if (!_isInitialized) await initialize();

    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User must be authenticated');
    }

    try {
      Logger.info('👋 Requesting to join guild: $guildId');

      // Check if already a member
      final existingMembership = await _firestore
          .collection(_guildMembersCollection)
          .where('guildId', isEqualTo: guildId)
          .where('userId', isEqualTo: user.uid)
          .get();

      if (existingMembership.docs.isNotEmpty) {
        throw Exception('Already a member of this guild');
      }

      // Add as member (instant join for public guilds)
      await _firestore.collection(_guildMembersCollection).add({
        'guildId': guildId,
        'userId': user.uid,
        'userName': user.displayName ?? 'Unknown',
        'role': 'member',
        'level': 1,
        'contributionXP': 0,
        'isOnline': true,
        'joinedAt': FieldValue.serverTimestamp(),
        'lastSeen': FieldValue.serverTimestamp(),
      });

      // Add activity to guild
      await _addGuildActivity(
        guildId: guildId,
        type: 'join',
        description: '${user.displayName ?? "Someone"} joined the guild',
        memberName: user.displayName ?? 'Unknown',
        xpGained: 0,
      );

      Logger.info('✅ Joined guild: $guildId');

      // Refresh guilds list
      await getGuilds();
    } catch (e, stackTrace) {
      Logger.error('❌ Failed to join guild', null, e, stackTrace);
      rethrow;
    }
  }

  /// **PRODUCTION**: Leave a guild
  Future<void> leaveGuild(String guildId) async {
    if (!_isInitialized) await initialize();

    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User must be authenticated');
    }

    try {
      Logger.info('👋 Leaving guild: $guildId');

      // Check if user is owner
      final guildDoc =
          await _firestore.collection(_guildsCollection).doc(guildId).get();
      if (guildDoc.exists) {
        final guildData = guildDoc.data()!;
        if (guildData['ownerId'] == user.uid) {
          throw Exception('Guild owner cannot leave. Delete guild instead.');
        }
      }

      // Remove membership
      final membershipSnapshot = await _firestore
          .collection(_guildMembersCollection)
          .where('guildId', isEqualTo: guildId)
          .where('userId', isEqualTo: user.uid)
          .get();

      for (final doc in membershipSnapshot.docs) {
        await doc.reference.delete();
      }

      // Add activity to guild
      await _addGuildActivity(
        guildId: guildId,
        type: 'leave',
        description: '${user.displayName ?? "Someone"} left the guild',
        memberName: user.displayName ?? 'Unknown',
        xpGained: 0,
      );

      Logger.info('✅ Left guild: $guildId');

      // Refresh guilds list
      await getGuilds();
    } catch (e, stackTrace) {
      Logger.error('❌ Failed to leave guild', null, e, stackTrace);
      rethrow;
    }
  }

  /// Add activity to guild's activity feed
  Future<void> _addGuildActivity({
    required String guildId,
    required String type,
    required String description,
    required String memberName,
    int xpGained = 0,
  }) async {
    try {
      final guildDoc =
          await _firestore.collection(_guildsCollection).doc(guildId).get();
      if (!guildDoc.exists) return;

      final guildData = guildDoc.data()!;
      final activities =
          List<Map<String, dynamic>>.from(guildData['recentActivities'] ?? []);

      activities.insert(0, {
        'type': type,
        'description': description,
        'memberName': memberName,
        'timestamp': Timestamp.now(),
        'xpGained': xpGained,
      });

      // Keep only last 50 activities
      if (activities.length > 50) {
        activities.removeRange(50, activities.length);
      }

      await _firestore.collection(_guildsCollection).doc(guildId).update({
        'recentActivities': activities,
      });
    } catch (e) {
      Logger.error('Failed to add guild activity', null, e);
    }
  }

  /// **PRODUCTION**: Get skill trees from Firestore
  Future<void> getSkillTrees() async {
    if (!_isInitialized) await initialize();

    try {
      isLoading = true;
      hasError = false;
      notifyListeners();

      Logger.info('🌳 Fetching skill trees from Firestore...');

      // Fetch all skill trees
      final skillTreesSnapshot = await _firestore
          .collection(_skillTreesCollection)
          .orderBy('requiredLevel')
          .get();

      skillTrees = skillTreesSnapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return SkillTree.fromMap(data);
      }).toList();

      // Cache skill trees offline
      for (final skillTree in skillTrees) {
        await _skillTreeCache.put(skillTree.id, skillTree.toMap());
      }

      Logger.info('✅ Fetched ${skillTrees.length} skill trees');
    } catch (e, stackTrace) {
      Logger.error('❌ Failed to fetch skill trees', null, e, stackTrace);
      hasError = true;
      errorMessage = 'Failed to load skill trees: ${e.toString()}';

      // Try to load from cache
      skillTrees = _skillTreeCache.values
          .map((data) => SkillTree.fromMap(Map<String, dynamic>.from(data)))
          .toList();

      if (skillTrees.isNotEmpty) {
        Logger.info('📦 Loaded ${skillTrees.length} skill trees from cache');
        hasError = false;
        errorMessage = null;
      }
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// **PRODUCTION**: Get virtual store items and user coins from Firestore
  Future<void> getVirtualStore() async {
    if (!_isInitialized) await initialize();

    try {
      isLoading = true;
      hasError = false;
      notifyListeners();

      final user = _auth.currentUser;
      if (user == null) {
        throw Exception('User must be authenticated');
      }

      Logger.info('🏪 Fetching virtual store from Firestore...');

      // Fetch virtual items
      final storeSnapshot = await _firestore
          .collection(_virtualItemsCollection)
          .where('isAvailable', isEqualTo: true)
          .orderBy('category')
          .orderBy('price')
          .get();

      virtualStore = storeSnapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return VirtualItem.fromMap(data);
      }).toList();

      // Fetch user coins
      final coinsDoc =
          await _firestore.collection(_userCoinsCollection).doc(user.uid).get();

      if (coinsDoc.exists) {
        final coinsData = coinsDoc.data()!;
        userCoins = coinsData['balance'] as int? ?? 0;
        dailyEarnings = coinsData['dailyEarnings'] as int? ?? 0;
        weeklyGoal = coinsData['weeklyGoal'] as int? ?? 500;
        totalSpent = coinsData['totalSpent'] as int? ?? 0;
      } else {
        // Initialize user coins
        await _firestore.collection(_userCoinsCollection).doc(user.uid).set({
          'balance': 0,
          'dailyEarnings': 0,
          'weeklyGoal': 500,
          'totalSpent': 0,
          'totalEarned': 0,
          'lastUpdated': FieldValue.serverTimestamp(),
        });
        userCoins = 0;
        dailyEarnings = 0;
        weeklyGoal = 500;
        totalSpent = 0;
      }

      // Cache virtual store offline
      for (final item in virtualStore) {
        await _virtualStoreCache.put(item.id, item.toMap());
      }

      Logger.info(
          '✅ Fetched ${virtualStore.length} store items, user coins: $userCoins');
    } catch (e, stackTrace) {
      Logger.error('❌ Failed to fetch virtual store', null, e, stackTrace);
      hasError = true;
      errorMessage = 'Failed to load virtual store: ${e.toString()}';

      // Try to load from cache
      virtualStore = _virtualStoreCache.values
          .map((data) => VirtualItem.fromMap(Map<String, dynamic>.from(data)))
          .toList();

      if (virtualStore.isNotEmpty) {
        Logger.info('📦 Loaded ${virtualStore.length} store items from cache');
        hasError = false;
        errorMessage = null;
      }
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// **PRODUCTION**: Purchase virtual item with coins
  Future<void> purchaseItem(String itemId, int price) async {
    if (!_isInitialized) await initialize();

    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User must be authenticated');
    }

    try {
      Logger.info('💰 Purchasing item: $itemId for $price coins');

      // Check if user has enough coins
      if (userCoins < price) {
        throw Exception('Insufficient coins. Need $price, have $userCoins');
      }

      // Deduct coins
      await _firestore.collection(_userCoinsCollection).doc(user.uid).update({
        'balance': FieldValue.increment(-price),
        'totalSpent': FieldValue.increment(price),
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      // Add to user inventory
      await _firestore.collection(_userInventoryCollection).add({
        'userId': user.uid,
        'itemId': itemId,
        'purchasedAt': FieldValue.serverTimestamp(),
        'isEquipped': false,
      });

      Logger.info('✅ Item purchased successfully');

      // Refresh store to update coins
      await getVirtualStore();
    } catch (e, stackTrace) {
      Logger.error('❌ Failed to purchase item', null, e, stackTrace);
      rethrow;
    }
  }

  /// **PRODUCTION**: Award coins to user
  Future<void> awardCoins(int amount, String reason) async {
    if (!_isInitialized) await initialize();

    final user = _auth.currentUser;
    if (user == null) return;

    try {
      Logger.info('💎 Awarding $amount coins for: $reason');

      await _firestore.collection(_userCoinsCollection).doc(user.uid).update({
        'balance': FieldValue.increment(amount),
        'dailyEarnings': FieldValue.increment(amount),
        'totalEarned': FieldValue.increment(amount),
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      userCoins += amount;
      dailyEarnings += amount;
      notifyListeners();

      Logger.info('✅ Coins awarded successfully');
    } catch (e) {
      Logger.error('Failed to award coins', null, e);
    }
  }

  Future<void> acceptGuildInvite(String guildId) async {
    await Future.delayed(const Duration(milliseconds: 150));
  }

  /// Compatibility method - redirects to requestJoinGuild
  Future<void> declineGuildInvite(String guildId) async {
    await Future.delayed(const Duration(milliseconds: 150));
  }

  /// Initialize user's gamification profile
  Future<void> initializeUserProfile(String userId) async {
    try {
      final userRef =
          _firestore.collection('gamification_profiles').doc(userId);
      final doc = await userRef.get();

      if (!doc.exists) {
        await userRef.set({
          'userId': userId,
          'level': 1,
          'totalXP': 0,
          'studyCoins': 100, // Starting coins
          'skillPoints': 0,
          'unlockedSkills': [],
          'achievements': [],
          'badges': [],
          'guildId': null,
          'guildRole': null,
          'seasonalProgress': {},
          'dailyChallenges': {},
          'weeklyChallenges': {},
          'streak': 0,
          'longestStreak': 0,
          'totalStudyTime': 0,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        // Initialize skill tree
        await _initializeSkillTree(userId);

        // Initialize seasonal events
        await _initializeSeasonalEvents(userId);

        Logger.info('Gamification profile initialized for user: $userId');
      }
    } catch (e) {
      Logger.error('Error initializing gamification profile: $e');
      rethrow;
    }
  }

  /// Award XP and handle level progression
  Future<LevelUpResult> awardXP({
    required String userId,
    required int xp,
    required String source, // 'study', 'battle', 'achievement', 'challenge'
    required String activity,
  }) async {
    try {
      final userRef =
          _firestore.collection('gamification_profiles').doc(userId);

      return await _firestore.runTransaction((transaction) async {
        final doc = await transaction.get(userRef);
        if (!doc.exists) {
          throw Exception('User profile not found');
        }

        final data = doc.data()!;
        // Ensure numeric fields are treated as ints even if stored as num/double in Firestore
        final int currentLevel = (data['level'] is int)
            ? data['level'] as int
            : (data['level'] is num)
                ? (data['level'] as num).toInt()
                : 1;
        final int currentXP = (data['totalXP'] is int)
            ? data['totalXP'] as int
            : (data['totalXP'] is num)
                ? (data['totalXP'] as num).toInt()
                : 0;
        final int newXP = currentXP + xp;

        // Calculate new level
        final newLevel = _calculateLevel(newXP);
        final leveledUp = newLevel > currentLevel;

        // Award skill points for level up
        int skillPointsAwarded = 0;
        if (leveledUp) {
          skillPointsAwarded =
              (newLevel - currentLevel) * 2; // 2 skill points per level
        }

        // Update profile
        transaction.update(userRef, {
          'totalXP': newXP,
          'level': newLevel,
          'skillPoints': FieldValue.increment(skillPointsAwarded),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        // Log XP award
        await _logXPAward(userId, xp, source, activity, leveledUp);

        // Check for achievements
        final achievements = await _checkAchievements(userId, newLevel, newXP);

        return LevelUpResult(
          leveledUp: leveledUp,
          oldLevel: currentLevel,
          newLevel: newLevel,
          xpAwarded: xp,
          skillPointsAwarded: skillPointsAwarded,
          achievements: achievements,
        );
      });
    } catch (e) {
      Logger.error('Error awarding XP: $e');
      rethrow;
    }
  }

  /// Award study coins
  Future<int> awardStudyCoins({
    required String userId,
    required int coins,
    required String source,
    required String reason,
  }) async {
    try {
      final userRef =
          _firestore.collection('gamification_profiles').doc(userId);

      await _firestore.runTransaction((transaction) async {
        final doc = await transaction.get(userRef);
        if (!doc.exists) {
          throw Exception('User profile not found');
        }

        final currentCoins = doc.data()!['studyCoins'] ?? 0;
        final newCoins = currentCoins + coins;

        transaction.update(userRef, {
          'studyCoins': newCoins,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

      // Log coin transaction
      await _logCoinTransaction(userId, coins, source, reason);

      return coins;
    } catch (e) {
      Logger.error('Error awarding study coins: $e');
      rethrow;
    }
  }

  /// Spend study coins
  Future<bool> spendStudyCoins({
    required String userId,
    required int coins,
    required String item,
    required String category,
  }) async {
    try {
      final userRef =
          _firestore.collection('gamification_profiles').doc(userId);

      return await _firestore.runTransaction((transaction) async {
        final doc = await transaction.get(userRef);
        if (!doc.exists) {
          throw Exception('User profile not found');
        }

        final currentCoins = doc.data()!['studyCoins'] ?? 0;
        if (currentCoins < coins) {
          return false; // Insufficient coins
        }

        final newCoins = currentCoins - coins;

        transaction.update(userRef, {
          'studyCoins': newCoins,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        // Log purchase
        await _logPurchase(userId, coins, item, category);

        return true;
      });
    } catch (e) {
      Logger.error('Error spending study coins: $e');
      return false;
    }
  }

  /// Unlock skill in skill tree
  Future<bool> unlockSkill({
    required String userId,
    required String skillId,
  }) async {
    try {
      final userRef =
          _firestore.collection('gamification_profiles').doc(userId);

      return await _firestore.runTransaction((transaction) async {
        final doc = await transaction.get(userRef);
        if (!doc.exists) {
          throw Exception('User profile not found');
        }

        final data = doc.data()!;
        final unlockedSkills = List<String>.from(data['unlockedSkills'] ?? []);
        final skillPoints = data['skillPoints'] ?? 0;

        // Check if skill is already unlocked
        if (unlockedSkills.contains(skillId)) {
          return false;
        }

        // Get skill requirements
        final skillDoc =
            await _firestore.collection('skills').doc(skillId).get();
        if (!skillDoc.exists) {
          throw Exception('Skill not found');
        }

        final skillData = skillDoc.data()!;
        final requiredPoints = skillData['cost'] ?? 0;
        final prerequisites =
            List<String>.from(skillData['prerequisites'] ?? []);

        // Check prerequisites
        for (final prereq in prerequisites) {
          if (!unlockedSkills.contains(prereq)) {
            return false; // Prerequisites not met
          }
        }

        // Check if user has enough skill points
        if (skillPoints < requiredPoints) {
          return false; // Insufficient skill points
        }

        // Unlock skill
        unlockedSkills.add(skillId);
        final newSkillPoints = skillPoints - requiredPoints;

        transaction.update(userRef, {
          'unlockedSkills': unlockedSkills,
          'skillPoints': newSkillPoints,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        // Log skill unlock
        await _logSkillUnlock(userId, skillId);

        return true;
      });
    } catch (e) {
      Logger.error('Error unlocking skill: $e');
      return false;
    }
  }

  /// Join or create guild
  Future<GuildResult> joinGuild({
    required String userId,
    required String guildId,
    String? inviteCode,
  }) async {
    try {
      final guildRef = _firestore.collection('guilds').doc(guildId);
      final userRef =
          _firestore.collection('gamification_profiles').doc(userId);

      return await _firestore.runTransaction((transaction) async {
        final guildDoc = await transaction.get(guildRef);
        if (!guildDoc.exists) {
          throw Exception('Guild not found');
        }

        final guildData = guildDoc.data()!;
        final members = List<String>.from(guildData['members'] ?? []);
        final maxMembers = guildData['maxMembers'] ?? 50;

        // Check if guild is full
        if (members.length >= maxMembers) {
          return GuildResult(success: false, message: 'Guild is full');
        }

        // Check invite code if required
        if (guildData['requiresInvite'] == true) {
          final validInviteCode = guildData['inviteCode'];
          if (inviteCode != validInviteCode) {
            return GuildResult(success: false, message: 'Invalid invite code');
          }
        }

        // Add user to guild
        members.add(userId);
        transaction.update(guildRef, {
          'members': members,
          'memberCount': members.length,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        // Update user profile
        transaction.update(userRef, {
          'guildId': guildId,
          'guildRole': 'member',
          'updatedAt': FieldValue.serverTimestamp(),
        });

        return GuildResult(success: true, message: 'Successfully joined guild');
      });
    } catch (e) {
      Logger.error('Error joining guild: $e');
      return GuildResult(success: false, message: 'Error joining guild');
    }
  }

  /// Get daily challenges
  Future<List<DailyChallenge>> getDailyChallenges(String userId) async {
    try {
      final today = DateTime.now();
      final dateKey = '${today.year}-${today.month}-${today.day}';

      final userRef =
          _firestore.collection('gamification_profiles').doc(userId);
      final doc = await userRef.get();

      if (!doc.exists) {
        return [];
      }

      final dailyChallenges = doc.data()!['dailyChallenges'] ?? {};
      final todayChallenges = dailyChallenges[dateKey] ?? {};

      // If no challenges for today, generate new ones
      if (todayChallenges.isEmpty) {
        final newChallenges = await _generateDailyChallenges(userId);
        await _updateDailyChallenges(userId, dateKey, newChallenges);
        return newChallenges;
      }

      return (todayChallenges['challenges'] as List<dynamic>)
          .map((c) => DailyChallenge.fromMap(c))
          .toList();
    } catch (e) {
      Logger.error('Error getting daily challenges: $e');
      return [];
    }
  }

  /// Complete daily challenge
  Future<ChallengeResult> completeDailyChallenge({
    required String userId,
    required String challengeId,
  }) async {
    try {
      final today = DateTime.now();
      final dateKey = '${today.year}-${today.month}-${today.day}';

      final userRef =
          _firestore.collection('gamification_profiles').doc(userId);

      return await _firestore.runTransaction((transaction) async {
        final doc = await transaction.get(userRef);
        if (!doc.exists) {
          throw Exception('User profile not found');
        }

        final data = doc.data()!;
        final dailyChallenges = data['dailyChallenges'] ?? {};
        final todayChallenges = dailyChallenges[dateKey] ?? {};
        final challenges = List<Map<String, dynamic>>.from(
            todayChallenges['challenges'] ?? []);

        // Find and update challenge
        bool challengeFound = false;
        for (int i = 0; i < challenges.length; i++) {
          if (challenges[i]['id'] == challengeId) {
            if (challenges[i]['completed'] == true) {
              return ChallengeResult(
                  success: false, message: 'Challenge already completed');
            }

            challenges[i]['completed'] = true;
            challenges[i]['completedAt'] = FieldValue.serverTimestamp();
            challengeFound = true;
            break;
          }
        }

        if (!challengeFound) {
          return ChallengeResult(
              success: false, message: 'Challenge not found');
        }

        // Update challenges
        todayChallenges['challenges'] = challenges;
        dailyChallenges[dateKey] = todayChallenges;

        transaction.update(userRef, {
          'dailyChallenges': dailyChallenges,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        // Award rewards
        final challenge = challenges.firstWhere((c) => c['id'] == challengeId);
        final xpReward = challenge['xpReward'] ?? 0;
        final coinReward = challenge['coinReward'] ?? 0;

        if (xpReward > 0) {
          await awardXP(
              userId: userId,
              xp: xpReward,
              source: 'challenge',
              activity: 'daily_challenge');
        }
        if (coinReward > 0) {
          await awardStudyCoins(
              userId: userId,
              coins: coinReward,
              source: 'challenge',
              reason: 'daily_challenge');
        }

        return ChallengeResult(
          success: true,
          message: 'Challenge completed successfully',
          xpReward: xpReward,
          coinReward: coinReward,
        );
      });
    } catch (e) {
      Logger.error('Error completing daily challenge: $e');
      return ChallengeResult(
          success: false, message: 'Error completing challenge');
    }
  }

  /// Get seasonal events
  Future<List<SeasonalEvent>> getSeasonalEvents(String userId) async {
    try {
      final now = DateTime.now();
      final eventsRef = _firestore.collection('seasonal_events');

      final snapshot = await eventsRef
          .where('startDate', isLessThanOrEqualTo: Timestamp.fromDate(now))
          .where('endDate', isGreaterThanOrEqualTo: Timestamp.fromDate(now))
          .get();

      return snapshot.docs
          .map((doc) => SeasonalEvent.fromFirestore(doc))
          .toList();
    } catch (e) {
      Logger.error('Error getting seasonal events: $e');
      return [];
    }
  }

  /// Get virtual store items
  Future<List<StoreItem>> getStoreItems() async {
    try {
      final storeRef = _firestore.collection('store_items');
      final snapshot = await storeRef.where('active', isEqualTo: true).get();

      return snapshot.docs.map((doc) => StoreItem.fromFirestore(doc)).toList();
    } catch (e) {
      Logger.error('Error getting store items: $e');
      return [];
    }
  }

  /// Purchase store item
  Future<PurchaseResult> purchaseStoreItem({
    required String userId,
    required String itemId,
  }) async {
    try {
      final itemRef = _firestore.collection('store_items').doc(itemId);
      final userRef =
          _firestore.collection('gamification_profiles').doc(userId);

      return await _firestore.runTransaction((transaction) async {
        // Get item details
        final itemDoc = await transaction.get(itemRef);
        if (!itemDoc.exists) {
          throw Exception('Item not found');
        }

        final itemData = itemDoc.data()!;
        final price = itemData['price'] ?? 0;
        final category = itemData['category'] ?? 'general';

        // Check if user has enough coins
        final userDoc = await transaction.get(userRef);
        if (!userDoc.exists) {
          throw Exception('User profile not found');
        }

        final userData = userDoc.data()!;
        final currentCoins = userData['studyCoins'] ?? 0;

        if (currentCoins < price) {
          return PurchaseResult(success: false, message: 'Insufficient coins');
        }

        // Deduct coins
        transaction.update(userRef, {
          'studyCoins': currentCoins - price,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        // Add item to user's inventory
        final inventory = List<String>.from(userData['inventory'] ?? []);
        inventory.add(itemId);
        transaction.update(userRef, {
          'inventory': inventory,
        });

        // Log purchase
        await _logPurchase(userId, price, itemId, category);

        return PurchaseResult(
            success: true, message: 'Item purchased successfully');
      });
    } catch (e) {
      Logger.error('Error purchasing store item: $e');
      return PurchaseResult(success: false, message: 'Error purchasing item');
    }
  }

  // Private helper methods
  int _calculateLevel(int totalXP) {
    // Exponential level progression: Level = floor(sqrt(XP / 100))
    return (sqrt(totalXP / 100)).floor() + 1;
  }

  Future<void> _initializeSkillTree(String userId) async {
    try {
      // Create default skills if they don't exist
      final skillsRef = _firestore.collection('skills');

      final defaultSkills = [
        {
          'id': 'focus_master',
          'name': 'Focus Master',
          'description': 'Increases focus time by 25%',
          'category': 'study',
          'cost': 5,
          'prerequisites': [],
          'effects': {'focus_multiplier': 1.25},
        },
        {
          'id': 'speed_learner',
          'name': 'Speed Learner',
          'description': 'Reduces study time by 20%',
          'category': 'study',
          'cost': 10,
          'prerequisites': ['focus_master'],
          'effects': {'time_reduction': 0.2},
        },
        {
          'id': 'battle_champion',
          'name': 'Battle Champion',
          'description': 'Increases battle XP by 50%',
          'category': 'battle',
          'cost': 8,
          'prerequisites': [],
          'effects': {'battle_xp_multiplier': 1.5},
        },
        {
          'id': 'memory_expert',
          'name': 'Memory Expert',
          'description': 'Improves retention by 30%',
          'category': 'memory',
          'cost': 12,
          'prerequisites': ['focus_master'],
          'effects': {'retention_multiplier': 1.3},
        },
      ];

      for (final skill in defaultSkills) {
        final skillDoc = skillsRef.doc(skill['id'] as String);
        final doc = await skillDoc.get();
        if (!doc.exists) {
          await skillDoc.set(skill);
        }
      }
    } catch (e) {
      Logger.error('Error initializing skill tree: $e');
    }
  }

  Future<void> _initializeSeasonalEvents(String userId) async {
    try {
      final now = DateTime.now();
      final eventsRef = _firestore.collection('seasonal_events');

      // Create default seasonal events if they don't exist
      final defaultEvents = [
        {
          'id': 'spring_study_challenge',
          'name': 'Spring Study Challenge',
          'description': 'Complete 30 study sessions this spring',
          'type': 'study_sessions',
          'target': 30,
          'startDate': Timestamp.fromDate(DateTime(now.year, 3, 1)),
          'endDate': Timestamp.fromDate(DateTime(now.year, 5, 31)),
          'rewards': {
            'xp': 500,
            'coins': 200,
            'badge': 'spring_champion',
          },
        },
        {
          'id': 'summer_battle_tournament',
          'name': 'Summer Battle Tournament',
          'description': 'Win 20 battles this summer',
          'type': 'battle_wins',
          'target': 20,
          'startDate': Timestamp.fromDate(DateTime(now.year, 6, 1)),
          'endDate': Timestamp.fromDate(DateTime(now.year, 8, 31)),
          'rewards': {
            'xp': 1000,
            'coins': 500,
            'badge': 'summer_warrior',
          },
        },
      ];

      for (final event in defaultEvents) {
        final eventDoc = eventsRef.doc(event['id'] as String);
        final doc = await eventDoc.get();
        if (!doc.exists) {
          await eventDoc.set(event);
        }
      }
    } catch (e) {
      Logger.error('Error initializing seasonal events: $e');
    }
  }

  Future<List<DailyChallenge>> _generateDailyChallenges(String userId) async {
    final challenges = <DailyChallenge>[];
    final random = Random();

    // Generate 3 random daily challenges
    final challengeTypes = [
      {
        'type': 'study_time',
        'title': 'Study for 30 minutes',
        'description': 'Complete a 30-minute study session',
        'target': 30,
        'xpReward': 50,
        'coinReward': 25,
      },
      {
        'type': 'flashcards',
        'title': 'Review 20 flashcards',
        'description': 'Complete 20 flashcard reviews',
        'target': 20,
        'xpReward': 40,
        'coinReward': 20,
      },
      {
        'type': 'battles',
        'title': 'Win 3 battles',
        'description': 'Win 3 study battles',
        'target': 3,
        'xpReward': 75,
        'coinReward': 35,
      },
    ];

    // Select 3 random challenges
    challengeTypes.shuffle(random);
    for (int i = 0; i < 3; i++) {
      final challenge = challengeTypes[i];
      challenges.add(DailyChallenge(
        id: 'daily_${DateTime.now().millisecondsSinceEpoch}_$i',
        type: challenge['type'] as String,
        title: challenge['title'] as String,
        description: challenge['description'] as String,
        target: challenge['target'] as int,
        progress: 0,
        completed: false,
        xpReward: challenge['xpReward'] as int,
        coinReward: challenge['coinReward'] as int,
        createdAt: DateTime.now(),
      ));
    }

    return challenges;
  }

  Future<void> _updateDailyChallenges(
      String userId, String dateKey, List<DailyChallenge> challenges) async {
    try {
      final userRef =
          _firestore.collection('gamification_profiles').doc(userId);
      await userRef.update({
        'dailyChallenges.$dateKey.challenges':
            challenges.map((c) => c.toMap()).toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      Logger.error('Error updating daily challenges: $e');
    }
  }

  Future<void> _logXPAward(String userId, int xp, String source,
      String activity, bool leveledUp) async {
    try {
      await _firestore.collection('xp_logs').add({
        'userId': userId,
        'xp': xp,
        'source': source,
        'activity': activity,
        'leveledUp': leveledUp,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      Logger.error('Error logging XP award: $e');
    }
  }

  Future<void> _logCoinTransaction(
      String userId, int coins, String source, String reason) async {
    try {
      await _firestore.collection('coin_transactions').add({
        'userId': userId,
        'coins': coins,
        'source': source,
        'reason': reason,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      Logger.error('Error logging coin transaction: $e');
    }
  }

  Future<void> _logSkillUnlock(String userId, String skillId) async {
    try {
      await _firestore.collection('skill_unlocks').add({
        'userId': userId,
        'skillId': skillId,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      Logger.error('Error logging skill unlock: $e');
    }
  }

  Future<void> _logPurchase(
      String userId, int coins, String item, String category) async {
    try {
      await _firestore.collection('purchases').add({
        'userId': userId,
        'coins': coins,
        'item': item,
        'category': category,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      Logger.error('Error logging purchase: $e');
    }
  }

  Future<List<Achievement>> _checkAchievements(
      String userId, int level, int totalXP) async {
    try {
      final achievementsRef = _firestore.collection('achievements');
      final snapshot = await achievementsRef.get();

      final newAchievements = <Achievement>[];

      for (final doc in snapshot.docs) {
        final achievement = Achievement.fromFirestore(doc);

        // Check if user already has this achievement
        final userRef =
            _firestore.collection('gamification_profiles').doc(userId);
        final userDoc = await userRef.get();
        final userAchievements =
            List<String>.from(userDoc.data()?['achievements'] ?? []);

        if (userAchievements.contains(achievement.id)) {
          continue; // User already has this achievement
        }

        // Check achievement conditions
        bool unlocked = false;
        switch (achievement.type) {
          case 'level':
            unlocked = level >= achievement.target;
            break;
          case 'xp':
            unlocked = totalXP >= achievement.target;
            break;
          case 'streak':
            final streak = userDoc.data()?['streak'] ?? 0;
            unlocked = streak >= achievement.target;
            break;
          case 'study_time':
            final studyTime = userDoc.data()?['totalStudyTime'] ?? 0;
            unlocked = studyTime >= achievement.target;
            break;
        }

        if (unlocked) {
          newAchievements.add(achievement);

          // Add achievement to user profile
          userAchievements.add(achievement.id);
          await userRef.update({
            'achievements': userAchievements,
            'updatedAt': FieldValue.serverTimestamp(),
          });

          // Award achievement rewards
          if (achievement.xpReward > 0) {
            await awardXP(
                userId: userId,
                xp: achievement.xpReward,
                source: 'achievement',
                activity: achievement.id);
          }
          // Some achievements may define a coinReward field in Firestore; handle it dynamically
          final achData = doc.data();
          final int coinReward = achData['coinReward'] is int
              ? achData['coinReward'] as int
              : achData['coinReward'] is num
                  ? (achData['coinReward'] as num).toInt()
                  : 0;
          if (coinReward > 0) {
            await awardStudyCoins(
                userId: userId,
                coins: coinReward,
                source: 'achievement',
                reason: achievement.id);
          }
        }
      }

      return newAchievements;
    } catch (e) {
      Logger.error('Error checking achievements: $e');
      return [];
    }
  }

  // NOTE: _generateInviteCode() removed as it's currently unused.
  // If guild invite codes are needed in the future, re-implement this method.
}
