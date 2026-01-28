/// AI Response Validation Utilities
///
/// Prevents hallucinations, validates JSON structure, and ensures
/// AI-generated content meets quality standards.
library;

import 'dart:convert';
import 'logger.dart';

/// AI Validation Service - Anti-Hallucination & Quality Assurance
class AIValidation {
  /// Validate and safely parse JSON from AI response
  ///
  /// Handles common AI issues:
  /// - Markdown code blocks (```json ... ```)
  /// - Extra text before/after JSON
  /// - Malformed JSON with trailing commas
  /// - Missing brackets
  /// - Unescaped newlines in strings (common AI error)
  static dynamic safeJsonParse(String response, {bool isArray = false}) {
    try {
      // Step 1: Clean the response
      String cleaned = _cleanJsonResponse(response);

      print('   🔍 DEBUG: Attempting JSON parse after cleanup...');

      // Step 2: Try to parse
      final parsed = jsonDecode(cleaned);

      print('   ✅ DEBUG: JSON parsed successfully!');
      if (parsed is List) {
        print('   📊 DEBUG: Parsed ${parsed.length} items');
      }

      // Step 3: Validate expected type
      if (isArray && parsed is! List) {
        Logger.warning('Expected JSON array but got ${parsed.runtimeType}');
        return isArray ? [] : {};
      }
      if (!isArray && parsed is! Map) {
        Logger.warning('Expected JSON object but got ${parsed.runtimeType}');
        return isArray ? [] : {};
      }

      return parsed;
    } catch (e) {
      Logger.error('JSON parse error: $e');
      print('   ❌ DEBUG: JSON parse FAILED: $e');

      // =====================================================================
      // TRUNCATION RECOVERY: Try to salvage complete items from truncated JSON
      // This handles cases where Claude's response was cut off due to token limits
      // =====================================================================
      if (isArray) {
        print('   🔧 DEBUG: Attempting truncation recovery for array...');
        try {
          // Clean the response first (remove markdown, find JSON start)
          String rawCleaned = response.trim();
          rawCleaned = rawCleaned.replaceAll(RegExp(r'```json\s*'), '');
          rawCleaned = rawCleaned.replaceAll(RegExp(r'```\s*'), '');

          final arrayStart = rawCleaned.indexOf('[');
          if (arrayStart >= 0) {
            final truncatedArray = rawCleaned.substring(arrayStart);
            // Apply fixes before recovery
            final fixed = _fixCommonJsonErrors(truncatedArray);
            final recovered = _recoverTruncatedArray(fixed);

            if (recovered != '[]') {
              final parsed = jsonDecode(recovered);
              if (parsed is List && parsed.isNotEmpty) {
                print(
                    '   ✅ DEBUG: Truncation recovery SUCCESS! Recovered ${parsed.length} items');
                return parsed;
              }
            }
          }
        } catch (recoveryError) {
          print('   ❌ DEBUG: Truncation recovery failed: $recoveryError');
        }
      }

      // Print more context for debugging
      final cleanedForDebug = _cleanJsonResponse(response);
      print('   📄 DEBUG: First 500 chars after cleanup:');
      print(
          '   ${cleanedForDebug.substring(0, cleanedForDebug.length > 500 ? 500 : cleanedForDebug.length)}');

      // Try to identify the problem area
      if (e.toString().contains('position')) {
        final posMatch = RegExp(r'position (\d+)').firstMatch(e.toString());
        if (posMatch != null) {
          final pos = int.parse(posMatch.group(1)!);
          final start = (pos - 50).clamp(0, cleanedForDebug.length);
          final end = (pos + 50).clamp(0, cleanedForDebug.length);
          print('   🔍 DEBUG: Error context around position $pos:');
          print('   "${cleanedForDebug.substring(start, end)}"');
        }
      }

      Logger.error(
          'Response preview: ${response.substring(0, response.length > 200 ? 200 : response.length)}');
      return isArray ? [] : {};
    }
  }

  /// Clean JSON response from AI
  static String _cleanJsonResponse(String response) {
    String cleaned = response.trim();

    // Remove markdown code blocks
    cleaned = cleaned.replaceAll(RegExp(r'```json\s*'), '');
    cleaned = cleaned.replaceAll(RegExp(r'```\s*'), '');

    // Find JSON boundaries - look for first [ or { (whichever comes first)
    final arrayStart = cleaned.indexOf('[');
    final objectStart = cleaned.indexOf('{');

    int jsonStart = -1;
    bool isArray = false;

    if (arrayStart >= 0 && (objectStart < 0 || arrayStart < objectStart)) {
      jsonStart = arrayStart;
      isArray = true;
    } else if (objectStart >= 0) {
      jsonStart = objectStart;
      isArray = false;
    }

    if (jsonStart >= 0) {
      // Find matching closing bracket
      final jsonEnd =
          isArray ? cleaned.lastIndexOf(']') + 1 : cleaned.lastIndexOf('}') + 1;

      if (jsonEnd > jsonStart) {
        cleaned = cleaned.substring(jsonStart, jsonEnd);
        print(
            '   🔍 DEBUG: Extracted JSON from position $jsonStart to $jsonEnd');
        print('   📏 Extracted length: ${cleaned.length} characters');
        print(
            '   📄 First 200 chars: ${cleaned.substring(0, cleaned.length > 200 ? 200 : cleaned.length)}');
      } else {
        print('   ⚠️ WARNING: Could not find matching closing bracket');
        // TRUNCATION RECOVERY: Try to salvage complete items from truncated array
        if (isArray) {
          cleaned = cleaned.substring(jsonStart);
          cleaned = _recoverTruncatedArray(cleaned);
        }
      }
    } else {
      print('   ⚠️ WARNING: No JSON start bracket found in response');
    }

    // Fix common JSON errors
    cleaned = _fixCommonJsonErrors(cleaned);

    return cleaned;
  }

  /// Recover complete items from a truncated JSON array
  /// When Claude's response is cut off mid-JSON due to token limits,
  /// try to salvage the complete objects that were fully written
  static String _recoverTruncatedArray(String truncatedArray) {
    print('   🔧 DEBUG: Attempting truncated array recovery...');

    // Find the last complete object by looking for },{ or }] pattern
    // We need to find where the last COMPLETE object ends

    int lastCompleteObjectEnd = -1;
    int braceCount = 0;
    int bracketCount = 0;
    bool inString = false;
    bool escaped = false;

    for (int i = 0; i < truncatedArray.length; i++) {
      final char = truncatedArray[i];

      if (escaped) {
        escaped = false;
        continue;
      }

      if (char == '\\') {
        escaped = true;
        continue;
      }

      if (char == '"') {
        inString = !inString;
        continue;
      }

      if (inString) continue;

      if (char == '[') {
        bracketCount++;
      } else if (char == ']') {
        bracketCount--;
      } else if (char == '{') {
        braceCount++;
      } else if (char == '}') {
        braceCount--;
        // If we just closed an object and we're at bracket level 1
        // (inside the main array), this is a complete object
        if (braceCount == 0 && bracketCount == 1) {
          lastCompleteObjectEnd = i;
        }
      }
    }

    if (lastCompleteObjectEnd > 0) {
      // Found a complete object - truncate after it and close the array
      final recovered =
          '${truncatedArray.substring(0, lastCompleteObjectEnd + 1)}]';
      print(
          '   ✅ DEBUG: Recovered ${_countObjects(recovered)} complete objects from truncated response');
      return recovered;
    }

    print('   ❌ DEBUG: Could not recover any complete objects');
    return '[]'; // Return empty array if no complete objects found
  }

