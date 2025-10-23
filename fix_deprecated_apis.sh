#!/bin/bash

# Script to fix deprecated Flutter APIs
echo "Fixing deprecated Flutter APIs..."

# Fix withOpacity deprecations
echo "Fixing withOpacity deprecations..."
find lib -name "*.dart" -exec sed -i 's/\.withOpacity(\([^)]*\))/\.withValues(alpha: \1)/g' {} \;

# Fix surfaceVariant deprecations
echo "Fixing surfaceVariant deprecations..."
find lib -name "*.dart" -exec sed -i 's/surfaceVariant/surfaceContainerHighest/g' {} \;

# Fix activeColor deprecations
echo "Fixing activeColor deprecations..."
find lib -name "*.dart" -exec sed -i 's/activeColor:/activeThumbColor:/g' {} \;

echo "Deprecated API fixes completed!"
