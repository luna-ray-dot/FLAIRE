import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flaire/data/seed_data/flashcard_decks_seed.dart';
import 'package:flaire/data/seed_data/exams_seed.dart';
import 'package:flaire/data/seed_data/achievements_seed.dart';
import 'package:flaire/data/seed_data/ai_conversation_templates_seed.dart';

/// Database seeding service
/// Seeds Firestore with initial content (flashcards, exams, achievements, AI templates)
class DatabaseSeeder {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Seed all collections
  Future<Map<String, dynamic>> seedAll({
    bool seedFlashcards = true,
    bool seedExams = true,
    bool seedAchievements = true,
    bool seedAiTemplates = true,
    bool overwrite = false,
  }) async {
    final results = {
      'flashcards': {'success': false, 'count': 0, 'error': null},
      'exams': {'success': false, 'count': 0, 'error': null},
      'achievements': {'success': false, 'count': 0, 'error': null},
      'ai_templates': {'success': false, 'count': 0, 'error': null},
    };

    try {
      // Seed flashcard decks
      if (seedFlashcards) {
        try {
          final count = await seedFlashcardDecks(overwrite: overwrite);
          results['flashcards'] = {
            'success': true,
            'count': count,
            'error': null
          };
          print('✅ Seeded $count flashcard decks');
        } catch (e) {
          results['flashcards'] = {
            'success': false,
            'count': 0,
            'error': e.toString()
          };
          print('❌ Flashcard seeding failed: $e');
        }
      }

      // Seed exams
      if (seedExams) {
        try {
          final count = await seedExamTemplates(overwrite: overwrite);
          results['exams'] = {'success': true, 'count': count, 'error': null};
          print('✅ Seeded $count exam templates');
        } catch (e) {
          results['exams'] = {
            'success': false,
            'count': 0,
            'error': e.toString()
          };
          print('❌ Exam seeding failed: $e');
        }
      }

      // Seed achievements
      if (seedAchievements) {
        try {
          final count = await seedAchievementsData(overwrite: overwrite);
          results['achievements'] = {
            'success': true,
            'count': count,
            'error': null
          };
          print('✅ Seeded $count achievements');
        } catch (e) {
          results['achievements'] = {
            'success': false,
            'count': 0,
            'error': e.toString()
          };
          print('❌ Achievement seeding failed: $e');
        }
      }

      // Seed AI conversation templates
      if (seedAiTemplates) {
        try {
          final count = await seedAiConversationTemplates(overwrite: overwrite);
          results['ai_templates'] = {
            'success': true,
            'count': count,
            'error': null
          };
          print('✅ Seeded $count AI conversation templates');
        } catch (e) {
          results['ai_templates'] = {
            'success': false,
            'count': 0,
            'error': e.toString()
          };
          print('❌ AI template seeding failed: $e');
        }
      }

      return results;
    } catch (e) {
      print('❌ Seeding process failed: $e');
      rethrow;
    }
  }

  /// Seed flashcard decks
  Future<int> seedFlashcardDecks({bool overwrite = false}) async {
    final decks = FlashcardDecksSeed.getFlashcardDecks();
    int count = 0;

    for (final deck in decks) {
      final deckId = deck['id'] as String;
      final deckRef = _firestore.collection('flashcard_decks').doc(deckId);

      // Check if deck already exists
      if (!overwrite) {
        final snapshot = await deckRef.get();
        if (snapshot.exists) {
          print('⏭️  Skipping existing deck: ${deck['name']}');
          continue;
        }
      }

      // Prepare deck data
      final deckData = Map<String, dynamic>.from(deck);

      // Add metadata
      deckData['createdAt'] = FieldValue.serverTimestamp();
      deckData['updatedAt'] = FieldValue.serverTimestamp();
      deckData['version'] = 1;
      deckData['isActive'] = true;
      deckData['downloadCount'] = 0;
      deckData['averageRating'] = 0.0;
      deckData['ratingCount'] = 0;

      // Extract cards and store separately
      final cards = deckData.remove('cards') as List<dynamic>;

      // Write deck document
      await deckRef.set(deckData);

      // Write cards as subcollection
      final batch = _firestore.batch();
      int cardIndex = 0;

      for (final card in cards) {
        final cardData =
            Map<String, dynamic>.from(card as Map<String, dynamic>);
        cardData['deckId'] = deckId;
        cardData['order'] = cardIndex;
        cardData['createdAt'] = FieldValue.serverTimestamp();

        final cardId = 'card_${deckId}_$cardIndex';
        final cardRef = deckRef.collection('cards').doc(cardId);
        batch.set(cardRef, cardData);

        cardIndex++;
      }

      await batch.commit();
      count++;
      print('📚 Seeded deck: ${deck['name']} (${cards.length} cards)');
    }

    return count;
  }