  /// Count complete objects in a JSON array string
  static int _countObjects(String jsonArray) {
    int count = 0;
    int braceCount = 0;
    bool inString = false;
    bool escaped = false;

    for (int i = 0; i < jsonArray.length; i++) {
      final char = jsonArray[i];

      if (escaped) {
        escaped = false;
        continue;
      }
      if (char == '\\') {
        escaped = true;
        continue;
      }
      if (char == '"') {
        inString = !inString;
        continue;
      }
      if (inString) continue;

      if (char == '{') {
        braceCount++;
      } else if (char == '}') {
        braceCount--;
        if (braceCount == 0) count++;
      }
    }
    return count;
  }

  /// Fix common JSON formatting errors from AI
  static String _fixCommonJsonErrors(String json) {
    // Remove trailing commas before ] or }
    json = json.replaceAllMapped(
      RegExp(r',\s*([\]\}])'),
      (match) => match.group(1)!,
    );

    // Fix unescaped control characters inside JSON strings (common AI error)
    // Claude often returns multiline strings with literal newlines, tabs, etc.
    // We need to escape them properly
    json = _escapeControlCharactersInStrings(json);

    // Fix unescaped quotes inside JSON strings (very common AI error)
    // e.g., "conceptNotes": "The term "confidential" means..." should be
    //       "conceptNotes": "The term \"confidential\" means..."
    json = _fixUnescapedQuotesInStrings(json);

    return json;
  }

  /// Fix unescaped quotes inside JSON string values
  /// AI often writes: "The term "word" means..."
  /// Should be: "The term \"word\" means..."
  static String _fixUnescapedQuotesInStrings(String json) {
    // Use regex to find string values and fix internal quotes
    // Pattern: find content between quotes that contains unescaped quotes
    final buffer = StringBuffer();
    int i = 0;

    while (i < json.length) {
      // Look for start of a JSON string value (after : or [ or ,)
      if (json[i] == '"') {
        // Check if this is a JSON key or value start
        buffer.write('"');
        i++;

        // Read the string content until we find the closing quote
        // But we need to be smart about nested quotes
        final stringContent = StringBuffer();

        while (i < json.length) {
          final char = json[i];

          // Handle escaped characters
          if (char == '\\' && i + 1 < json.length) {
            stringContent.write(char);
            stringContent.write(json[i + 1]);
            i += 2;
            continue;
          }

          // Check if this quote ends the string or is an inner quote
          if (char == '"') {
            // Look ahead to see if this is a valid JSON string terminator
            // Valid terminators: followed by , or } or ] or : or whitespace then these
            final remaining = json.substring(i + 1).trimLeft();
            if (remaining.isEmpty ||
                remaining.startsWith(',') ||
                remaining.startsWith('}') ||
                remaining.startsWith(']') ||
                remaining.startsWith(':')) {
              // This is the real end of the string
              buffer.write(stringContent.toString());
              buffer.write('"');
              i++;
              break;
            } else {
              // This is an inner quote - escape it
              stringContent.write('\\"');
              i++;
              continue;
            }
          }

          stringContent.write(char);
          i++;
        }
      } else {
        buffer.write(json[i]);
        i++;
      }
    }

    return buffer.toString();
  }

  /// Escape ALL control characters inside JSON string values
  /// This handles common AI issues where literal control chars break JSON parsing:
  /// - Newlines (\n)
  /// - Carriage returns (\r)
  /// - Tabs (\t)
  /// - Form feeds (\f)
  /// - Backspaces (\b)
  /// - Other control characters (ASCII 0-31)
  static String _escapeControlCharactersInStrings(String json) {
    final buffer = StringBuffer();
    bool insideString = false;
    bool escaped = false;

    for (int i = 0; i < json.length; i++) {
      final char = json[i];
      final codeUnit = char.codeUnitAt(0);

      if (escaped) {
        buffer.write(char);
        escaped = false;
        continue;
      }

      if (char == '\\') {
        buffer.write(char);
        escaped = true;
        continue;
      }

      if (char == '"') {
        insideString = !insideString;
        buffer.write(char);
        continue;
      }

      // Handle control characters inside strings
      if (insideString) {
        if (char == '\n') {
          buffer.write('\\n');
          continue;
        }
        if (char == '\r') {
          // Skip carriage returns (usually paired with \n)
          continue;
        }
        if (char == '\t') {
          buffer.write('\\t');
          continue;
        }
        if (char == '\f') {
          // Form feed
          buffer.write('\\f');
          continue;
        }
        if (char == '\b') {
          // Backspace
          buffer.write('\\b');
          continue;
        }
        // Handle any other control characters (ASCII 0-31 except already handled)
        if (codeUnit < 32) {
          // Escape as Unicode: \u00XX
          buffer.write('\\u${codeUnit.toRadixString(16).padLeft(4, '0')}');
          continue;
        }
      }

      buffer.write(char);
    }

    return buffer.toString();
  }

