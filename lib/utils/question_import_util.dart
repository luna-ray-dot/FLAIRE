import 'dart:convert';
import 'dart:io';
import 'package:xml/xml.dart';
import 'package:flaire/models/exam.dart';

/// Question Import Utility
/// Handles importing questions from CSV, Excel, and QTI formats
class QuestionImportUtil {
  /// Import questions from CSV file
  /// Expected CSV format:
  /// type,question,correctAnswer,options,points,explanation
  static Future<List<ExamQuestion>> importFromCSV(File file) async {
    try {
      final contents = await file.readAsString();
      final lines = const LineSplitter().convert(contents);

      if (lines.isEmpty) {
        throw Exception('CSV file is empty');
      }

      final questions = <ExamQuestion>[];

      // Skip header row
      for (var i = 1; i < lines.length; i++) {
        final line = lines[i].trim();
        if (line.isEmpty) continue;

        try {
          final question = _parseCSVLine(line, i + 1);
          if (question != null) {
            questions.add(question);
          }
        } catch (e) {
          throw Exception('Error parsing line $i: $e');
        }
      }

      return questions;
    } catch (e) {
      throw Exception('Failed to import CSV: $e');
    }
  }

  /// Parse a single CSV line into an ExamQuestion
  static ExamQuestion? _parseCSVLine(String line, int lineNumber) {
    // Parse CSV line (handle quoted values with commas)
    final fields = _parseCSVFields(line);

    if (fields.length < 3) {
      throw Exception(
          'Line $lineNumber: Insufficient fields (need at least type, question, correctAnswer)');
    }

    final type = fields[0].trim().toLowerCase();
    final questionText = fields[1].trim();
    final correctAnswer = fields[2].trim();
    final options = fields.length > 3 ? fields[3].split('|') : <String>[];
    final points = fields.length > 4 ? int.tryParse(fields[4]) ?? 1 : 1;
    final explanation = fields.length > 5 ? fields[5].trim() : '';

    // Base parameters for all questions
    final baseParams = {
      'id': '',
      'type': '',
      'question': questionText,
      'options': <String>[],
      'correctAnswer': correctAnswer,
      'points': points,
      'difficulty': 'medium',
      'topic': '',
      'explanation': explanation,
      'hints': <String>[],
    };

    // Create question based on type
    switch (type) {
      case 'multiple_choice':
      case 'multiple choice':
      case 'mc':
        if (options.length < 2) {
          throw Exception(
              'Line $lineNumber: Multiple choice questions need at least 2 options');
        }
        return ExamQuestion(
          id: baseParams['id'] as String,
          type: 'multiple_choice',
          question: baseParams['question'] as String,
          options: options,
          correctAnswer: baseParams['correctAnswer'] as String,
          points: baseParams['points'] as int,
          difficulty: baseParams['difficulty'] as String,
          topic: baseParams['topic'] as String,
          explanation: baseParams['explanation'] as String,
          hints: baseParams['hints'] as List<String>,
        );

      case 'true_false':
      case 'true/false':
      case 'tf':
        return ExamQuestion(
          id: baseParams['id'] as String,
          type: 'true_false',
          question: baseParams['question'] as String,
          options: ['True', 'False'],
          correctAnswer: baseParams['correctAnswer'] as String,
          points: baseParams['points'] as int,
          difficulty: baseParams['difficulty'] as String,
          topic: baseParams['topic'] as String,
          explanation: baseParams['explanation'] as String,
          hints: baseParams['hints'] as List<String>,
        );

      case 'fill_blank':
      case 'fill in the blank':
      case 'fill':
        return ExamQuestion(
          id: baseParams['id'] as String,
          type: 'fill_blank',
          question: baseParams['question'] as String,
          options: [],
          correctAnswer: baseParams['correctAnswer'] as String,
          points: baseParams['points'] as int,
          difficulty: baseParams['difficulty'] as String,
          topic: baseParams['topic'] as String,
          explanation: baseParams['explanation'] as String,
          hints: baseParams['hints'] as List<String>,
        );

      case 'short_answer':
      case 'short answer':
      case 'sa':
        return ExamQuestion(
          id: baseParams['id'] as String,
          type: 'short_answer',
          question: baseParams['question'] as String,
          options: [],
          correctAnswer: baseParams['correctAnswer'] as String,
          points: baseParams['points'] as int,
          difficulty: baseParams['difficulty'] as String,
          topic: baseParams['topic'] as String,
          explanation: baseParams['explanation'] as String,
          hints: baseParams['hints'] as List<String>,
        );

      case 'essay':
        final keyPoints = options.isNotEmpty ? options : <String>[];
        return ExamQuestion(
          id: baseParams['id'] as String,
          type: 'essay',
          question: baseParams['question'] as String,
          options: [],
          correctAnswer: baseParams['correctAnswer'] as String,
          points: baseParams['points'] as int,
          difficulty: baseParams['difficulty'] as String,
          topic: baseParams['topic'] as String,
          explanation: baseParams['explanation'] as String,
          hints: baseParams['hints'] as List<String>,
          keyPoints: keyPoints,
          minWords: 150,
          maxWords: 500,
        );

      case 'code':
      case 'coding':
        return ExamQuestion(
          id: baseParams['id'] as String,
          type: 'code',
          question: baseParams['question'] as String,
          options: [],
          correctAnswer: baseParams['correctAnswer'] as String,
          points: baseParams['points'] as int,
          difficulty: baseParams['difficulty'] as String,
          topic: baseParams['topic'] as String,
          explanation: baseParams['explanation'] as String,
          hints: baseParams['hints'] as List<String>,
          programmingLanguage: 'python',
        );

      case 'math':
      case 'mathematics':
        return ExamQuestion(
          id: baseParams['id'] as String,
          type: 'math',
          question: baseParams['question'] as String,
          options: [],
          correctAnswer: baseParams['correctAnswer'] as String,
          points: baseParams['points'] as int,
          difficulty: baseParams['difficulty'] as String,
          topic: baseParams['topic'] as String,
          explanation: baseParams['explanation'] as String,
          hints: baseParams['hints'] as List<String>,
        );

      case 'matching':
        final pairs = <Map<String, String>>[];
        for (var i = 0; i < options.length; i += 2) {
          if (i + 1 < options.length) {
            pairs.add({'term': options[i], 'definition': options[i + 1]});
          }
        }
        return ExamQuestion(
          id: baseParams['id'] as String,
          type: 'matching',
          question: baseParams['question'] as String,
          options: [],
          correctAnswer: baseParams['correctAnswer'] as String,
          points: baseParams['points'] as int,
          difficulty: baseParams['difficulty'] as String,
          topic: baseParams['topic'] as String,
          explanation: baseParams['explanation'] as String,
          hints: baseParams['hints'] as List<String>,
          matchingPairs: pairs.isNotEmpty ? pairs.first : null,
          matchingOptions: options,
        );

      default:
        throw Exception('Line $lineNumber: Unknown question type "$type"');
    }
  }