  /// Seed exam templates
  Future<int> seedExamTemplates({bool overwrite = false}) async {
    final exams = ExamsSeed.getExams();
    int count = 0;

    for (final exam in exams) {
      final examId = exam['id'] as String;
      final examRef = _firestore.collection('exam_templates').doc(examId);

      // Check if exam already exists
      if (!overwrite) {
        final snapshot = await examRef.get();
        if (snapshot.exists) {
          print('⏭️  Skipping existing exam: ${exam['name']}');
          continue;
        }
      }

      // Prepare exam data
      final examData = Map<String, dynamic>.from(exam);

      // Add metadata
      examData['createdAt'] = FieldValue.serverTimestamp();
      examData['updatedAt'] = FieldValue.serverTimestamp();
      examData['version'] = 1;
      examData['isActive'] = true;
      examData['attemptCount'] = 0;
      examData['averageScore'] = 0.0;

      // Extract questions and store separately
      final questions = examData.remove('questions') as List<dynamic>;

      // Write exam document
      await examRef.set(examData);

      // Write questions as subcollection
      final batch = _firestore.batch();
      int questionIndex = 0;

      for (final question in questions) {
        final questionData =
            Map<String, dynamic>.from(question as Map<String, dynamic>);
        questionData['examId'] = examId;
        questionData['order'] = questionIndex;

        final questionId = 'q_${examId}_$questionIndex';
        final questionRef = examRef.collection('questions').doc(questionId);
        batch.set(questionRef, questionData);

        questionIndex++;
      }

      await batch.commit();
      count++;
      print('📝 Seeded exam: ${exam['name']} (${questions.length} questions)');
    }

    return count;
  }

  /// Seed achievements
  Future<int> seedAchievementsData({bool overwrite = false}) async {
    final achievements = AchievementsSeed.getAchievements();
    int count = 0;

    final batch = _firestore.batch();

    for (final achievement in achievements) {
      final achievementId = achievement['id'] as String;
      final achievementRef =
          _firestore.collection('achievements').doc(achievementId);

      // Check if achievement already exists
      if (!overwrite) {
        final snapshot = await achievementRef.get();
        if (snapshot.exists) {
          print('⏭️  Skipping existing achievement: ${achievement['name']}');
          continue;
        }
      }

      // Prepare achievement data
      final achievementData = Map<String, dynamic>.from(achievement);

      // Add metadata
      achievementData['createdAt'] = FieldValue.serverTimestamp();
      achievementData['updatedAt'] = FieldValue.serverTimestamp();
      achievementData['version'] = 1;
      achievementData['isActive'] = true;
      achievementData['unlockCount'] = 0;

      batch.set(achievementRef, achievementData);
      count++;
    }

    await batch.commit();
    print('🏆 Seeded $count achievements');

    return count;
  }

  /// Seed AI conversation templates
  Future<int> seedAiConversationTemplates({bool overwrite = false}) async {
    final templates = AiConversationTemplatesSeed.getConversationTemplates();
    int count = 0;

    final batch = _firestore.batch();

    for (final template in templates) {
      final templateId = template['id'] as String;
      final templateRef =
          _firestore.collection('ai_conversation_templates').doc(templateId);

      // Check if template already exists
      if (!overwrite) {
        final snapshot = await templateRef.get();
        if (snapshot.exists) {
          print('⏭️  Skipping existing AI template: ${template['title']}');
          continue;
        }
      }

      // Prepare template data
      final templateData = Map<String, dynamic>.from(template);

      // Add metadata
      templateData['createdAt'] = FieldValue.serverTimestamp();
      templateData['updatedAt'] = FieldValue.serverTimestamp();
      templateData['version'] = 1;
      templateData['isActive'] = true;
      templateData['useCount'] = 0;

      batch.set(templateRef, templateData);
      count++;
    }

    await batch.commit();
    print('🤖 Seeded $count AI conversation templates');

    return count;
  }