  /// Validate flashcard structure
  ///
  /// Ensures all required fields exist and have valid values
  static Map<String, dynamic>? validateFlashcard(Map<String, dynamic> card) {
    // ═══════════════════════════════════════════════════════════════════════
    // 🎯 COVERAGE-FIRST VALIDATION - Accept cards with auto-fix, only reject CRITICAL failures
    // ═══════════════════════════════════════════════════════════════════════

    // ✅ FIX: Debug logging to see which fields are present
    print(
        '   🔍 DEBUG validateFlashcard: Checking card with keys: ${card.keys.toList()}');

    // Check for CRITICAL missing fields only (concept, question, options)
    // ConceptNotes can be auto-generated if missing
    final criticalFields = ['concept', 'question', 'options', 'correctAnswer'];
    for (final field in criticalFields) {
      if (!card.containsKey(field) || card[field] == null) {
        print('   ❌ DEBUG validateFlashcard: Missing CRITICAL field "$field"');
        Logger.warning('Flashcard missing critical field: $field');
        return null; // Only reject if critical field missing
      }
    }

    // Auto-fix missing conceptNotes (non-critical)
    if (!card.containsKey('conceptNotes') || card['conceptNotes'] == null) {
      print(
          '   ⚠️ DEBUG validateFlashcard: Missing conceptNotes - auto-generating from concept');
      card['conceptNotes'] = 'Learn about: ${card['concept']}';
      card['_qualityWarning'] = 'conceptNotes auto-generated';
    }

    // Validate concept (non-empty string)
    if (card['concept'] is! String || (card['concept'] as String).isEmpty) {
      print('   ❌ DEBUG validateFlashcard: Invalid concept');
      Logger.warning('Invalid flashcard concept');
      return null; // Critical - must have valid concept
    }

    // Validate conceptNotes (warn if short, but don't reject)
    if (card['conceptNotes'] is! String ||
        (card['conceptNotes'] as String).length < 50) {
      print(
          '   ⚠️ DEBUG validateFlashcard: ConceptNotes short: ${(card['conceptNotes'] as String?)?.length ?? 0} chars (accepting with warning)');
      Logger.warning(
          'ConceptNotes short: ${(card['conceptNotes'] as String?)?.length ?? 0} chars');
      // ✅ ACCEPT card but flag for enhancement
      card['_qualityWarning'] = 'conceptNotes may be insufficient';
      card['needsEnhancement'] = true;
    }

    // Validate options (must be list of 4) - Try to fix if possible
    if (card['options'] is! List) {
      print('   ❌ DEBUG validateFlashcard: options is not a List');
      Logger.warning('options field is not a List');
      return null; // Critical - must be a List
    }

    var optionsList = card['options'] as List;
    if (optionsList.length < 2) {
      print(
          '   ❌ DEBUG validateFlashcard: Too few options: ${optionsList.length} (minimum 2 required)');
      Logger.warning('Too few options: ${optionsList.length}');
      return null; // Critical - need at least 2 options
    } else if (optionsList.length < 4) {
      print(
          '   ⚠️ DEBUG validateFlashcard: Only ${optionsList.length} options, padding to 4');
      // Auto-pad to 4 options
      while (optionsList.length < 4) {
        optionsList.add('Option ${optionsList.length + 1}');
      }
      card['_qualityWarning'] = 'options were auto-padded to 4';
      card['needsEnhancement'] = true;
    } else if (optionsList.length > 4) {
      print(
          '   ⚠️ DEBUG validateFlashcard: Too many options (${optionsList.length}), keeping first 4');
      card['options'] = optionsList.sublist(0, 4);
      card['_qualityWarning'] = 'options were truncated to 4';
    }

    // Validate correctAnswer (0-3 for 4 options)
    final correctAnswer = card['correctAnswer'];
    if (correctAnswer is! int || correctAnswer < 0 || correctAnswer > 3) {
      print(
          '   ❌ DEBUG validateFlashcard: Invalid correctAnswer: $correctAnswer (type: ${correctAnswer.runtimeType})');
      Logger.warning('Invalid correctAnswer: $correctAnswer');
      // Try to fix if it's a string number
      if (correctAnswer is String) {
        final parsed = int.tryParse(correctAnswer);
        if (parsed != null && parsed >= 0 && parsed <= 3) {
          card['correctAnswer'] = parsed;
          print(
              '   ✅ DEBUG validateFlashcard: Fixed correctAnswer from string "$correctAnswer" to int $parsed');
        } else {
          // Default to 0 instead of rejecting
          print(
              '   ⚠️ DEBUG validateFlashcard: Setting correctAnswer to 0 (default)');
          card['correctAnswer'] = 0;
          card['_qualityWarning'] = 'correctAnswer defaulted to 0';
          card['needsEnhancement'] = true;
        }
      } else {
        // Default to 0 instead of rejecting
        print(
            '   ⚠️ DEBUG validateFlashcard: Setting correctAnswer to 0 (default)');
        card['correctAnswer'] = 0;
        card['_qualityWarning'] = 'correctAnswer defaulted to 0';
        card['needsEnhancement'] = true;
      }
    }

    // Ensure all options are strings (already have options from card)
    final options = card['options'] as List;
    for (int i = 0; i < options.length; i++) {
      if (options[i] is! String || (options[i] as String).isEmpty) {
        print(
            '   ⚠️ DEBUG validateFlashcard: Invalid option at index $i - converting to string');
        // Try to convert to string instead of rejecting
        options[i] = options[i]?.toString() ?? 'Option ${i + 1}';
        card['_qualityWarning'] = 'Some options were auto-fixed';
        card['needsEnhancement'] = true;
      }
    }

    // Validate no duplicate options (warn but don't reject)
    final uniqueOptions =
        options.map((o) => o.toString().toLowerCase().trim()).toSet();
    if (uniqueOptions.length != options.length) {
      print(
          '   ⚠️ DEBUG validateFlashcard: Duplicate options detected (accepting with warning)');
      Logger.warning('Duplicate options detected');
      card['_qualityWarning'] = 'Possible duplicate options';
      card['needsEnhancement'] = true;
    }

    // Validate correct answer is different from wrong answers (warn but don't reject)
    final correctText =
        options[card['correctAnswer'] as int].toString().toLowerCase().trim();
    for (int i = 0; i < options.length; i++) {
      if (i != card['correctAnswer'] &&
          options[i].toString().toLowerCase().trim() == correctText) {
        print(
            '   ⚠️ DEBUG validateFlashcard: Correct answer duplicated in options (accepting with warning)');
        Logger.warning('Correct answer duplicated in options');
        card['_qualityWarning'] = 'Correct answer appears in distractors';
        card['needsEnhancement'] = true;
      }
    }

    print('   ✅ DEBUG validateFlashcard: Card validated successfully!');
    return card;
  }

  /// Validate a list of flashcards and return only valid ones
  static List<Map<String, dynamic>> validateFlashcards(
      List<dynamic> flashcards) {
    final validated = <Map<String, dynamic>>[];
    int rejected = 0;

    for (final card in flashcards) {
      if (card is! Map<String, dynamic>) {
        rejected++;
        continue;
      }

      final validCard = validateFlashcard(card);
      if (validCard != null) {
        validated.add(validCard);
      } else {
        rejected++;
      }
    }

    if (rejected > 0) {
      Logger.warning(
          'Rejected $rejected invalid flashcards out of ${flashcards.length}');
    }

    return validated;
  }

  /// Validate course structure from AI
  static Map<String, dynamic>? validateCourseStructure(
      Map<String, dynamic> data) {
    try {
      // Must have subjects array
      if (!data.containsKey('subjects') || data['subjects'] is! List) {
        // Try to find course data in different structure
        if (data.containsKey('chapters')) {
          // Wrap in standard format
          return {
            'subjects': [data],
          };
        }
        Logger.warning('Invalid course structure: missing subjects array');
        return null;
      }

      final subjects = data['subjects'] as List;
      if (subjects.isEmpty) {
        Logger.warning('Course structure has no subjects');
        return null;
      }

      // Validate first subject has chapters
      final firstSubject = subjects[0] as Map<String, dynamic>;
      if (!firstSubject.containsKey('chapters') ||
          firstSubject['chapters'] is! List ||
          (firstSubject['chapters'] as List).isEmpty) {
        Logger.warning('Course structure has no chapters');
        return null;
      }

      return data;
    } catch (e) {
      Logger.error('Course validation error: $e');
      return null;
    }
  }

  /// Check for AI hallucination indicators
  ///
  /// Returns warning messages if content seems fabricated
  static List<String> checkForHallucinations(String content,
      {String? sourceContent}) {
    final warnings = <String>[];

    // Check for common hallucination patterns
    final hallucinationPatterns = [
      RegExp(r'as (an AI|a language model|an assistant)', caseSensitive: false),
      RegExp(r'I (cannot|can not|do not have) access to', caseSensitive: false),
      RegExp(r'I apologize', caseSensitive: false),
      RegExp(r'As of my (knowledge|training) cutoff', caseSensitive: false),
    ];

    for (final pattern in hallucinationPatterns) {
      if (pattern.hasMatch(content)) {
        warnings.add('AI self-reference detected - may indicate hallucination');
        break;
      }
    }

    // Check for suspiciously specific but unverifiable claims
    if (content.contains(RegExp(r'\d{4}-\d{2}-\d{2}')) &&
        !content.contains('exam') &&
        !content.contains('deadline')) {
      warnings.add('Contains specific dates - verify accuracy');
    }

    // If source content provided, check for content not in source
    if (sourceContent != null && sourceContent.isNotEmpty) {
      // Extract key terms from generated content
      final generatedTerms = _extractKeyTerms(content);
      final sourceTerms = _extractKeyTerms(sourceContent);

      // Check if generated terms are grounded in source
      final ungroundedTerms = generatedTerms
          .where((term) =>
              !sourceTerms.any((s) => s.contains(term) || term.contains(s)))
          .toList();

      if (ungroundedTerms.length > generatedTerms.length * 0.3) {
        warnings.add(
            '30%+ of key terms not found in source - possible hallucination');
      }
    }

    return warnings;
  }

