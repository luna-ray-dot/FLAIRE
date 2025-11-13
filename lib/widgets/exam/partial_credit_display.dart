import 'package:flutter/material.dart';

/// Widget to display partial credit breakdown for exam questions
/// Shows fractional points, rubric details, test results, and feedback
class PartialCreditDisplay extends StatelessWidget {
  const PartialCreditDisplay({
    super.key,
    required this.questionType,
    required this.pointsEarned,
    required this.maxPoints,
    this.feedback,
    this.strengths,
    this.improvements,
    this.grammarIssues,
    this.structureIssues,
    this.keyPointsCovered,
    this.keyPointsMissing,
    this.testResults,
    this.passedTests,
    this.totalTests,
    this.workShown,
    this.quality,
  });

  final String questionType;
  final double pointsEarned;
  final double maxPoints;
  final String? feedback;
  final List<String>? strengths;
  final List<String>? improvements;
  final List<String>? grammarIssues;
  final List<String>? structureIssues;
  final List<String>? keyPointsCovered;
  final List<String>? keyPointsMissing;
  final List<Map<String, dynamic>>? testResults;
  final int? passedTests;
  final int? totalTests;
  final String? workShown;
  final int? quality;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _getGradientColors(),
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Points header
          _buildPointsHeader(),
          const SizedBox(height: 16),

          // Question-type-specific breakdown
          if (questionType == 'essay') _buildEssayBreakdown(),
          if (questionType == 'code') _buildCodeBreakdown(),
          if (questionType == 'math') _buildMathBreakdown(),
          if (questionType == 'short_answer') _buildShortAnswerBreakdown(),

