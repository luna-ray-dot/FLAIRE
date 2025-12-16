import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../utils/logger.dart';

/// Secure Code Execution Service
///
/// Provides sandboxed execution of student code using external API services
/// Supports: Python, JavaScript, Java, C++, C, Ruby, Go, Rust, PHP
///
/// Security Features:
/// - Isolated execution environment
/// - Resource limits (CPU, memory, time)
/// - No file system access
/// - Network isolation
/// - Automatic timeout
///
/// Uses Judge0 CE API for production-grade code execution
/// Alternative: Piston API (https://github.com/engineer-man/piston)
class CodeExecutionService {
  static const String _judge0ApiUrl = 'https://judge0-ce.p.rapidapi.com';

  // Language IDs for Judge0 CE API
  static const Map<String, int> _languageIds = {
    'python': 71, // Python 3.8.1
    'python3': 71,
    'javascript': 63, // JavaScript (Node.js 12.14.0)
    'nodejs': 63,
    'java': 62, // Java (OpenJDK 13.0.1)
    'cpp': 54, // C++ (GCC 9.2.0)
    'c++': 54,
    'c': 50, // C (GCC 9.2.0)
    'ruby': 72, // Ruby (2.7.0)
    'go': 60, // Go (1.13.5)
    'rust': 73, // Rust (1.40.0)
    'php': 68, // PHP (7.4.1)
    'csharp': 51, // C# (Mono 6.6.0.161)
    'typescript': 74, // TypeScript (3.7.4)
  };

  /// Execute code with input and return output
  ///
  /// Parameters:
  /// - [code]: Student's source code
  /// - [input]: Standard input for the program
  /// - [language]: Programming language (python, javascript, java, etc.)
  /// - [timeout]: Maximum execution time in seconds (default: 5)
  ///
  /// Returns:
  /// - [output]: Program output or error message
  /// - [status]: 'success', 'compile_error', 'runtime_error', 'timeout'
  /// - [executionTime]: Time taken in milliseconds
  /// - [memoryUsed]: Memory used in KB
  Future<Map<String, dynamic>> executeCode({
    required String code,
    required String input,
    required String language,
    int timeout = 5,
  }) async {
    try {
      final languageId = _languageIds[language.toLowerCase()];
      if (languageId == null) {
        return {
          'output': '',
          'error': 'Unsupported language: $language',
          'status': 'error',
        };
      }

      // Judge0 API key from env (optional - falls back to Piston API)
      final judge0Key =
          const String.fromEnvironment('JUDGE0_API_KEY', defaultValue: '');

      // Use Judge0 API if API key is available
      if (judge0Key.isNotEmpty) {
        return await _executeWithJudge0(
          code: code,
          input: input,
          languageId: languageId,
          timeout: timeout,
          apiKey: judge0Key,
        );
      }

      // Fallback to Piston API (free, no API key required)
      return await _executeWithPiston(
        code: code,
        input: input,
        language: language,
        timeout: timeout,
      );
    } catch (e, stackTrace) {
      Logger.error('Code execution error', null, e, stackTrace);
      return {
        'output': '',
        'error': 'Execution service error: ${e.toString()}',
        'status': 'error',
      };
    }
  }