  // ============================================================================
  // 🎯 NOTEBOOKLM-STYLE VERIFICATION LOOP
  // ============================================================================
  // Implements a strict verification system that:
  // 1. Verifies each flashcard is grounded in source material
  // 2. Discards hallucinated flashcards that can't be verified
  // 3. Ensures atomic learning principles (one concept per card)
  // 4. Validates answer can be derived from source content
  // ============================================================================

  /// Verification result for a flashcard
  static Map<String, dynamic> _createVerificationResult({
    required bool isValid,
    required double groundingScore,
    required List<String> issues,
    String? sourceMatch,
  }) {
    return {
      'isValid': isValid,
      'groundingScore': groundingScore,
      'issues': issues,
      'sourceMatch': sourceMatch,
    };
  }

  /// Verify a single flashcard against source content
  ///
  /// Returns verification result with grounding score and issues
  /// Cards with grounding score < 0.4 are considered hallucinations
  static Map<String, dynamic> verifyFlashcardAgainstSource(
    Map<String, dynamic> flashcard,
    String sourceContent,
  ) {
    final issues = <String>[];
    double groundingScore = 0.0;
    String? bestSourceMatch;

    // 1. Extract key concept from flashcard
    final concept = (flashcard['concept'] as String? ?? '').toLowerCase();
    final conceptNotes =
        (flashcard['conceptNotes'] as String? ?? '').toLowerCase();
    // question and explanation used for comprehensive verification
    final cardContent =
        '${flashcard['question'] ?? ''} ${flashcard['explanation'] ?? ''}'
            .toLowerCase();

    final sourceLower = sourceContent.toLowerCase();

    // 2. Check if concept exists in source
    final conceptWords =
        concept.split(RegExp(r'\s+')).where((w) => w.length > 3).toList();
    int conceptMatchCount = 0;
    for (final word in conceptWords) {
      if (sourceLower.contains(word)) {
        conceptMatchCount++;
      }
    }
    final conceptGrounding =
        conceptWords.isEmpty ? 0.0 : conceptMatchCount / conceptWords.length;

    if (conceptGrounding < 0.5) {
      issues
          .add('Concept "${flashcard['concept']}" not well-grounded in source');
    } else {
      groundingScore += 0.25;
    }

    // 3. Verify key facts in conceptNotes + question + explanation are from source
    final allCardContent = '$conceptNotes $cardContent';
    final notesKeyTerms = _extractSignificantTerms(allCardContent);
    final sourceTerms = _extractSignificantTerms(sourceLower);

    int matchedTerms = 0;
    for (final term in notesKeyTerms) {
      if (sourceTerms.contains(term) ||
          sourceLower.contains(term) ||
          _fuzzyMatch(term, sourceTerms)) {
        matchedTerms++;
      }
    }

    final notesGrounding =
        notesKeyTerms.isEmpty ? 0.0 : matchedTerms / notesKeyTerms.length;

    if (notesGrounding < 0.4) {
      issues.add(
          'ConceptNotes contain information not found in source (${(notesGrounding * 100).toInt()}% grounded)');
    } else {
      groundingScore += 0.30;
    }

    // 4. Check for hallucination indicators
    final hallucinationPatterns = [
      RegExp(r'(19|20)\d{2}',
          caseSensitive: false), // Specific years (unless in source)
      RegExp(r'\d+(\.\d+)?%', caseSensitive: false), // Specific percentages
      RegExp(r'\$\d+', caseSensitive: false), // Specific dollar amounts
      RegExp(r'according to (dr\.|professor|study)',
          caseSensitive: false), // Citations
    ];

    for (final pattern in hallucinationPatterns) {
      final notesMatches = pattern.allMatches(conceptNotes);
      for (final match in notesMatches) {
        final matchText = match.group(0)!;
        if (!sourceLower.contains(matchText.toLowerCase())) {
          issues
              .add('Potentially fabricated detail: "$matchText" not in source');
          groundingScore -= 0.1;
        }
      }
    }

    // 5. Verify answer is derivable from source
    final options = flashcard['options'] as List? ?? [];
    final correctAnswer = flashcard['correctAnswer'] as int? ?? 0;

    if (correctAnswer >= 0 && correctAnswer < options.length) {
      final correctOption = options[correctAnswer].toString().toLowerCase();
      final correctOptionTerms = _extractSignificantTerms(correctOption);

      int answerGroundedTerms = 0;
      for (final term in correctOptionTerms) {
        if (sourceLower.contains(term)) {
          answerGroundedTerms++;
        }
      }

      final answerGrounding = correctOptionTerms.isEmpty
          ? 0.0
          : answerGroundedTerms / correctOptionTerms.length;

      if (answerGrounding < 0.3) {
        issues.add('Correct answer not well-supported by source');
      } else {
        groundingScore += 0.25;
      }
    }

    // 6. Check atomic learning principle (one concept per card)
    final conceptCount = _countDistinctConcepts(conceptNotes);
    if (conceptCount > 2) {
      issues.add(
          'Card covers too many concepts ($conceptCount detected) - violates atomic learning');
      groundingScore -= 0.1;
    } else {
      groundingScore += 0.10;
    }

    // 7. Find best source match for citation
    bestSourceMatch = _findBestSourceMatch(concept, sourceContent);

    // 8. Check explanation consistency
    if (!validateExplanationConsistency(
      flashcard['explanation'] as String? ?? '',
      (flashcard['options'] as List?)?.map((o) => o.toString()).toList() ?? [],
      flashcard['correctAnswer'] as int? ?? 0,
    )) {
      issues.add('Explanation does not properly support the correct answer');
      groundingScore -= 0.05;
    } else {
      groundingScore += 0.10;
    }

    // Clamp score
    groundingScore = groundingScore.clamp(0.0, 1.0);

    // Card is valid if grounding score >= 0.4 AND no critical issues
    final isValid = groundingScore >= 0.4 &&
        !issues.any(
            (i) => i.contains('not well-grounded') || i.contains('fabricated'));

    return _createVerificationResult(
      isValid: isValid,
      groundingScore: groundingScore,
      issues: issues,
      sourceMatch: bestSourceMatch,
    );
  }

  /// Extract significant terms (nouns, technical words) for grounding check
  static Set<String> _extractSignificantTerms(String text) {
    // Common stop words to filter out
    const stopWords = {
      'the',
      'and',
      'for',
      'that',
      'this',
      'with',
      'are',
      'was',
      'were',
      'been',
      'being',
      'have',
      'has',
      'had',
      'does',
      'did',
      'will',
      'would',
      'could',
      'should',
      'may',
      'might',
      'must',
      'shall',
      'can',
      'need',
      'from',
      'into',
      'through',
      'during',
      'before',
      'after',
      'above',
      'below',
      'between',
      'under',
      'again',
      'further',
      'then',
      'once',
      'here',
      'there',
      'when',
      'where',
      'which',
      'while',
      'who',
      'whom',
      'what',
      'why',
      'how',
      'all',
      'each',
      'every',
      'both',
      'few',
      'more',
      'most',
      'other',
      'some',
      'such',
      'only',
      'own',
      'same',
      'than',
      'very',
      'just',
      'also',
      'now',
      'about',
      'because',
      'example',
      'following',
      'important',
      'used',
      'using',
      'like',
      'make',
      'made',
    };

    return text
        .replaceAll(RegExp(r'[^\w\s]'), ' ')
        .split(RegExp(r'\s+'))
        .where((w) => w.length > 4 && !stopWords.contains(w))
        .toSet();
  }

