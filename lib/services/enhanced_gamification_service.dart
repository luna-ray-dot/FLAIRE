import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/gamification.dart';
import '../models/achievement.dart';
import '../utils/logger.dart';
import 'package:flutter/foundation.dart';

/// Enhanced gamification service with skill trees, virtual economy, and advanced features
class EnhancedGamificationService with ChangeNotifier {
  factory EnhancedGamificationService() => _instance;
  EnhancedGamificationService._internal();
  static final EnhancedGamificationService _instance =
      EnhancedGamificationService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Basic UI state used by screens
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

  Future<void> getGuilds() async {
    try {
      isLoading = true;
      hasError = false;
      notifyListeners();
      // Minimal fake data to satisfy UI
      await Future.delayed(const Duration(milliseconds: 200));
      guilds = [
        Guild(
          id: 'g1',
          name: 'Scholars United',
          description: 'Study focused guild for high achievers',
          type: 'academic',
          isPublic: true,
          isOwner: false,
          isMember: true,
          level: 3,
          totalXP: 4200,
          rank: 12,
          memberCount: 24,
          maxMembers: 50,
          members: [
            GuildMember(id: 'u1', name: 'Alice', role: 'owner', level: 10),
          ],
          recentActivities: [
            GuildActivity(
              type: 'study',
              description: 'Completed a 2h study session',
              memberName: 'Alice',
              timestamp: DateTime.now().subtract(const Duration(hours: 1)),
              xpGained: 120,
            ),
          ],
          challenges: [
            GuildChallenge(
              title: 'Weekly Review Marathon',
              description: 'Complete 5 review sessions',
              status: 'active',
              endDate: DateTime.now().add(const Duration(days: 3)),
              rewardXP: 300,
              progress: 0.6,
            ),
          ],
        ),
      ];
    } catch (e) {
      hasError = true;
      errorMessage = 'Failed to load guilds';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> getSkillTrees() async {
    try {
      isLoading = true;
      hasError = false;
      notifyListeners();
      await Future.delayed(const Duration(milliseconds: 200));
      skillTrees = [
        SkillTree(
          id: 'st1',
          name: 'Cognitive Mastery',
          description: 'Improve memory, focus and speed',
          category: 'cognitive',
          requiredLevel: 1,
          xpCost: 0,
          skills: [
            Skill(
              id: 's1',
              name: 'Memory Boost',
              description: 'Increase memory retention',
              category: 'memory',
              cost: 1,
              prerequisites: const [],
              effects: const {},
            ),
          ],
        ),
      ];
    } catch (e) {
      hasError = true;
      errorMessage = 'Failed to load skill trees';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> getVirtualStore() async {
    try {
      isLoading = true;
      hasError = false;
      notifyListeners();
      await Future.delayed(const Duration(milliseconds: 200));
      virtualStore = [
        VirtualItem(
          id: 'v1',
          name: 'Galaxy Theme',
          description: 'A cosmic app theme',
          category: 'theme',
          price: 500,
        ),
      ];
      userCoins = 1000;
      dailyEarnings = 120;
      weeklyGoal = 500;
      totalSpent = 300;
    } catch (e) {
      hasError = true;
      errorMessage = 'Failed to load virtual store';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> requestJoinGuild(String guildId) async {
    await Future.delayed(const Duration(milliseconds: 150));
  }

  Future<void> acceptGuildInvite(String guildId) async {
    await Future.delayed(const Duration(milliseconds: 150));
  }

  Future<void> declineGuildInvite(String guildId) async {
    await Future.delayed(const Duration(milliseconds: 150));
  }

  Future<void> leaveGuild(String guildId) async {
    await Future.delayed(const Duration(milliseconds: 150));
  }

  Future<void> purchaseItem(VirtualItem item) async {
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

  /// Create new guild
  Future<GuildResult> createGuild({
    String userId = 'anonymous',
    required String name,
    required String description,
    String type = 'academic',
    int maxMembers = 50,
    bool requiresInvite = false,
  }) async {
    try {
      final guildRef = _firestore.collection('guilds').doc();
      final userRef =
          _firestore.collection('gamification_profiles').doc(userId);

      return await _firestore.runTransaction((transaction) async {
        // Check if user is already in a guild
        final userDoc = await transaction.get(userRef);
        if (userDoc.exists && userDoc.data()!['guildId'] != null) {
          return GuildResult(
              success: false, message: 'User is already in a guild');
        }

        final guildId = guildRef.id;
        final inviteCode = requiresInvite ? _generateInviteCode() : null;

        // Create guild
        transaction.set(guildRef, {
          'id': guildId,
          'name': name,
          'description': description,
          'type': type,
          'ownerId': userId,
          'members': [userId],
          'memberCount': 1,
          'maxMembers': maxMembers,
          'requiresInvite': requiresInvite,
          'inviteCode': inviteCode,
          'level': 1,
          'totalXP': 0,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        // Update user profile
        transaction.update(userRef, {
          'guildId': guildId,
          'guildRole': 'owner',
          'updatedAt': FieldValue.serverTimestamp(),
        });

        return GuildResult(
            success: true,
            message: 'Guild created successfully',
            guildId: guildId);
      });
    } catch (e) {
      Logger.error('Error creating guild: $e');
      return GuildResult(success: false, message: 'Error creating guild');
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

  String _generateInviteCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random();
    return String.fromCharCodes(Iterable.generate(
        6, (_) => chars.codeUnitAt(random.nextInt(chars.length))));
  }
}