          // General feedback
          if (feedback != null && feedback!.isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildFeedbackSection(),
          ],
        ],
      ),
    );
  }

  /// Get gradient colors based on score percentage
  List<Color> _getGradientColors() {
    final percentage = maxPoints > 0 ? pointsEarned / maxPoints : 0.0;

    if (percentage >= 0.9) {
      // Excellent: Green gradient
      return [Colors.green.shade400, Colors.teal.shade400];
    } else if (percentage >= 0.7) {
      // Good: Blue gradient
      return [Colors.blue.shade400, Colors.cyan.shade400];
    } else if (percentage >= 0.5) {
      // Fair: Orange gradient
      return [Colors.orange.shade400, Colors.amber.shade400];
    } else {
      // Needs improvement: Red gradient
      return [Colors.red.shade400, Colors.pink.shade400];
    }
  }

  /// Build points header with circular progress indicator
  Widget _buildPointsHeader() {
    final percentage = maxPoints > 0 ? pointsEarned / maxPoints : 0.0;

    return Row(
      children: [
        // Circular progress indicator
        SizedBox(
          width: 80,
          height: 80,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CircularProgressIndicator(
                value: percentage,
                strokeWidth: 8,
                backgroundColor: Colors.white.withValues(alpha: 0.3),
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
              ),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${(percentage * 100).toStringAsFixed(0)}%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        // Points text
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Points Earned',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${pointsEarned.toStringAsFixed(1)} / ${maxPoints.toStringAsFixed(0)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (quality != null) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    ...List.generate(5, (index) {
                      return Icon(
                        index < quality! ? Icons.star : Icons.star_border,
                        color: Colors.amber.shade300,
                        size: 20,
                      );
                    }),
                    const SizedBox(width: 8),
                    Text(
                      'Quality: $quality/5',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// Build essay-specific breakdown
  Widget _buildEssayBreakdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Strengths
        if (strengths != null && strengths!.isNotEmpty) ...[
          _buildSectionHeader('✅ Strengths', Colors.green.shade100),
          const SizedBox(height: 8),
          ...strengths!.map(
              (strength) => _buildBulletPoint(strength, Colors.green.shade100)),
          const SizedBox(height: 12),
        ],

        // Key points covered
        if (keyPointsCovered != null && keyPointsCovered!.isNotEmpty) ...[
          _buildSectionHeader('🎯 Key Points Addressed', Colors.blue.shade100),
          const SizedBox(height: 8),
          ...keyPointsCovered!
              .map((point) => _buildBulletPoint(point, Colors.blue.shade100)),
          const SizedBox(height: 12),
        ],

        // Key points missing
        if (keyPointsMissing != null && keyPointsMissing!.isNotEmpty) ...[
          _buildSectionHeader('⚠️ Key Points Missing', Colors.orange.shade100),
          const SizedBox(height: 8),
          ...keyPointsMissing!
              .map((point) => _buildBulletPoint(point, Colors.orange.shade100)),
          const SizedBox(height: 12),
        ],

        // Improvements
        if (improvements != null && improvements!.isNotEmpty) ...[
          _buildSectionHeader(
              '💡 Areas for Improvement', Colors.amber.shade100),
          const SizedBox(height: 8),
          ...improvements!.map((improvement) =>
              _buildBulletPoint(improvement, Colors.amber.shade100)),
          const SizedBox(height: 12),
        ],

        // Grammar issues
        if (grammarIssues != null && grammarIssues!.isNotEmpty) ...[
          _buildSectionHeader('📝 Grammar & Style', Colors.pink.shade100),
          const SizedBox(height: 8),
          ...grammarIssues!
              .map((issue) => _buildBulletPoint(issue, Colors.pink.shade100)),
          const SizedBox(height: 12),
        ],

        // Structure issues
        if (structureIssues != null && structureIssues!.isNotEmpty) ...[
          _buildSectionHeader(
              '🏗️ Structure & Organization', Colors.purple.shade100),
          const SizedBox(height: 8),
          ...structureIssues!
              .map((issue) => _buildBulletPoint(issue, Colors.purple.shade100)),
        ],
      ],
    );
  }

  /// Build code-specific breakdown with test results
  Widget _buildCodeBreakdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Test results summary
        if (passedTests != null && totalTests != null) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(
                  passedTests == totalTests
                      ? Icons.check_circle
                      : Icons.warning_amber_rounded,
                  color: passedTests == totalTests
                      ? Colors.green.shade100
                      : Colors.orange.shade100,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Test Results',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$passedTests / $totalTests tests passed',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                // Progress circle
                SizedBox(
                  width: 50,
                  height: 50,
                  child: CircularProgressIndicator(
                    value: totalTests! > 0 ? passedTests! / totalTests! : 0.0,
                    strokeWidth: 5,
                    backgroundColor: Colors.white.withValues(alpha: 0.3),
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Individual test results
        if (testResults != null && testResults!.isNotEmpty) ...[
          _buildSectionHeader('📊 Test Details', Colors.white),
          const SizedBox(height: 8),
          ...testResults!.map((test) => _buildTestResultItem(test)),
        ],

        // Code strengths
        if (strengths != null && strengths!.isNotEmpty) ...[
          const SizedBox(height: 12),
          _buildSectionHeader('✅ Code Strengths', Colors.green.shade100),
          const SizedBox(height: 8),
          ...strengths!.map(
              (strength) => _buildBulletPoint(strength, Colors.green.shade100)),
        ],

        // Code improvements
        if (improvements != null && improvements!.isNotEmpty) ...[
          const SizedBox(height: 12),
          _buildSectionHeader('💡 Code Improvements', Colors.amber.shade100),
          const SizedBox(height: 8),
          ...improvements!.map((improvement) =>
              _buildBulletPoint(improvement, Colors.amber.shade100)),
        ],
      ],
    );
  }

  /// Build math-specific breakdown
  Widget _buildMathBreakdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Work shown
        if (workShown != null && workShown!.isNotEmpty) ...[
          _buildSectionHeader('📐 Work Shown', Colors.blue.shade100),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              workShown!,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontFamily: 'monospace',
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],

        // General feedback for partial credit
        if (feedback != null && pointsEarned < maxPoints) ...[
          _buildSectionHeader('💡 Grading Notes', Colors.amber.shade100),
          const SizedBox(height: 8),
          _buildBulletPoint(feedback!, Colors.amber.shade100),
        ],
      ],
    );
  }

  /// Build short answer breakdown
  Widget _buildShortAnswerBreakdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (strengths != null && strengths!.isNotEmpty) ...[
          _buildSectionHeader('✅ Strengths', Colors.green.shade100),
          const SizedBox(height: 8),
          ...strengths!.map(
              (strength) => _buildBulletPoint(strength, Colors.green.shade100)),
          const SizedBox(height: 12),
        ],
        if (improvements != null && improvements!.isNotEmpty) ...[
          _buildSectionHeader('💡 Improvements', Colors.amber.shade100),
          const SizedBox(height: 8),
          ...improvements!.map((improvement) =>
              _buildBulletPoint(improvement, Colors.amber.shade100)),
        ],
      ],
    );
  }

  /// Build general feedback section
  Widget _buildFeedbackSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('📝 Detailed Feedback', Colors.white),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            feedback!,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }

  /// Build section header
  Widget _buildSectionHeader(String title, Color iconColor) {
    return Text(
      title,
      style: TextStyle(
        color: iconColor,
        fontSize: 14,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  /// Build bullet point item
  Widget _buildBulletPoint(String text, Color bulletColor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, left: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 6, right: 8),
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: bulletColor,
              shape: BoxShape.circle,
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Build test result item
  Widget _buildTestResultItem(Map<String, dynamic> test) {
    final passed = test['passed'] as bool? ?? false;
    final testNumber = test['testNumber'] as int? ?? 0;
    final description = test['description'] as String? ?? 'Test $testNumber';
    final input = test['input'] as String?;
    final expectedOutput = test['expectedOutput'] as String?;
    final actualOutput = test['actualOutput'] as String?;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: passed
            ? Colors.green.withValues(alpha: 0.2)
            : Colors.red.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: passed ? Colors.green.shade200 : Colors.red.shade200,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                passed ? Icons.check_circle : Icons.cancel,
                color: passed ? Colors.green.shade100 : Colors.red.shade100,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  description,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          if (!passed && input != null) ...[
            const SizedBox(height: 8),
            _buildTestDetail('Input', input),
          ],
          if (!passed && expectedOutput != null) ...[
            const SizedBox(height: 4),
            _buildTestDetail('Expected', expectedOutput),
          ],
          if (!passed && actualOutput != null) ...[
            const SizedBox(height: 4),
            _buildTestDetail('Got', actualOutput),
          ],
        ],
      ),
    );
  }

  /// Build test detail row
  Widget _buildTestDetail(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 70,
          child: Text(
            '$label:',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontFamily: 'monospace',
            ),
          ),
        ),
      ],
    );
  }
}