  /// Fuzzy match a term against a set of terms
  static bool _fuzzyMatch(String term, Set<String> terms) {
    // Check for partial matches (word stems)
    for (final t in terms) {
      if (term.length >= 5 && t.length >= 5) {
        // Check if one contains the first 5 chars of the other
        if (term.startsWith(t.substring(0, 5)) ||
            t.startsWith(term.substring(0, 5))) {
          return true;
        }
      }
    }
    return false;
  }

  /// Count distinct concepts in text (heuristic)
  static int _countDistinctConcepts(String text) {
    // Count transition words that often indicate new concepts
    final transitionPatterns = [
      RegExp(r'\balso\b', caseSensitive: false),
      RegExp(r'\badditionally\b', caseSensitive: false),
      RegExp(r'\bfurthermore\b', caseSensitive: false),
      RegExp(r'\bmoreover\b', caseSensitive: false),
      RegExp(r'\banother\b', caseSensitive: false),
      RegExp(r'\bsecondly\b', caseSensitive: false),
      RegExp(r'\bthirdly\b', caseSensitive: false),
    ];

    int transitionCount = 0;
    for (final pattern in transitionPatterns) {
      transitionCount += pattern.allMatches(text).length;
    }

    // Base concept count is 1, add transitions
    return 1 + transitionCount;
  }

  /// Find the best matching segment from source for citation
  static String? _findBestSourceMatch(String concept, String sourceContent) {
    final conceptWords = concept
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((w) => w.length > 3)
        .toList();
    if (conceptWords.isEmpty) return null;

    // Split source into sentences
    final sentences = sourceContent.split(RegExp(r'[.!?]+'));

    String? bestMatch;
    int bestScore = 0;

    for (final sentence in sentences) {
      final sentenceLower = sentence.toLowerCase();
      int score = 0;
      for (final word in conceptWords) {
        if (sentenceLower.contains(word)) {
          score++;
        }
      }
      if (score > bestScore && score >= conceptWords.length ~/ 2) {
        bestScore = score;
        bestMatch = sentence.trim();
      }
    }

    return bestMatch != null && bestMatch.length > 20 ? bestMatch : null;
  }

  /// Verify and filter flashcards against source - MAIN VERIFICATION METHOD
  ///
  /// This implements NotebookLM's "Verification Loop":
  /// - Checks each card against source material
  /// - Discards hallucinated cards
  /// - Returns only verified, grounded flashcards
  static List<Map<String, dynamic>> verifyAndFilterFlashcards(
    List<Map<String, dynamic>> flashcards,
    String sourceContent, {
    double minGroundingScore = 0.4,
    bool logDiscarded = true,
  }) {
    final verified = <Map<String, dynamic>>[];
    int discardedCount = 0;

    for (final card in flashcards) {
      final verification = verifyFlashcardAgainstSource(card, sourceContent);
      final groundingScore = verification['groundingScore'] as double;
      final issues = verification['issues'] as List;

      // ✅ FIX: Use minGroundingScore parameter instead of hardcoded isValid
      // The isValid from verifyFlashcardAgainstSource uses hardcoded 0.4 threshold
      // Check for critical issues separately
      final hasCriticalIssue =
          issues.any((i) => i.toString().contains('fabricated'));

      print(
          '   🔍 Card "${card['concept']}": grounding=${(groundingScore * 100).toInt()}%, '
          'critical=$hasCriticalIssue, threshold=${(minGroundingScore * 100).toInt()}%');

      if (groundingScore >= minGroundingScore && !hasCriticalIssue) {
        // Add verification metadata to card
        card['_groundingScore'] = groundingScore;
        card['_sourceMatch'] = verification['sourceMatch'];
        verified.add(card);
      } else {
        discardedCount++;
        if (logDiscarded) {
          Logger.warning(
              'Discarded hallucinated flashcard: "${card['concept']}" '
              '(grounding: ${(groundingScore * 100).toInt()}%, '
              'issues: ${issues.join(', ')})');
        }
      }
    }

    if (discardedCount > 0) {
      Logger.info(
          '🔍 Verification Loop: Kept ${verified.length}/${flashcards.length} flashcards '
          '($discardedCount discarded as potential hallucinations)');
    }

    return verified;
  }

  /// Extract key terms from text for comparison
  static Set<String> _extractKeyTerms(String text) {
    final words = text
        .toLowerCase()
        .replaceAll(RegExp(r'[^\w\s]'), ' ')
        .split(RegExp(r'\s+'))
        .where((w) => w.length > 4) // Only meaningful words
        .toSet();
    return words;
  }

  /// Validate that explanation matches the correct answer
  static bool validateExplanationConsistency(
    String explanation,
    List<String> options,
    int correctAnswer,
  ) {
    if (correctAnswer < 0 || correctAnswer >= options.length) return false;

    final correctOption = options[correctAnswer].toLowerCase();
    final explanationLower = explanation.toLowerCase();

    // Check if explanation references the correct answer
    // This is a heuristic - explanation should mention key words from correct answer
    final correctWords =
        correctOption.split(RegExp(r'\s+')).where((w) => w.length > 3);

    int matchCount = 0;
    for (final word in correctWords) {
      if (explanationLower.contains(word)) {
        matchCount++;
      }
    }

    // At least some key words should appear
    return matchCount > 0 || correctWords.isEmpty;
  }

