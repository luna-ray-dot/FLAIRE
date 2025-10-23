/// Achievement system seed data
/// 50+ achievements across multiple categories
class AchievementsSeed {
  static List<Map<String, dynamic>> getAchievements() {
    return [
      // ============================================================================
      // BEGINNER ACHIEVEMENTS (10 achievements)
      // ============================================================================
      {
        'id': 'first_deck',
        'name': 'Getting Started',
        'description': 'Complete your first flashcard deck',
        'category': 'beginner',
        'icon': '🎯',
        'points': 10,
        'rarity': 'common',
        'imageUrl': 'achievements/first_deck.png',
        'unlockCriteria': {
          'type': 'deck_completed',
          'count': 1,
        },
        'rewards': {
          'points': 10,
          'badge': 'Starter',
        },
      },

      {
        'id': 'first_achievement',
        'name': 'Achiever',
        'description': 'Unlock your first achievement',
        'category': 'beginner',
        'icon': '🏆',
        'points': 5,
        'rarity': 'common',
        'imageUrl': 'achievements/first_achievement.png',
        'unlockCriteria': {
          'type': 'achievement_unlocked',
          'count': 1,
        },
        'rewards': {
          'points': 5,
        },
      },

      {
        'id': 'five_decks',
        'name': 'Dedicated Learner',
        'description': 'Complete 5 flashcard decks',
        'category': 'beginner',
        'icon': '📚',
        'points': 25,
        'rarity': 'common',
        'imageUrl': 'achievements/five_decks.png',
        'unlockCriteria': {
          'type': 'deck_completed',
          'count': 5,
        },
        'rewards': {
          'points': 25,
          'badge': 'Dedicated',
        },
      },

      {
        'id': 'first_exam',
        'name': 'Test Taker',
        'description': 'Complete your first practice exam',
        'category': 'beginner',
        'icon': '📝',
        'points': 15,
        'rarity': 'common',
        'imageUrl': 'achievements/first_exam.png',
        'unlockCriteria': {
          'type': 'exam_completed',
          'count': 1,
        },
        'rewards': {
          'points': 15,
        },
      },

      {
        'id': 'seven_day_streak',
        'name': 'Week Warrior',
        'description': 'Maintain a 7-day study streak',
        'category': 'beginner',
        'icon': '🔥',
        'points': 50,
        'rarity': 'uncommon',
        'imageUrl': 'achievements/seven_day_streak.png',
        'unlockCriteria': {
          'type': 'streak',
          'days': 7,
        },
        'rewards': {
          'points': 50,
          'badge': 'Week Warrior',
        },
      },

      {
        'id': 'first_perfect',
        'name': 'Perfectionist',
        'description': 'Score 100% on any deck or exam',
        'category': 'beginner',
        'icon': '💯',
        'points': 30,
        'rarity': 'uncommon',
        'imageUrl': 'achievements/first_perfect.png',
        'unlockCriteria': {
          'type': 'perfect_score',
          'count': 1,
        },
        'rewards': {
          'points': 30,
        },
      },

      {
        'id': 'ai_tutor_first',
        'name': 'AI Curious',
        'description': 'Have your first conversation with the AI Tutor',
        'category': 'beginner',
        'icon': '🤖',
        'points': 10,
        'rarity': 'common',
        'imageUrl': 'achievements/ai_tutor_first.png',
        'unlockCriteria': {
          'type': 'ai_chat_started',
          'count': 1,
        },
        'rewards': {
          'points': 10,
        },
      },

      {
        'id': 'first_friend',
        'name': 'Social Butterfly',
        'description': 'Add your first friend',
        'category': 'beginner',
        'icon': '👥',
        'points': 15,
        'rarity': 'common',
        'imageUrl': 'achievements/first_friend.png',
        'unlockCriteria': {
          'type': 'friend_added',
          'count': 1,
        },
        'rewards': {
          'points': 15,
        },
      },

      {
        'id': 'first_battle',
        'name': 'Challenger',
        'description': 'Complete your first battle',
        'category': 'beginner',
        'icon': '⚔️',
        'points': 20,
        'rarity': 'common',
        'imageUrl': 'achievements/first_battle.png',
        'unlockCriteria': {
          'type': 'battle_completed',
          'count': 1,
        },
        'rewards': {
          'points': 20,
        },
      },

      {
        'id': 'study_hour',
        'name': 'Hour of Power',
        'description': 'Study for a cumulative total of 1 hour',
        'category': 'beginner',
        'icon': '⏱️',
        'points': 20,
        'rarity': 'common',
        'imageUrl': 'achievements/study_hour.png',
        'unlockCriteria': {
          'type': 'study_time',
          'minutes': 60,
        },
        'rewards': {
          'points': 20,
        },
      },

      // ============================================================================
      // INTERMEDIATE ACHIEVEMENTS (15 achievements)
      // ============================================================================
      {
        'id': 'twenty_decks',
        'name': 'Knowledge Seeker',
        'description': 'Complete 20 flashcard decks',
        'category': 'intermediate',
        'icon': '🎓',
        'points': 100,
        'rarity': 'uncommon',
        'imageUrl': 'achievements/twenty_decks.png',
        'unlockCriteria': {
          'type': 'deck_completed',
          'count': 20,
        },
        'rewards': {
          'points': 100,
          'badge': 'Knowledge Seeker',
        },
      },

      {
        'id': 'thirty_day_streak',
        'name': 'Monthly Master',
        'description': 'Maintain a 30-day study streak',
        'category': 'intermediate',
        'icon': '🔥',
        'points': 200,
        'rarity': 'rare',
        'imageUrl': 'achievements/thirty_day_streak.png',
        'unlockCriteria': {
          'type': 'streak',
          'days': 30,
        },
        'rewards': {
          'points': 200,
          'badge': 'Monthly Master',
          'specialReward': '1 month premium free',
        },
      },

      {
        'id': 'five_perfect',
        'name': 'Accuracy Expert',
        'description': 'Score 100% on 5 different decks or exams',
        'category': 'intermediate',
        'icon': '🎯',
        'points': 150,
        'rarity': 'rare',
        'imageUrl': 'achievements/five_perfect.png',
        'unlockCriteria': {
          'type': 'perfect_score',
          'count': 5,
        },
        'rewards': {
          'points': 150,
          'badge': 'Accuracy Expert',
        },
      },

      {
        'id': 'ten_battles_won',
        'name': 'Battle Master',
        'description': 'Win 10 battles',
        'category': 'intermediate',
        'icon': '⚔️',
        'points': 100,
        'rarity': 'uncommon',
        'imageUrl': 'achievements/ten_battles_won.png',
        'unlockCriteria': {
          'type': 'battle_won',
          'count': 10,
        },
        'rewards': {
          'points': 100,
          'badge': 'Battle Master',
        },
      },

      {
        'id': 'speed_learner',
        'name': 'Speed Learner',
        'description': 'Complete a 20+ card deck in under 5 minutes',
        'category': 'intermediate',
        'icon': '⚡',
        'points': 75,
        'rarity': 'uncommon',
        'imageUrl': 'achievements/speed_learner.png',
        'unlockCriteria': {
          'type': 'deck_speed',
          'cards': 20,
          'timeLimit': 300, // seconds
        },
        'rewards': {
          'points': 75,
        },
      },

      {
        'id': 'sat_master',
        'name': 'SAT Ready',
        'description': 'Score 80%+ on 3 SAT practice tests',
        'category': 'intermediate',
        'icon': '📊',
        'points': 150,
        'rarity': 'rare',
        'imageUrl': 'achievements/sat_master.png',
        'unlockCriteria': {
          'type': 'exam_score',
          'examType': 'SAT',
          'minScore': 80,
          'count': 3,
        },
        'rewards': {
          'points': 150,
          'badge': 'SAT Ready',
        },
      },

      {
        'id': 'act_master',
        'name': 'ACT Champion',
        'description': 'Score 80%+ on 3 ACT practice tests',
        'category': 'intermediate',
        'icon': '📈',
        'points': 150,
        'rarity': 'rare',
        'imageUrl': 'achievements/act_master.png',
        'unlockCriteria': {
          'type': 'exam_score',
          'examType': 'ACT',
          'minScore': 80,
          'count': 3,
        },
        'rewards': {
          'points': 150,
          'badge': 'ACT Champion',
        },
      },

      {
        'id': 'ai_conversations_50',
        'name': 'AI Enthusiast',
        'description': 'Have 50 conversations with the AI Tutor',
        'category': 'intermediate',
        'icon': '🤖',
        'points': 100,
        'rarity': 'uncommon',
        'imageUrl': 'achievements/ai_conversations_50.png',
        'unlockCriteria': {
          'type': 'ai_chat_started',
          'count': 50,
        },
        'rewards': {
          'points': 100,
        },
      },

      {
        'id': 'math_wizard',
        'name': 'Math Wizard',
        'description': 'Complete all math flashcard decks',
        'category': 'intermediate',
        'icon': '🧮',
        'points': 125,
        'rarity': 'rare',
        'imageUrl': 'achievements/math_wizard.png',
        'unlockCriteria': {
          'type': 'subject_mastery',
          'subject': 'Mathematics',
        },
        'rewards': {
          'points': 125,
          'badge': 'Math Wizard',
        },
      },

      {
        'id': 'science_scholar',
        'name': 'Science Scholar',
        'description': 'Complete all science flashcard decks',
        'category': 'intermediate',
        'icon': '🔬',
        'points': 125,
        'rarity': 'rare',
        'imageUrl': 'achievements/science_scholar.png',
        'unlockCriteria': {
          'type': 'subject_mastery',
          'subject': 'Science',
        },
        'rewards': {
          'points': 125,
          'badge': 'Science Scholar',
        },
      },

      {
        'id': 'polyglot',
        'name': 'Polyglot',
        'description': 'Complete language decks in 3 different languages',
        'category': 'intermediate',
        'icon': '🌍',
        'points': 150,
        'rarity': 'rare',
        'imageUrl': 'achievements/polyglot.png',
        'unlockCriteria': {
          'type': 'language_count',
          'count': 3,
        },
        'rewards': {
          'points': 150,
          'badge': 'Polyglot',
        },
      },

      {
        'id': 'early_bird',
        'name': 'Early Bird',
        'description': 'Study before 7 AM for 5 days in a row',
        'category': 'intermediate',
        'icon': '🌅',
        'points': 75,
        'rarity': 'uncommon',
        'imageUrl': 'achievements/early_bird.png',
        'unlockCriteria': {
          'type': 'study_time_pattern',
          'hourBefore': 7,
          'consecutiveDays': 5,
        },
        'rewards': {
          'points': 75,
        },
      },

      {
        'id': 'night_owl',
        'name': 'Night Owl',
        'description': 'Study after 10 PM for 5 days in a row',
        'category': 'intermediate',
        'icon': '🦉',
        'points': 75,
        'rarity': 'uncommon',
        'imageUrl': 'achievements/night_owl.png',
        'unlockCriteria': {
          'type': 'study_time_pattern',
          'hourAfter': 22,
          'consecutiveDays': 5,
        },
        'rewards': {
          'points': 75,
        },
      },

      {
        'id': 'weekend_warrior',
        'name': 'Weekend Warrior',
        'description': 'Study every weekend for 4 weeks',
        'category': 'intermediate',
        'icon': '📅',
        'points': 100,
        'rarity': 'uncommon',
        'imageUrl': 'achievements/weekend_warrior.png',
        'unlockCriteria': {
          'type': 'weekend_streak',
          'weeks': 4,
        },
        'rewards': {
          'points': 100,
        },
      },

      {
        'id': 'comeback_king',
        'name': 'Comeback King',
        'description': 'Win a battle after being down by 50+ points',
        'category': 'intermediate',
        'icon': '👑',
        'points': 100,
        'rarity': 'rare',
        'imageUrl': 'achievements/comeback_king.png',
        'unlockCriteria': {
          'type': 'battle_comeback',
          'pointDeficit': 50,
        },
        'rewards': {
          'points': 100,
        },
      },

      // ============================================================================
      // ADVANCED ACHIEVEMENTS (15 achievements)
      // ============================================================================
      {
        'id': 'hundred_decks',
        'name': 'Master Scholar',
        'description': 'Complete 100 flashcard decks',
        'category': 'advanced',
        'icon': '🏅',
        'points': 500,
        'rarity': 'epic',
        'imageUrl': 'achievements/hundred_decks.png',
        'unlockCriteria': {
          'type': 'deck_completed',
          'count': 100,
        },
        'rewards': {
          'points': 500,
          'badge': 'Master Scholar',
          'specialReward': '3 months premium free',
        },
      },

      {
        'id': 'hundred_day_streak',
        'name': 'Centurion',
        'description': 'Maintain a 100-day study streak',
        'category': 'advanced',
        'icon': '🔥',
        'points': 1000,
        'rarity': 'legendary',
        'imageUrl': 'achievements/hundred_day_streak.png',
        'unlockCriteria': {
          'type': 'streak',
          'days': 100,
        },
        'rewards': {
          'points': 1000,
          'badge': 'Centurion',
          'specialReward': '6 months premium free',
        },
      },

      {
        'id': 'fifty_battles_won',
        'name': 'War Hero',
        'description': 'Win 50 battles',
        'category': 'advanced',
        'icon': '🎖️',
        'points': 400,
        'rarity': 'epic',
        'imageUrl': 'achievements/fifty_battles_won.png',
        'unlockCriteria': {
          'type': 'battle_won',
          'count': 50,
        },
        'rewards': {
          'points': 400,
          'badge': 'War Hero',
        },
      },

      {
        'id': 'gre_master',
        'name': 'GRE Master',
        'description': 'Score 90%+ on 3 GRE practice tests',
        'category': 'advanced',
        'icon': '🎓',
        'points': 300,
        'rarity': 'epic',
        'imageUrl': 'achievements/gre_master.png',
        'unlockCriteria': {
          'type': 'exam_score',
          'examType': 'GRE',
          'minScore': 90,
          'count': 3,
        },
        'rewards': {
          'points': 300,
          'badge': 'GRE Master',
        },
      },

      {
        'id': 'all_subjects',
        'name': 'Renaissance Scholar',
        'description': 'Complete decks in all subjects',
        'category': 'advanced',
        'icon': '🌟',
        'points': 500,
        'rarity': 'epic',
        'imageUrl': 'achievements/all_subjects.png',
        'unlockCriteria': {
          'type': 'all_subjects_mastery',
        },
        'rewards': {
          'points': 500,
          'badge': 'Renaissance Scholar',
        },
      },

      {
        'id': 'twenty_perfect',
        'name': 'Flawless',
        'description': 'Score 100% on 20 different decks or exams',
        'category': 'advanced',
        'icon': '💎',
        'points': 400,
        'rarity': 'epic',
        'imageUrl': 'achievements/twenty_perfect.png',
        'unlockCriteria': {
          'type': 'perfect_score',
          'count': 20,
        },
        'rewards': {
          'points': 400,
          'badge': 'Flawless',
        },
      },

      {
        'id': 'study_marathon',
        'name': 'Marathon Master',
        'description': 'Study for 10 hours in a single day',
        'category': 'advanced',
        'icon': '🏃',
        'points': 300,
        'rarity': 'epic',
        'imageUrl': 'achievements/study_marathon.png',
        'unlockCriteria': {
          'type': 'daily_study_time',
          'minutes': 600,
        },
        'rewards': {
          'points': 300,
        },
      },

      {
        'id': 'thousand_hours',
        'name': 'Thousand Hour Club',
        'description': 'Study for a cumulative total of 1000 hours',
        'category': 'advanced',
        'icon': '⏰',
        'points': 2000,
        'rarity': 'legendary',
        'imageUrl': 'achievements/thousand_hours.png',
        'unlockCriteria': {
          'type': 'study_time',
          'minutes': 60000,
        },
        'rewards': {
          'points': 2000,
          'badge': 'Thousand Hour Club',
          'specialReward': '1 year premium free',
        },
      },

      {
        'id': 'undefeated',
        'name': 'Undefeated Champion',
        'description': 'Win 10 battles in a row without losing',
        'category': 'advanced',
        'icon': '👑',
        'points': 350,
        'rarity': 'epic',
        'imageUrl': 'achievements/undefeated.png',
        'unlockCriteria': {
          'type': 'battle_win_streak',
          'count': 10,
        },
        'rewards': {
          'points': 350,
          'badge': 'Undefeated',
        },
      },

      {
        'id': 'ai_expert',
        'name': 'AI Master',
        'description': 'Have 500 conversations with the AI Tutor',
        'category': 'advanced',
        'icon': '🤖',
        'points': 400,
        'rarity': 'epic',
        'imageUrl': 'achievements/ai_expert.png',
        'unlockCriteria': {
          'type': 'ai_chat_started',
          'count': 500,
        },
        'rewards': {
          'points': 400,
          'badge': 'AI Master',
        },
      },

      {
        'id': 'social_butterfly_pro',
        'name': 'Social Network',
        'description': 'Have 50 friends on FLAIRE',
        'category': 'advanced',
        'icon': '🌐',
        'points': 250,
        'rarity': 'rare',
        'imageUrl': 'achievements/social_butterfly_pro.png',
        'unlockCriteria': {
          'type': 'friend_count',
          'count': 50,
        },
        'rewards': {
          'points': 250,
        },
      },

      {
        'id': 'leaderboard_king',
        'name': 'Leaderboard King',
        'description': 'Reach #1 on the global leaderboard',
        'category': 'advanced',
        'icon': '🏆',
        'points': 1000,
        'rarity': 'legendary',
        'imageUrl': 'achievements/leaderboard_king.png',
        'unlockCriteria': {
          'type': 'leaderboard_rank',
          'rank': 1,
        },
        'rewards': {
          'points': 1000,
          'badge': 'Leaderboard King',
          'specialReward': 'Exclusive avatar frame',
        },
      },

      {
        'id': 'subject_expert_all',
        'name': 'Ultimate Expert',
        'description': 'Achieve expert level in all subjects',
        'category': 'advanced',
        'icon': '🌟',
        'points': 1500,
        'rarity': 'legendary',
        'imageUrl': 'achievements/subject_expert_all.png',
        'unlockCriteria': {
          'type': 'expert_all_subjects',
        },
        'rewards': {
          'points': 1500,
          'badge': 'Ultimate Expert',
          'specialReward': 'Lifetime premium',
        },
      },

      {
        'id': 'first_to_hundred',
        'name': 'Pioneer',
        'description': 'Be among the first 100 users to reach level 50',
        'category': 'advanced',
        'icon': '🚀',
        'points': 500,
        'rarity': 'legendary',
        'imageUrl': 'achievements/first_to_hundred.png',
        'unlockCriteria': {
          'type': 'pioneer_achievement',
          'level': 50,
          'userLimit': 100,
        },
        'rewards': {
          'points': 500,
          'badge': 'Pioneer',
        },
      },

      {
        'id': 'year_of_learning',
        'name': 'Year of Learning',
        'description': 'Maintain a 365-day study streak',
        'category': 'advanced',
        'icon': '📅',
        'points': 5000,
        'rarity': 'legendary',
        'imageUrl': 'achievements/year_of_learning.png',
        'unlockCriteria': {
          'type': 'streak',
          'days': 365,
        },
        'rewards': {
          'points': 5000,
          'badge': 'Year of Learning',
          'specialReward': 'Lifetime premium + exclusive merchandise',
        },
      },

      // ============================================================================
      // SECRET ACHIEVEMENTS (10 achievements)
      // ============================================================================
      {
        'id': 'midnight_scholar',
        'name': 'Midnight Scholar',
        'description': '???',
        'category': 'secret',
        'icon': '🌙',
        'points': 100,
        'rarity': 'rare',
        'imageUrl': 'achievements/midnight_scholar.png',
        'isSecret': true,
        'unlockCriteria': {
          'type': 'study_at_midnight',
          'count': 10,
        },
        'revealedDescription':
            'Study at exactly midnight (12:00 AM) for 10 days',
        'rewards': {
          'points': 100,
        },
      },

      {
        'id': 'lucky_seven',
        'name': 'Lucky Seven',
        'description': '???',
        'category': 'secret',
        'icon': '🎰',
        'points': 77,
        'rarity': 'rare',
        'imageUrl': 'achievements/lucky_seven.png',
        'isSecret': true,
        'unlockCriteria': {
          'type': 'score_exactly',
          'score': 77,
        },
        'revealedDescription': 'Score exactly 77% on any exam',
        'rewards': {
          'points': 77,
        },
      },

      {
        'id': 'speed_demon',
        'name': 'Speed Demon',
        'description': '???',
        'category': 'secret',
        'icon': '💨',
        'points': 150,
        'rarity': 'epic',
        'imageUrl': 'achievements/speed_demon.png',
        'isSecret': true,
        'unlockCriteria': {
          'type': 'deck_speed',
          'cards': 50,
          'timeLimit': 300, // 5 minutes for 50 cards
        },
        'revealedDescription': 'Complete a 50-card deck in under 5 minutes',
        'rewards': {
          'points': 150,
        },
      },

      {
        'id': 'perfect_week',
        'name': 'Perfect Week',
        'description': '???',
        'category': 'secret',
        'icon': '✨',
        'points': 200,
        'rarity': 'epic',
        'imageUrl': 'achievements/perfect_week.png',
        'isSecret': true,
        'unlockCriteria': {
          'type': 'perfect_score_streak',
          'days': 7,
        },
        'revealedDescription':
            'Score 100% on every study session for 7 days straight',
        'rewards': {
          'points': 200,
        },
      },

      {
        'id': 'easter_egg',
        'name': 'Easter Egg Hunter',
        'description': '???',
        'category': 'secret',
        'icon': '🥚',
        'points': 50,
        'rarity': 'uncommon',
        'imageUrl': 'achievements/easter_egg.png',
        'isSecret': true,
        'unlockCriteria': {
          'type': 'find_easter_egg',
          'eggId': 'hidden_message_1',
        },
        'revealedDescription': 'Find the hidden message in the app',
        'rewards': {
          'points': 50,
        },
      },

      {
        'id': 'triple_threat',
        'name': 'Triple Threat',
        'description': '???',
        'category': 'secret',
        'icon': '🎯',
        'points': 300,
        'rarity': 'epic',
        'imageUrl': 'achievements/triple_threat.png',
        'isSecret': true,
        'unlockCriteria': {
          'type': 'three_perfect_in_day',
        },
        'revealedDescription': 'Score 100% on 3 different exams in one day',
        'rewards': {
          'points': 300,
        },
      },

      {
        'id': 'ultimate_comeback',
        'name': 'Ultimate Comeback',
        'description': '???',
        'category': 'secret',
        'icon': '🦅',
        'points': 250,
        'rarity': 'epic',
        'imageUrl': 'achievements/ultimate_comeback.png',
        'isSecret': true,
        'unlockCriteria': {
          'type': 'battle_comeback',
          'pointDeficit': 100,
        },
        'revealedDescription': 'Win a battle after being down by 100+ points',
        'rewards': {
          'points': 250,
        },
      },

      {
        'id': 'ai_whisperer',
        'name': 'AI Whisperer',
        'description': '???',
        'category': 'secret',
        'icon': '🔮',
        'points': 150,
        'rarity': 'rare',
        'imageUrl': 'achievements/ai_whisperer.png',
        'isSecret': true,
        'unlockCriteria': {
          'type': 'ai_conversation_length',
          'messages': 100,
        },
        'revealedDescription':
            'Have a single AI conversation with 100+ messages',
        'rewards': {
          'points': 150,
        },
      },

      {
        'id': 'full_moon',
        'name': 'Full Moon Scholar',
        'description': '???',
        'category': 'secret',
        'icon': '🌕',
        'points': 100,
        'rarity': 'rare',
        'imageUrl': 'achievements/full_moon.png',
        'isSecret': true,
        'unlockCriteria': {
          'type': 'study_on_full_moon',
        },
        'revealedDescription': 'Study during a full moon',
        'rewards': {
          'points': 100,
        },
      },

      {
        'id': 'the_collector',
        'name': 'The Collector',
        'description': '???',
        'category': 'secret',
        'icon': '🎁',
        'points': 1000,
        'rarity': 'legendary',
        'imageUrl': 'achievements/the_collector.png',
        'isSecret': true,
        'unlockCriteria': {
          'type': 'unlock_all_achievements',
        },
        'revealedDescription': 'Unlock all other achievements',
        'rewards': {
          'points': 1000,
          'badge': 'The Collector',
          'specialReward': 'Ultimate achievement badge + special avatar',
        },
      },
    ];
  }
}
