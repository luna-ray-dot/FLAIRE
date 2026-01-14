#!/bin/bash
# Fix all deprecated .withOpacity() calls to use .withValues(alpha:)

echo "🔧 Fixing deprecated .withOpacity() → .withValues(alpha:) ..."

# Find all .dart files and replace withOpacity with withValues(alpha:)
find lib/ -name "*.dart" -type f -exec sed -i 's/\.withOpacity(\([^)]*\))/.withValues(alpha: \1)/g' {} +

echo "✅ Fixed all deprecated withOpacity calls!"
echo "Running flutter analyze to verify..."

flutter analyze --no-pub