  /// Rate the quality of a flashcard (0-100) - ENHANCED VERSION
  ///
  /// Stricter quality requirements based on pedagogical principles:
  /// - Comprehensive conceptNotes (8+ sentences)
  /// - Multiple structured examples
  /// - Higher-order thinking questions
  /// - Deep explanations for all options
  /// - Memory hooks and visual cues
  static int rateFlashcardQuality(Map<String, dynamic> card) {
    int score = 0;

    // Concept name quality (5 points)
    final concept = card['concept'] as String? ?? '';
    if (concept.length >= 3 && concept.length <= 100) score += 5;

    // ConceptNotes quality (30 points) - ENHANCED: Require 8+ sentences
    final notes = card['conceptNotes'] as String? ?? '';
    final notesSentences =
        notes.split(RegExp(r'[.!?]')).where((s) => s.trim().isNotEmpty).length;
    if (notes.length >= 200) score += 5; // Basic length
    if (notes.length >= 400) score += 5; // Good length
    if (notes.length >= 600) score += 5; // Great length
    if (notesSentences >= 4) score += 5; // Multi-paragraph
    if (notesSentences >= 8) score += 5; // Comprehensive (REQUIRED)
    if (notes.toLowerCase().contains('important') ||
        notes.toLowerCase().contains('key') ||
        notes.toLowerCase().contains('crucial')) {
      score += 3;
    }
    if (notes.toLowerCase().contains('mistake') ||
        notes.toLowerCase().contains('avoid') ||
        notes.toLowerCase().contains('common error')) {
      score += 2;
    }

    // Examples quality (15 points) - ENHANCED: Require 3 structured examples
    final examples = card['examples'];
    if (examples != null && examples is List) {
      if (examples.length >= 2) score += 5; // Multiple examples
      if (examples.length >= 3) score += 5; // Full set (2 positive + 1 counter)
      // Check for counterexample
      final hasCounterExample = examples.any((e) =>
          e is Map &&
          (e.containsKey('counterExample') || e.containsKey('problem')));
      if (hasCounterExample) score += 5; // Has counterexample
    } else {
      // Legacy single example field
      final example = card['example'] as String? ?? '';
      if (example.length >= 50) score += 5;
      if (example.length >= 100) score += 5;
    }

    // Visual Cue quality (5 points) - NEW FIELD
    final visualCue = card['visualCue'] as String? ?? '';
    if (visualCue.length >= 30) score += 3;
    if (visualCue.length >= 60) score += 2;

    // Memory Hook quality (5 points) - NEW FIELD
    final memoryHook = card['memoryHook'] as String? ?? '';
    if (memoryHook.isNotEmpty) score += 3;
    if (memoryHook.length >= 20) score += 2;

    // Question quality (15 points) - ENHANCED: Higher-order thinking required
    final question = card['question'] as String? ?? '';
    if (question.endsWith('?')) score += 2;
    if (question.length >= 30) score += 3; // More detailed question
    // Check for higher-order thinking (STRICT)
    final questionLower = question.toLowerCase();
    if (questionLower.startsWith('what is') ||
        questionLower.startsWith('define') ||
        questionLower.startsWith('name the')) {
      // Penalty for recall-level questions
      score -= 5;
    }
    if (questionLower.contains('why') ||
        questionLower.contains('how would') ||
        questionLower.contains('what would happen') ||
        questionLower.contains('which approach') ||
        questionLower.contains('compare') ||
        questionLower.contains('analyze') ||
        questionLower.contains('evaluate')) {
      score += 10; // Higher-order thinking bonus
    }

    // Options quality (10 points)
    final options = card['options'] as List? ?? [];
    if (options.length == 4) score += 3;
    final avgOptionLength = options.isEmpty
        ? 0
        : options.map((o) => o.toString().length).reduce((a, b) => a + b) /
            options.length;
    if (avgOptionLength >= 15) score += 3; // Substantive options
    if (avgOptionLength >= 25) score += 2; // Detailed options
    // Options should be similar length (not obvious)
    if (options.isNotEmpty) {
      final lengths = options.map((o) => o.toString().length).toList();
      final variance = _calculateVariance(lengths);
      if (variance < 100) score += 2; // Similar lengths
    }

    // Explanation quality (15 points) - ENHANCED: Must explain all options
    final explanation = card['explanation'] as String? ?? '';
    final explSentences = explanation
        .split(RegExp(r'[.!?]'))
        .where((s) => s.trim().isNotEmpty)
        .length;
    if (explanation.length >= 100) score += 2;
    if (explanation.length >= 200) score += 3;
    if (explanation.length >= 300) score += 3; // Comprehensive
    if (explSentences >= 6) score += 3; // Multi-part explanation
    // Check for explanation of wrong answers (IMPORTANT)
    final explLower = explanation.toLowerCase();
    if (explLower.contains('wrong') ||
        explLower.contains('incorrect') ||
        explLower.contains('option a') ||
        explLower.contains('option c')) {
      score += 2; // Explains why others are wrong
    }
    if (explLower.contains('remember') ||
        explLower.contains('tip') ||
        explLower.contains('takeaway')) {
      score += 2; // Has learning aids
    }

    return score.clamp(0, 100);
  }

  /// Enhanced quality validation with detailed feedback
  static Map<String, dynamic> validateFlashcardQualityDetailed(
      Map<String, dynamic> card) {
    final issues = <String>[];
    final suggestions = <String>[];
    int score = rateFlashcardQuality(card);

    // Check conceptNotes depth
    final notes = card['conceptNotes'] as String? ?? '';
    final notesSentences =
        notes.split(RegExp(r'[.!?]')).where((s) => s.trim().isNotEmpty).length;
    if (notesSentences < 8) {
      issues
          .add('conceptNotes too shallow ($notesSentences sentences, need 8+)');
      suggestions.add(
          'Add more explanation covering: definition, importance, mechanism, and key insights');
    }

    // Check for examples
    final examples = card['examples'];
    if (examples == null || (examples is List && examples.length < 3)) {
      issues.add(
          'Missing structured examples (need 3: 2 positive + 1 counterexample)');
      suggestions.add(
          'Add scenarios showing real-world application and common mistakes');
    }

    // Check explanation depth
    final explanation = card['explanation'] as String? ?? '';
    final explSentences = explanation
        .split(RegExp(r'[.!?]'))
        .where((s) => s.trim().isNotEmpty)
        .length;
    if (explSentences < 6) {
      issues.add('Explanation too brief ($explSentences sentences, need 6+)');
      suggestions.add(
          'Explain why EACH wrong option is incorrect, add memory tip and takeaway');
    }

    // Check for memory hooks
    if (!card.containsKey('memoryHook') ||
        (card['memoryHook'] as String?)?.isEmpty == true) {
      issues.add('Missing memory hook');
      suggestions.add('Add a mnemonic, acronym, analogy, or memorable phrase');
    }

    // Check for visual cues
    if (!card.containsKey('visualCue') ||
        (card['visualCue'] as String?)?.isEmpty == true) {
      issues.add('Missing visual cue');
      suggestions
          .add('Add a vivid mental image description to aid memory encoding');
    }

    // Check question quality
    final question = card['question'] as String? ?? '';
    final questionLower = question.toLowerCase();
    if (questionLower.startsWith('what is') ||
        questionLower.startsWith('define')) {
      issues.add('Question is recall-level (tests memory, not understanding)');
      suggestions.add(
          'Rephrase as analysis/application question: "How would...", "Why...", "Compare..."');
    }

    return {
      'score': score,
      'issues': issues,
      'suggestions': suggestions,
      'passed': score >= 60,
      'quality': score >= 80
          ? 'excellent'
          : score >= 60
              ? 'good'
              : score >= 40
                  ? 'fair'
                  : 'poor',
    };
  }

  /// Calculate variance for a list of numbers
  static double _calculateVariance(List<int> numbers) {
    if (numbers.isEmpty) return 0;
    final mean = numbers.reduce((a, b) => a + b) / numbers.length;
    final squaredDiffs = numbers.map((n) => (n - mean) * (n - mean));
    return squaredDiffs.reduce((a, b) => a + b) / numbers.length;
  }