  /// Execute code using Judge0 CE API (Production-grade)
  Future<Map<String, dynamic>> _executeWithJudge0({
    required String code,
    required String input,
    required int languageId,
    required int timeout,
    required String apiKey,
  }) async {
    try {
      // Step 1: Submit code for execution
      final submitResponse = await http
          .post(
            Uri.parse(
                '$_judge0ApiUrl/submissions?base64_encoded=true&wait=true'),
            headers: {
              'Content-Type': 'application/json',
              'X-RapidAPI-Key': apiKey,
              'X-RapidAPI-Host': 'judge0-ce.p.rapidapi.com',
            },
            body: jsonEncode({
              'source_code': base64Encode(utf8.encode(code)),
              'language_id': languageId,
              'stdin': base64Encode(utf8.encode(input)),
              'cpu_time_limit': timeout,
              'wall_time_limit': timeout + 1,
              'memory_limit': 128000, // 128 MB
              'enable_network': false,
            }),
          )
          .timeout(Duration(seconds: timeout + 10));

      if (submitResponse.statusCode != 200 &&
          submitResponse.statusCode != 201) {
        throw Exception('Judge0 API error: ${submitResponse.statusCode}');
      }

      final result = jsonDecode(submitResponse.body);

      // Decode base64 outputs
      final stdout = result['stdout'] != null
          ? utf8.decode(base64Decode(result['stdout']))
          : '';
      final stderr = result['stderr'] != null
          ? utf8.decode(base64Decode(result['stderr']))
          : '';
      final compileOutput = result['compile_output'] != null
          ? utf8.decode(base64Decode(result['compile_output']))
          : '';

      // Determine status
      final statusId = result['status']['id'] as int;
      String status;
      String error = '';

      switch (statusId) {
        case 3: // Accepted
          status = 'success';
          break;
        case 6: // Compilation Error
          status = 'compile_error';
          error = compileOutput;
          break;
        case 5: // Time Limit Exceeded
          status = 'timeout';
          error = 'Execution time limit exceeded';
          break;
        case 7: // Runtime Error (SIGSEGV)
        case 8: // Runtime Error (SIGXFSZ)
        case 9: // Runtime Error (SIGFPE)
        case 10: // Runtime Error (SIGABRT)
        case 11: // Runtime Error (NZEC)
        case 12: // Runtime Error (Other)
          status = 'runtime_error';
          error = stderr.isNotEmpty ? stderr : 'Runtime error occurred';
          break;
        default:
          status = 'error';
          error = 'Unknown error (status: $statusId)';
      }

      return {
        'output': stdout,
        'error': error,
        'status': status,
        'executionTime': result['time'] != null
            ? (double.parse(result['time']) * 1000).toInt()
            : null,
        'memoryUsed': result['memory'],
      };
    } catch (e) {
      Logger.error('Judge0 execution error', null, e);
      return {
        'output': '',
        'error': 'Judge0 API error: ${e.toString()}',
        'status': 'error',
      };
    }
  }