  /// Seed helper prompts and quick tips
  Future<void> seedAiHelpers({bool overwrite = false}) async {
    // Seed subject prompts
    final prompts = AiConversationTemplatesSeed.getSubjectPrompts();
    final promptsRef =
        _firestore.collection('ai_helpers').doc('subject_prompts');

    if (overwrite || !(await promptsRef.get()).exists) {
      await promptsRef.set({
        'prompts': prompts,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      print('💡 Seeded subject prompts');
    }

    // Seed quick tips
    final tips = AiConversationTemplatesSeed.getQuickTips();
    final tipsRef = _firestore.collection('ai_helpers').doc('quick_tips');

    if (overwrite || !(await tipsRef.get()).exists) {
      await tipsRef.set({
        'tips': tips,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      print('💡 Seeded quick tips');
    }
  }

  /// Clear all seeded data (for testing)
  Future<void> clearAllSeededData() async {
    print('⚠️  Clearing all seeded data...');

    // Clear flashcard decks
    final deckSnapshot = await _firestore.collection('flashcard_decks').get();
    for (final doc in deckSnapshot.docs) {
      // Delete cards subcollection
      final cardsSnapshot = await doc.reference.collection('cards').get();
      for (final cardDoc in cardsSnapshot.docs) {
        await cardDoc.reference.delete();
      }
      // Delete deck
      await doc.reference.delete();
    }
    print('🗑️  Cleared flashcard decks');

    // Clear exam templates
    final examSnapshot = await _firestore.collection('exam_templates').get();
    for (final doc in examSnapshot.docs) {
      // Delete questions subcollection
      final questionsSnapshot =
          await doc.reference.collection('questions').get();
      for (final questionDoc in questionsSnapshot.docs) {
        await questionDoc.reference.delete();
      }
      // Delete exam
      await doc.reference.delete();
    }
    print('🗑️  Cleared exam templates');

    // Clear achievements
    final achievementSnapshot =
        await _firestore.collection('achievements').get();
    for (final doc in achievementSnapshot.docs) {
      await doc.reference.delete();
    }
    print('🗑️  Cleared achievements');

    // Clear AI templates
    final aiSnapshot =
        await _firestore.collection('ai_conversation_templates').get();
    for (final doc in aiSnapshot.docs) {
      await doc.reference.delete();
    }
    print('🗑️  Cleared AI conversation templates');

    // Clear AI helpers
    final helpersSnapshot = await _firestore.collection('ai_helpers').get();
    for (final doc in helpersSnapshot.docs) {
      await doc.reference.delete();
    }
    print('🗑️  Cleared AI helpers');

    print('✅ All seeded data cleared');
  }

  /// Get seeding status
  Future<Map<String, int>> getSeedingStatus() async {
    final status = <String, int>{};

    // Count flashcard decks
    final deckSnapshot = await _firestore.collection('flashcard_decks').get();
    status['flashcard_decks'] = deckSnapshot.size;

    // Count exam templates
    final examSnapshot = await _firestore.collection('exam_templates').get();
    status['exam_templates'] = examSnapshot.size;

    // Count achievements
    final achievementSnapshot =
        await _firestore.collection('achievements').get();
    status['achievements'] = achievementSnapshot.size;

    // Count AI templates
    final aiSnapshot =
        await _firestore.collection('ai_conversation_templates').get();
    status['ai_templates'] = aiSnapshot.size;

    return status;
  }

  /// Verify seed data integrity
  Future<Map<String, bool>> verifySeedData() async {
    final verification = <String, bool>{};

    try {
      // Verify flashcard decks
      final deckSnapshot =
          await _firestore.collection('flashcard_decks').limit(1).get();
      if (deckSnapshot.docs.isNotEmpty) {
        final firstDeck = deckSnapshot.docs.first;
        final cardsSnapshot =
            await firstDeck.reference.collection('cards').limit(1).get();
        verification['flashcard_decks'] = cardsSnapshot.docs.isNotEmpty;
      } else {
        verification['flashcard_decks'] = false;
      }

      // Verify exam templates
      final examSnapshot =
          await _firestore.collection('exam_templates').limit(1).get();
      if (examSnapshot.docs.isNotEmpty) {
        final firstExam = examSnapshot.docs.first;
        final questionsSnapshot =
            await firstExam.reference.collection('questions').limit(1).get();
        verification['exam_templates'] = questionsSnapshot.docs.isNotEmpty;
      } else {
        verification['exam_templates'] = false;
      }

      // Verify achievements
      final achievementSnapshot =
          await _firestore.collection('achievements').limit(1).get();
      verification['achievements'] = achievementSnapshot.docs.isNotEmpty;

      // Verify AI templates
      final aiSnapshot = await _firestore
          .collection('ai_conversation_templates')
          .limit(1)
          .get();
      verification['ai_templates'] = aiSnapshot.docs.isNotEmpty;

      return verification;
    } catch (e) {
      print('❌ Verification failed: $e');
      return {
        'flashcard_decks': false,
        'exam_templates': false,
        'achievements': false,
        'ai_templates': false,
      };
    }
  }
}