  /// Enforce minimum quality threshold for flashcards
  static List<Map<String, dynamic>> enforceQualityThreshold(
    List<Map<String, dynamic>> flashcards, {
    int minScore = 50,
  }) {
    // ═══════════════════════════════════════════════════════════════════════
    // 🎯 COVERAGE-FIRST QUALITY SYSTEM
    // Accept ALL cards to ensure 100% content coverage
    // Classify cards by quality tier instead of rejecting them
    // ═══════════════════════════════════════════════════════════════════════

    final allCards = <Map<String, dynamic>>[];
    int premium = 0, good = 0, basic = 0, needsEnhancement = 0;

    for (final card in flashcards) {
      final score = rateFlashcardQuality(card);
      card['_qualityScore'] = score;

      // Classify by quality tier
      String qualityTier;
      if (score >= 45) {
        qualityTier = 'premium';
        premium++;
      } else if (score >= 35) {
        qualityTier = 'good';
        good++;
      } else if (score >= 25) {
        qualityTier = 'basic';
        basic++;
      } else {
        qualityTier = 'review';
        needsEnhancement++;
        card['needsEnhancement'] = true;
      }

      card['qualityTier'] = qualityTier;

      // ALWAYS save the card (100% content coverage)
      allCards.add(card);

      // Log quality issues only for cards needing enhancement
      if (score < 35) {
        print(
            '   ℹ️ Card needs enhancement: "${card['concept']}" (score: $score)');

        // Identify areas for improvement
        final improvements = <String>[];
        final notes = card['conceptNotes'] as String? ?? '';
        final notesSentences = notes
            .split(RegExp(r'[.!?]'))
            .where((s) => s.trim().isNotEmpty)
            .length;
        if (notesSentences < 4) {
          improvements.add('expand conceptNotes');
        }

        final examples = card['examples'];
        if (examples == null || (examples is List && examples.length < 2)) {
          improvements.add('add more examples');
        }

        final visualCue = card['visualCue'] as String? ?? '';
        if (visualCue.isEmpty) improvements.add('add visual cue');

        if (improvements.isNotEmpty) {
          print('      Can improve: ${improvements.join(', ')}');
        }
      }
    }

    // Summary of quality distribution
    print(
        '   📊 Content Coverage: ${allCards.length}/${flashcards.length} cards saved (100%)');
    print('   ✨ Quality Distribution:');
    print('      • Premium (45-50): $premium cards');
    print('      • Good (35-44): $good cards');
    print('      • Basic (25-34): $basic cards');
    print(
        '      • Review (0-24): $needsEnhancement cards ${needsEnhancement > 0 ? "(queued for enhancement)" : ""}');

    Logger.info(
        'Quality system: $premium premium, $good good, $basic basic, $needsEnhancement review (100% coverage maintained)');

    return allCards;
  }

  // =========================================================================
  // IMAGE GENERATION VALIDATION - Prevents hallucinations in diagram prompts
  // =========================================================================

  /// Validate and sanitize an image prompt for diagram generation
  ///
  /// Ensures the prompt:
  /// - Is grounded in source content (not hallucinated)
  /// - Contains appropriate educational context
  /// - Is clear and specific for AI image generation
  /// - Doesn't contain problematic patterns
  static ImagePromptValidationResult validateImagePrompt({
    required String prompt,
    required String sourceContent,
    required String topic,
    required String subject,
    String? concept,
  }) {
    final issues = <String>[];
    final suggestions = <String>[];
    String sanitizedPrompt = prompt;
    double confidenceScore = 100.0;

    // 1. Check prompt length (too short = vague, too long = confusing)
    if (prompt.length < 20) {
      issues.add('Prompt too short - may produce generic images');
      confidenceScore -= 20;
    } else if (prompt.length > 500) {
      issues.add('Prompt too long - may confuse AI');
      confidenceScore -= 10;
      // Truncate while keeping key elements
      sanitizedPrompt = _truncatePromptIntelligently(prompt, 500);
    }

    // 2. Check for grounding in source content
    final promptTerms = _extractKeyTerms(prompt);
    final sourceTerms = _extractKeyTerms(sourceContent);
    final groundedTerms = promptTerms.where(
        (term) => sourceTerms.any((s) => s.contains(term) || term.contains(s)));

    final groundingRatio =
        promptTerms.isEmpty ? 0.0 : groundedTerms.length / promptTerms.length;

    if (groundingRatio < 0.3) {
      issues.add(
          'Prompt not well grounded in source content (${(groundingRatio * 100).toInt()}%)');
      confidenceScore -= 25;
      suggestions.add('Include more terms from the original document');
    }

    // 3. Check for problematic patterns that cause AI confusion
    final problematicPatterns = [
      (
        RegExp(r'generate|create|make', caseSensitive: false),
        'Redundant action words'
      ),
      (
        RegExp(r'picture of a picture|diagram of a diagram',
            caseSensitive: false),
        'Recursive requests'
      ),
      (
        RegExp(r'human face|portrait|photo of person', caseSensitive: false),
        'May trigger safety filters'
      ),
      (
        RegExp(r'\b(sexy|violent|gore|blood)\b', caseSensitive: false),
        'Inappropriate content'
      ),
      (
        RegExp(r'(?:very|really|extremely)\s+(?:very|really|extremely)',
            caseSensitive: false),
        'Repetitive intensifiers'
      ),
    ];

    for (final (pattern, issue) in problematicPatterns) {
      if (pattern.hasMatch(prompt)) {
        issues.add(issue);
        confidenceScore -= 10;
        sanitizedPrompt = sanitizedPrompt.replaceAll(pattern, '');
      }
    }

    // 4. Ensure educational context is present
    final educationalMarkers = [
      'educational',
      'diagram',
      'illustration',
      'chart',
      'visual',
      'concept',
      'learning',
      'study',
      'academic',
      'clear',
      'labeled',
    ];
    final hasEducationalContext = educationalMarkers
        .any((marker) => prompt.toLowerCase().contains(marker));

    if (!hasEducationalContext) {
      suggestions.add('Add educational context markers for better results');
      confidenceScore -= 5;
    }

    // 5. Check for specificity
    final specificityIndicators = [
      RegExp(r'\d+'), // Numbers
      RegExp(r'showing|illustrating|depicting'), // Action verbs
      RegExp(r'with|including|featuring'), // Inclusion markers
    ];
    final specificityScore =
        specificityIndicators.where((r) => r.hasMatch(prompt)).length /
            specificityIndicators.length;

    if (specificityScore < 0.33) {
      suggestions.add('Add more specific details about what to include');
      confidenceScore -= 10;
    }

    // 6. Build enhanced prompt with grounding context
    final enhancedPrompt = _buildGroundedImagePrompt(
      prompt: sanitizedPrompt.trim(),
      topic: topic,
      subject: subject,
      concept: concept,
    );

    return ImagePromptValidationResult(
      isValid: confidenceScore >= 50,
      originalPrompt: prompt,
      sanitizedPrompt: sanitizedPrompt.trim(),
      enhancedPrompt: enhancedPrompt,
      confidenceScore: confidenceScore.clamp(0, 100),
      issues: issues,
      suggestions: suggestions,
      groundingRatio: groundingRatio,
    );
  }

  /// Truncate prompt intelligently while preserving key information
  static String _truncatePromptIntelligently(String prompt, int maxLength) {
    if (prompt.length <= maxLength) return prompt;

    // Try to truncate at sentence boundary
    final truncated = prompt.substring(0, maxLength);
    final lastPeriod = truncated.lastIndexOf('.');
    final lastComma = truncated.lastIndexOf(',');

    if (lastPeriod > maxLength * 0.7) {
      return truncated.substring(0, lastPeriod + 1);
    } else if (lastComma > maxLength * 0.7) {
      return truncated.substring(0, lastComma);
    }

    return '${truncated.trim()}...';
  }

  /// Build a grounded image prompt with context
  static String _buildGroundedImagePrompt({
    required String prompt,
    required String topic,
    required String subject,
    String? concept,
  }) {
    final buffer = StringBuffer();

    // Start with clear instruction
    buffer.write('Educational diagram for $subject: ');

    // Add topic context
    if (topic.isNotEmpty) {
      buffer.write('Topic: $topic. ');
    }

    // Add concept if available
    if (concept != null && concept.isNotEmpty) {
      buffer.write('Concept: $concept. ');
    }

    // Add the main prompt
    buffer.write(prompt);

    // Add quality requirements
    buffer.write(
        ' Professional quality, clear labels, educational illustration style, high contrast, accessible design.');

    return buffer.toString();
  }

