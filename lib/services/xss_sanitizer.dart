/// Simple XSS sanitization utilities for user-generated content.
/// Escapes HTML special characters and strips common script/event patterns.
class XssSanitizer {
  /// Escape HTML special characters to prevent injection in rich text contexts.
  static String escapeHtml(String input) {
    return input
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&#39;');
  }

  /// Remove script tags and on* event attributes (basic hardening).
  static String stripDangerousPatterns(String input) {
    var out = input;
    // Strip <script>...</script>
    out = out.replaceAll(
        RegExp(r'<\s*script[^>]*>([\s\S]*?)<\s*/\s*script>',
            multiLine: true, caseSensitive: false),
        '');
    // Strip javascript: URLs
    out = out.replaceAll(RegExp(r'javascript:\s*', caseSensitive: false), '');
    // Strip on* event handlers like onclick=, onerror=, etc.
    out = out.replaceAll(RegExp(r'on[a-z]+\s*=', caseSensitive: false), '');
    return out;
  }

  /// Full sanitize: strip dangerous patterns then escape HTML.
  static String sanitize(String input) {
    return escapeHtml(stripDangerousPatterns(input));
  }
}