  /// Execute code using Piston API (Free alternative)
  Future<Map<String, dynamic>> _executeWithPiston({
    required String code,
    required String input,
    required String language,
    required int timeout,
  }) async {
    try {
      // Map language names to Piston language names
      final pistonLanguage = _mapToPistonLanguage(language);

      final response = await http
          .post(
            Uri.parse('https://emkc.org/api/v2/piston/execute'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'language': pistonLanguage,
              'version': '*', // Use latest version
              'files': [
                {
                  'content': code,
                }
              ],
              'stdin': input,
              'args': [],
              'compile_timeout': 10000, // 10 seconds
              'run_timeout': timeout * 1000,
              'compile_memory_limit': -1,
              'run_memory_limit': 128 * 1024 * 1024, // 128 MB
            }),
          )
          .timeout(Duration(seconds: timeout + 10));

      if (response.statusCode != 200) {
        throw Exception('Piston API error: ${response.statusCode}');
      }

      final result = jsonDecode(response.body);
      final run = result['run'];

      // Check for compilation errors
      if (result['compile'] != null) {
        final compile = result['compile'];
        if (compile['code'] != 0) {
          return {
            'output': compile['stdout'] ?? '',
            'error': compile['stderr'] ?? 'Compilation failed',
            'status': 'compile_error',
          };
        }
      }

      // Check execution status
      final exitCode = run['code'] as int;
      final stdout = run['stdout'] as String? ?? '';
      final stderr = run['stderr'] as String? ?? '';

      String status;
      String error = '';

      if (exitCode == 0) {
        status = 'success';
      } else if (stderr.contains('timeout') || stderr.contains('killed')) {
        status = 'timeout';
        error = 'Execution time limit exceeded';
      } else if (exitCode != 0) {
        status = 'runtime_error';
        error =
            stderr.isNotEmpty ? stderr : 'Program exited with code $exitCode';
      } else {
        status = 'success';
      }

      return {
        'output': stdout,
        'error': error,
        'status': status,
        'signal': run['signal'],
      };
    } catch (e) {
      Logger.error('Piston execution error', null, e);
      return {
        'output': '',
        'error': 'Piston API error: ${e.toString()}',
        'status': 'error',
      };
    }
  }

  /// Map language names to Piston-compatible names
  String _mapToPistonLanguage(String language) {
    final langLower = language.toLowerCase();
    switch (langLower) {
      case 'python':
      case 'python3':
        return 'python';
      case 'javascript':
      case 'nodejs':
        return 'javascript';
      case 'java':
        return 'java';
      case 'cpp':
      case 'c++':
        return 'c++';
      case 'c':
        return 'c';
      case 'ruby':
        return 'ruby';
      case 'go':
        return 'go';
      case 'rust':
        return 'rust';
      case 'php':
        return 'php';
      case 'csharp':
        return 'csharp';
      case 'typescript':
        return 'typescript';
      default:
        return langLower;
    }
  }

  /// Execute multiple test cases
  ///
  /// Returns: List of test results with outputs and status
  Future<List<Map<String, dynamic>>> executeTestCases({
    required String code,
    required List<Map<String, dynamic>> testCases,
    required String language,
    int timeout = 5,
  }) async {
    final results = <Map<String, dynamic>>[];

    for (var i = 0; i < testCases.length; i++) {
      final testCase = testCases[i];
      final input = testCase['input'] as String? ?? '';
      final expectedOutput = testCase['expectedOutput'] as String;

      try {
        final result = await executeCode(
          code: code,
          input: input,
          language: language,
          timeout: timeout,
        );

        final actualOutput = result['output'] as String;
        final passed = _compareOutputs(actualOutput, expectedOutput);

        results.add({
          'testNumber': i + 1,
          'description': testCase['description'] ?? 'Test ${i + 1}',
          'input': input,
          'expectedOutput': expectedOutput,
          'actualOutput': actualOutput,
          'passed': passed && result['status'] == 'success',
          'status': result['status'],
          'error': result['error'],
          'executionTime': result['executionTime'],
        });
      } catch (e) {
        results.add({
          'testNumber': i + 1,
          'description': testCase['description'] ?? 'Test ${i + 1}',
          'input': input,
          'expectedOutput': expectedOutput,
          'actualOutput': '',
          'passed': false,
          'status': 'error',
          'error': e.toString(),
        });
      }
    }

    return results;
  }

  /// Compare outputs with tolerance for whitespace differences
  bool _compareOutputs(String actual, String expected) {
    // Normalize outputs
    final normalizedActual = actual.trim().replaceAll(RegExp(r'\s+'), ' ');
    final normalizedExpected = expected.trim().replaceAll(RegExp(r'\s+'), ' ');

    return normalizedActual == normalizedExpected;
  }

  /// Validate code for dangerous operations before execution
  ///
  /// Returns: {safe: bool, issues: List<String>}
  Map<String, dynamic> validateCode(String code, String language) {
    final issues = <String>[];
    final codeLower = code.toLowerCase();

    // Language-specific dangerous patterns
    switch (language.toLowerCase()) {
      case 'python':
      case 'python3':
        if (codeLower.contains('import os') ||
            codeLower.contains('import sys')) {
          issues.add('System module imports (os, sys) are restricted');
        }
        if (codeLower.contains('eval(') || codeLower.contains('exec(')) {
          issues.add('Dynamic code execution (eval, exec) is restricted');
        }
        if (codeLower.contains('open(')) {
          issues.add('File operations are restricted');
        }
        break;

      case 'javascript':
      case 'nodejs':
        if (codeLower.contains('require(') &&
            (codeLower.contains('fs') || codeLower.contains('child_process'))) {
          issues.add('File system and process modules are restricted');
        }
        if (codeLower.contains('eval(')) {
          issues.add('Dynamic code execution (eval) is restricted');
        }
        break;

      case 'java':
        if (codeLower.contains('runtime.') ||
            codeLower.contains('processbuilder')) {
          issues.add('Process execution is restricted');
        }
        if (codeLower.contains('file') || codeLower.contains('fileinput')) {
          issues.add('File operations are restricted');
        }
        break;
    }

    // Check code length
    if (code.length > 50000) {
      issues.add('Code is too long (max 50,000 characters)');
    }

    return {
      'safe': issues.isEmpty,
      'issues': issues,
    };
  }
}