  /// Parse CSV fields (handle quoted values with commas)
  static List<String> _parseCSVFields(String line) {
    final fields = <String>[];
    var currentField = StringBuffer();
    var inQuotes = false;

    for (var i = 0; i < line.length; i++) {
      final char = line[i];

      if (char == '"') {
        inQuotes = !inQuotes;
      } else if (char == ',' && !inQuotes) {
        fields.add(currentField.toString().trim());
        currentField.clear();
      } else {
        currentField.write(char);
      }
    }

    fields.add(currentField.toString().trim());
    return fields;
  }

  /// Import questions from QTI XML file
  /// Supports QTI 2.1 format
  static Future<List<ExamQuestion>> importFromQTI(File file) async {
    try {
      final contents = await file.readAsString();
      final document = XmlDocument.parse(contents);

      final questions = <ExamQuestion>[];
      final items = document.findAllElements('item');

      for (var i = 0; i < items.length; i++) {
        try {
          final question = _parseQTIItem(items.elementAt(i), i);
          if (question != null) {
            questions.add(question);
          }
        } catch (e) {
          throw Exception('Error parsing QTI item ${i + 1}: $e');
        }
      }

      return questions;
    } catch (e) {
      throw Exception('Failed to import QTI: $e');
    }
  }

  /// Parse a single QTI item into an ExamQuestion
  static ExamQuestion? _parseQTIItem(XmlElement item, int index) {
    final identifier = item.getAttribute('identifier') ?? 'q$index';

    // Get question text
    final itemBody = item.findElements('itemBody').firstOrNull;
    if (itemBody == null) {
      throw Exception('Item $identifier: Missing itemBody');
    }

    final questionText = _extractText(itemBody);

    // Get correct response
    final responseDeclaration =
        item.findElements('responseDeclaration').firstOrNull;
    final correctResponse =
        responseDeclaration?.findElements('correctResponse').firstOrNull;
    final correctAnswer =
        correctResponse != null ? _extractText(correctResponse) : '';

    // Base parameters for all questions
    final baseParams = {
      'id': '',
      'question': questionText,
      'correctAnswer': correctAnswer,
      'explanation': '',
      'difficulty': 'medium',
      'topic': '',
      'hints': <String>[],
    };

    // Determine question type based on interaction type
    final interaction = itemBody.findElements('*Interaction').firstOrNull;
    if (interaction == null) {
      throw Exception('Item $identifier: No interaction found');
    }

    final interactionType = interaction.name.local;

    switch (interactionType) {
      case 'choiceInteraction':
        final simpleChoices = interaction.findElements('simpleChoice');
        final options =
            simpleChoices.map((choice) => _extractText(choice)).toList();

        return ExamQuestion(
          id: baseParams['id'] as String,
          type: 'multiple_choice',
          question: baseParams['question'] as String,
          options: options,
          correctAnswer: baseParams['correctAnswer'] as String,
          points: 1,
          difficulty: baseParams['difficulty'] as String,
          topic: baseParams['topic'] as String,
          explanation: baseParams['explanation'] as String,
          hints: baseParams['hints'] as List<String>,
        );

      case 'textEntryInteraction':
        return ExamQuestion(
          id: baseParams['id'] as String,
          type: 'fill_blank',
          question: baseParams['question'] as String,
          options: [],
          correctAnswer: baseParams['correctAnswer'] as String,
          points: 1,
          difficulty: baseParams['difficulty'] as String,
          topic: baseParams['topic'] as String,
          explanation: baseParams['explanation'] as String,
          hints: baseParams['hints'] as List<String>,
        );

      case 'extendedTextInteraction':
        final expectedLength = interaction.getAttribute('expectedLength');
        final isEssay =
            expectedLength != null && (int.tryParse(expectedLength) ?? 0) > 200;

        return ExamQuestion(
          id: baseParams['id'] as String,
          type: isEssay ? 'essay' : 'short_answer',
          question: baseParams['question'] as String,
          options: [],
          correctAnswer: baseParams['correctAnswer'] as String,
          points: isEssay ? 5 : 2,
          difficulty: baseParams['difficulty'] as String,
          topic: baseParams['topic'] as String,
          explanation: baseParams['explanation'] as String,
          hints: baseParams['hints'] as List<String>,
          minWords: isEssay ? 150 : 0,
          maxWords: isEssay ? 500 : 100,
        );

      case 'matchInteraction':
        final simpleAssociableChoices =
            interaction.findElements('simpleAssociableChoice');
        final pairs = <Map<String, String>>[];
        final matchingOptionsList = <String>[];

        for (var i = 0; i < simpleAssociableChoices.length; i += 2) {
          if (i + 1 < simpleAssociableChoices.length) {
            final term = _extractText(simpleAssociableChoices.elementAt(i));
            final definition =
                _extractText(simpleAssociableChoices.elementAt(i + 1));
            pairs.add({'term': term, 'definition': definition});
            matchingOptionsList.addAll([term, definition]);
          }
        }

        return ExamQuestion(
          id: baseParams['id'] as String,
          type: 'matching',
          question: baseParams['question'] as String,
          options: [],
          correctAnswer: baseParams['correctAnswer'] as String,
          points: pairs.length,
          difficulty: baseParams['difficulty'] as String,
          topic: baseParams['topic'] as String,
          explanation: baseParams['explanation'] as String,
          hints: baseParams['hints'] as List<String>,
          matchingPairs: pairs.isNotEmpty ? pairs.first : null,
          matchingOptions: matchingOptionsList,
        );

      default:
        // Default to short answer for unknown types
        return ExamQuestion(
          id: baseParams['id'] as String,
          type: 'short_answer',
          question: baseParams['question'] as String,
          options: [],
          correctAnswer: baseParams['correctAnswer'] as String,
          points: 1,
          difficulty: baseParams['difficulty'] as String,
          topic: baseParams['topic'] as String,
          explanation: baseParams['explanation'] as String,
          hints: baseParams['hints'] as List<String>,
        );
    }
  }