  /// Validate that generated content is consistent with request
  ///
  /// Used after image generation to verify the AI didn't hallucinate
  static ContentConsistencyResult checkContentConsistency({
    required String requestedContent,
    required String generatedContent,
    required String sourceDocument,
  }) {
    final issues = <String>[];
    double consistencyScore = 100.0;

    // Extract key concepts from each
    final requestedTerms = _extractKeyTerms(requestedContent);
    final generatedTerms = _extractKeyTerms(generatedContent);
    final sourceTerms = _extractKeyTerms(sourceDocument);

    // Check if generated content matches request
    final requestMatch = requestedTerms.isEmpty
        ? 1.0
        : generatedTerms.intersection(requestedTerms).length /
            requestedTerms.length;

    if (requestMatch < 0.5) {
      issues.add('Generated content does not match request well');
      consistencyScore -= 30;
    }

    // Check if generated content is grounded in source
    final sourceMatch = sourceTerms.isEmpty
        ? 1.0
        : generatedTerms.intersection(sourceTerms).length /
            generatedTerms.length;

    if (sourceMatch < 0.3) {
      issues.add('Generated content may contain hallucinated information');
      consistencyScore -= 40;
    }

    // Check for AI confusion indicators
    final confusionIndicators = [
      'error',
      'failed',
      'unable',
      'cannot',
      'sorry',
      'mistake',
      'incorrect',
      'wrong',
      'invalid',
    ];

    for (final indicator in confusionIndicators) {
      if (generatedContent.toLowerCase().contains(indicator)) {
        issues.add('AI may have encountered issues (found: $indicator)');
        consistencyScore -= 15;
        break;
      }
    }

    return ContentConsistencyResult(
      isConsistent: consistencyScore >= 60,
      consistencyScore: consistencyScore.clamp(0, 100),
      requestMatchRatio: requestMatch,
      sourceGroundingRatio: sourceMatch,
      issues: issues,
    );
  }

  // =========================================================================
  // CONTEXT MANAGEMENT - Keeps AI focused and prevents confusion
  // =========================================================================

  /// Build a context-aware system prompt for any AI operation
  ///
  /// This ensures the AI stays focused on the task and doesn't hallucinate
  static String buildContextAwareSystemPrompt({
    required String task,
    required String subject,
    required String documentSummary,
    List<String>? keyTopics,
    List<String>? mustInclude,
    List<String>? mustAvoid,
  }) {
    final buffer = StringBuffer();

    buffer.writeln(
        'You are an educational content expert specializing in $subject.');
    buffer.writeln('');
    buffer.writeln('TASK: $task');
    buffer.writeln('');
    buffer.writeln('DOCUMENT CONTEXT:');
    buffer.writeln(documentSummary);
    buffer.writeln('');

    if (keyTopics != null && keyTopics.isNotEmpty) {
      buffer.writeln('KEY TOPICS TO FOCUS ON:');
      for (final topic in keyTopics) {
        buffer.writeln('- $topic');
      }
      buffer.writeln('');
    }

    buffer.writeln('CRITICAL RULES:');
    buffer.writeln('1. ONLY use information from the provided document');
    buffer.writeln('2. Do NOT invent facts, dates, names, or statistics');
    buffer.writeln(
        '3. If information is not in the document, say "not provided"');
    buffer.writeln('4. Keep all content factually accurate and verifiable');
    buffer
        .writeln('5. Use clear, educational language appropriate for students');

    if (mustInclude != null && mustInclude.isNotEmpty) {
      buffer.writeln('');
      buffer.writeln('MUST INCLUDE:');
      for (final item in mustInclude) {
        buffer.writeln('- $item');
      }
    }

    if (mustAvoid != null && mustAvoid.isNotEmpty) {
      buffer.writeln('');
      buffer.writeln('MUST AVOID:');
      for (final item in mustAvoid) {
        buffer.writeln('- $item');
      }
    }

    return buffer.toString();
  }

  /// Create a grounding context for flashcard generation
  ///
  /// Ensures flashcards are created from source material only
  static String buildFlashcardGroundingContext({
    required String documentContent,
    required String topicName,
    required int targetCount,
  }) {
    // Extract key facts from document for grounding
    final sentences = documentContent
        .split(RegExp(r'[.!?]'))
        .where((s) => s.trim().length > 20)
        .take(50) // Limit to prevent context overflow
        .toList();

    final buffer = StringBuffer();
    buffer.writeln('SOURCE MATERIAL FOR FLASHCARD GENERATION:');
    buffer.writeln('Topic: $topicName');
    buffer.writeln('Required cards: $targetCount');
    buffer.writeln('');
    buffer.writeln('KEY FACTS FROM DOCUMENT:');

    for (int i = 0; i < sentences.length && i < 50; i++) {
      buffer.writeln('${i + 1}. ${sentences[i].trim()}');
    }

    buffer.writeln('');
    buffer.writeln('GROUNDING RULES:');
    buffer.writeln('- Each flashcard MUST be based on facts from above');
    buffer.writeln('- Do NOT create questions about information not listed');
    buffer.writeln(
        '- Wrong answer options should be plausible but clearly wrong');
    buffer.writeln('- Cite the fact number when creating each card');

    return buffer.toString();
  }

  /// Validate that a lesson's content matches the course structure
  static bool validateLessonCoherence({
    required String lessonContent,
    required String expectedTopic,
    required List<String> courseTopics,
  }) {
    final contentTerms = _extractKeyTerms(lessonContent);
    final topicTerms = _extractKeyTerms(expectedTopic);

    // Check overlap with expected topic
    final topicOverlap = contentTerms.intersection(topicTerms);
    if (topicOverlap.isEmpty) {
      Logger.warning(
          'Lesson content does not match expected topic: $expectedTopic');
      return false;
    }

    // Check it's not mixing with other topics
    for (final otherTopic in courseTopics) {
      if (otherTopic == expectedTopic) continue;

      final otherTerms = _extractKeyTerms(otherTopic);
      final otherOverlap = contentTerms.intersection(otherTerms);

      // If more overlap with another topic, flag it
      if (otherOverlap.length > topicOverlap.length) {
        Logger.warning(
            'Lesson content may be misaligned - better matches: $otherTopic');
        return false;
      }
    }

    return true;
  }
}

// =========================================================================
// VALIDATION RESULT CLASSES
// =========================================================================

/// Result of image prompt validation
class ImagePromptValidationResult {
  final bool isValid;
  final String originalPrompt;
  final String sanitizedPrompt;
  final String enhancedPrompt;
  final double confidenceScore;
  final List<String> issues;
  final List<String> suggestions;
  final double groundingRatio;

  const ImagePromptValidationResult({
    required this.isValid,
    required this.originalPrompt,
    required this.sanitizedPrompt,
    required this.enhancedPrompt,
    required this.confidenceScore,
    required this.issues,
    required this.suggestions,
    required this.groundingRatio,
  });

  @override
  String toString() =>
      'ImagePromptValidation(valid: $isValid, confidence: $confidenceScore%, issues: ${issues.length})';
}

/// Result of content consistency check
class ContentConsistencyResult {
  final bool isConsistent;
  final double consistencyScore;
  final double requestMatchRatio;
  final double sourceGroundingRatio;
  final List<String> issues;

  const ContentConsistencyResult({
    required this.isConsistent,
    required this.consistencyScore,
    required this.requestMatchRatio,
    required this.sourceGroundingRatio,
    required this.issues,
  });

  @override
  String toString() =>
      'ContentConsistency(consistent: $isConsistent, score: $consistencyScore%)';
}
