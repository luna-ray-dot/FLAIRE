# Integration Test Fixtures

## Overview

This directory contains test fixtures for integration testing FLAIRE services.

## Required Files

### 1. sample_course.pdf
**Purpose**: Test document for ContentToFlashcardPipelineService  
**Location**: `test/fixtures/sample_course.pdf`  
**Requirements**:
- Should be a real PDF with educational content
- Recommended: 5-10 pages
- Content: Any educational topic (e.g., "Introduction to Biology", "Basic Math Concepts")

**How to add**:
```bash
# Copy any educational PDF to this location
cp ~/Downloads/my_course.pdf test/fixtures/sample_course.pdf
```

### 2. sample_course.docx (Optional)
**Purpose**: Test Word document extraction  
**Location**: `test/fixtures/sample_course.docx`

### 3. sample_course.txt (Optional)
**Purpose**: Test plain text extraction  
**Location**: `test/fixtures/sample_course.txt`

## Creating Sample Content

If you don't have a sample course file, create one:

```bash
# Create a simple test PDF using pandoc
echo "# Test Course
## Chapter 1: Introduction
This is a test course for integration testing.

## Chapter 2: Key Concepts
- Concept 1: Important idea
- Concept 2: Another important idea
- Concept 3: Third concept

## Chapter 3: Summary
Review of all concepts." > test/fixtures/sample_course.md

# Convert to PDF (requires pandoc)
pandoc test/fixtures/sample_course.md -o test/fixtures/sample_course.pdf
```

Or use an online converter:
1. Create content in Google Docs
2. Export as PDF
3. Save to `test/fixtures/sample_course.pdf`

## File Requirements

- **Max size**: 10MB
- **Supported formats**: PDF, DOCX, TXT
- **Content**: Educational/academic content preferred
- **Language**: English (for best AI analysis results)

## Security Note

⚠️ **DO NOT commit actual course materials**:
- Use generic test content only
- Avoid copyrighted materials
- Add `*.pdf`, `*.docx` to `.gitignore`

## .gitignore Entry

Add to your `.gitignore`:
```
# Test fixtures
test/fixtures/*.pdf
test/fixtures/*.docx
test/fixtures/*.txt
!test/fixtures/README.md
```