  /// Extract text content from XML element
  static String _extractText(XmlElement element) {
    final buffer = StringBuffer();
    for (var node in element.children) {
      if (node is XmlText) {
        buffer.write(node.text);
      } else if (node is XmlElement) {
        buffer.write(_extractText(node));
      }
    }
    return buffer.toString().trim();
  }

  /// Export questions to CSV format
  static String exportToCSV(List<ExamQuestion> questions) {
    final buffer = StringBuffer();

    // Header row
    buffer.writeln('type,question,correctAnswer,options,points,explanation');

    // Data rows
    for (var question in questions) {
      final type = question.type;
      final questionText = _escapeCSV(question.question);
      final correctAnswer = _escapeCSV(question.correctAnswer);
      final options = question.options.join('|');
      final points = question.points.toString();
      final explanation = _escapeCSV(question.explanation);

      buffer.writeln(
          '$type,$questionText,$correctAnswer,$options,$points,$explanation');
    }

    return buffer.toString();
  }

  /// Escape CSV field (add quotes if contains comma, quote, or newline)
  static String _escapeCSV(String value) {
    if (value.contains(',') || value.contains('"') || value.contains('\n')) {
      return '"${value.replaceAll('"', '""')}"';
    }
    return value;
  }

  /// Validate imported questions
  static List<String> validateQuestions(List<ExamQuestion> questions) {
    final errors = <String>[];

    for (var i = 0; i < questions.length; i++) {
      final question = questions[i];
      final lineNumber = i + 1;

      if (question.question.trim().isEmpty) {
        errors.add('Question $lineNumber: Question text is empty');
      }

      if (question.correctAnswer.trim().isEmpty) {
        errors.add('Question $lineNumber: Correct answer is empty');
      }

      if (question.type == 'multiple_choice' && question.options.length < 2) {
        errors.add(
            'Question $lineNumber: Multiple choice needs at least 2 options');
      }

      if (question.points <= 0) {
        errors.add('Question $lineNumber: Points must be greater than 0');
      }
    }

    return errors;
  }

  /// Create a sample CSV template
  static String createCSVTemplate() {
    return '''type,question,correctAnswer,options,points,explanation
multiple_choice,What is 2+2?,4,2|3|4|5,1,Basic addition
true_false,The Earth is flat.,False,True|False,1,The Earth is round
fill_blank,The capital of France is ___.,Paris,,1,Paris is the capital
short_answer,Explain photosynthesis.,Process by which plants convert sunlight to energy,,2,Plants use chlorophyll
essay,Discuss the causes of World War I.,Various factors including alliances and imperialism,nationalism|militarism|alliances,5,Multiple complex causes
code,Write a function to reverse a string.,def reverse(s): return s[::-1],,3,Python string slicing
math,Solve for x: 2x + 5 = 15,5,,2,Subtract 5 then divide by 2
matching,Match terms to definitions,Countries-Capitals,France|Paris|Italy|Rome,4,European capitals''';
  }
}
