# 🧪 Educational Maps - Test Plan

## ✅ Testing Status: Ready for QA

---

## 📋 Test Overview

### Scope
- Educational Maps feature (Priority 1 implementation)
- AI-powered location context generation
- Subject-specific content adaptation
- Quiz question generation
- Error handling and edge cases

### Test Environment
- Device: All platforms (iOS, Android, Web)
- Network: WiFi, 4G/5G, Offline scenarios
- AI Service: Gemini 2.0 Flash Experimental
- Maps API: Google Static Maps

### Test Duration
- Estimated: 2-3 hours for complete test suite
- Quick smoke test: 15 minutes

---

## 🎯 Test Categories

### 1. Functional Tests
### 2. Subject Integration Tests
### 3. Content Quality Tests
### 4. Error Handling Tests
### 5. Performance Tests
### 6. UI/UX Tests
### 7. Edge Case Tests

---

## 1️⃣ Functional Tests

### Test 1.1: Basic Keyword Detection
**Objective:** Verify trigger keywords activate the feature

| Test Case | Input | Expected Result | Status |
|-----------|-------|----------------|--------|
| 1.1.1 | "show map paris" | Maps dialog opens | ⬜ |
| 1.1.2 | "find location tokyo" | Maps dialog opens | ⬜ |
| 1.1.3 | "directions to london" | Maps dialog opens | ⬜ |
| 1.1.4 | "SHOW MAP NEW YORK" | Maps dialog opens (case insensitive) | ⬜ |
| 1.1.5 | "Show Map Berlin" | Maps dialog opens | ⬜ |
| 1.1.6 | "show me a map of rome" | Should NOT trigger (doesn't match pattern) | ⬜ |

**Pass Criteria:** Cases 1.1.1-1.1.5 trigger, 1.1.6 doesn't trigger

---

### Test 1.2: Location Extraction
**Objective:** Verify location is correctly extracted from input

| Test Case | Input | Extracted Location | Status |
|-----------|-------|-------------------|--------|
| 1.2.1 | "show map eiffel tower" | "eiffel tower" | ⬜ |
| 1.2.2 | "find location amazon rainforest" | "amazon rainforest" | ⬜ |
| 1.2.3 | "show map    paris   " | "paris" (trimmed) | ⬜ |
| 1.2.4 | "show map" | "" (empty, shows dialog) | ⬜ |

**Pass Criteria:** Locations extracted correctly, whitespace trimmed

---

### Test 1.3: AI Content Generation
**Objective:** Verify AI generates all required content

| Component | Expected | Status |
|-----------|----------|--------|
| 1.3.1 Explanation | 2-3 sentences present | ⬜ |
| 1.3.2 Key Facts | Exactly 5 facts | ⬜ |
| 1.3.3 Related Topics | 3 topics | ⬜ |
| 1.3.4 Quiz Questions | 2 questions | ⬜ |
| 1.3.5 Historical Significance | Present and relevant | ⬜ |
| 1.3.6 Scientific Relevance | Present and relevant | ⬜ |
| 1.3.7 Cultural Importance | Present and relevant | ⬜ |

**Test Input:** "show map statue of liberty"
**Pass Criteria:** All 7 components present in response

---

### Test 1.4: Quiz Question Format
**Objective:** Verify quiz questions are properly formatted

| Test Case | Expected | Status |
|-----------|----------|--------|
| 1.4.1 | Question text present | ⬜ |
| 1.4.2 | 4 options (A, B, C, D) | ⬜ |
| 1.4.3 | Correct answer marked with ✅ | ⬜ |
| 1.4.4 | Explanation provided | ⬜ |
| 1.4.5 | Options are relevant | ⬜ |

**Test Input:** "show map colosseum"
**Pass Criteria:** Quiz displays correctly with all elements

---

### Test 1.5: Map Visualization
**Objective:** Verify map image displays when coordinates available

| Test Case | Input | Expected Result | Status |
|-----------|-------|----------------|--------|
| 1.5.1 | "show map 37.7749,-122.4194" | Map image of SF displays | ⬜ |
| 1.5.2 | "show map 48.8566,2.3522" | Map image of Paris displays | ⬜ |
| 1.5.3 | "show map golden gate bridge" | Attempts geocoding, may show map | ⬜ |
| 1.5.4 | "show map xyz123invalid" | No map, educational content only | ⬜ |

**Pass Criteria:** 
- Coordinate inputs show maps
- Named locations attempt geocoding
- Content displays even without map

---

## 2️⃣ Subject Integration Tests

### Test 2.1: History Subject
**Setup:** Select "History" subject in AI Tutor

| Test Case | Input | Expected Focus | Status |
|-----------|-------|---------------|--------|
| 2.1.1 | "show map gettysburg" | Battle details, dates, historical events | ⬜ |
| 2.1.2 | "show map pompeii" | Eruption, Roman history, archaeological | ⬜ |
| 2.1.3 | "show map berlin wall" | Cold War, division, reunification | ⬜ |

**Verification:**
- [ ] Content emphasizes historical events
- [ ] Key facts focus on dates and historical significance
- [ ] Quiz questions test historical knowledge
- [ ] Historical significance section is detailed

---

### Test 2.2: Geography Subject
**Setup:** Select "Geography" subject in AI Tutor

| Test Case | Input | Expected Focus | Status |
|-----------|-------|---------------|--------|
| 2.2.1 | "show map himalayas" | Mountains, elevation, physical features | ⬜ |
| 2.2.2 | "show map amazon river" | River system, tributaries, geography | ⬜ |
| 2.2.3 | "show map sahara desert" | Desert geography, climate, regions | ⬜ |

**Verification:**
- [ ] Content emphasizes physical features
- [ ] Key facts focus on geography and measurements
- [ ] Quiz questions test geographical knowledge
- [ ] Scientific relevance discusses geographical processes

---

### Test 2.3: Science Subject
**Setup:** Select "Science" subject in AI Tutor

| Test Case | Input | Expected Focus | Status |
|-----------|-------|---------------|--------|
| 2.3.1 | "show map yellowstone" | Geysers, geology, ecosystem | ⬜ |
| 2.3.2 | "show map galapagos" | Evolution, species, Darwin | ⬜ |
| 2.3.3 | "show map great barrier reef" | Coral, marine biology, ecosystem | ⬜ |

**Verification:**
- [ ] Content emphasizes scientific aspects
- [ ] Key facts focus on scientific phenomena
- [ ] Quiz questions test scientific knowledge
- [ ] Scientific relevance section is detailed

---

### Test 2.4: General (No Subject)
**Setup:** No subject selected

| Test Case | Input | Expected Focus | Status |
|-----------|-------|---------------|--------|
| 2.4.1 | "show map sydney" | Balanced: history + geography + culture | ⬜ |
| 2.4.2 | "show map tokyo" | Mix of all aspects | ⬜ |

**Verification:**
- [ ] Content covers multiple aspects
- [ ] No single focus dominates
- [ ] All significance sections present

---

## 3️⃣ Content Quality Tests

### Test 3.1: Explanation Quality
**Objective:** Verify explanation is clear and educational

| Test Case | Location | Check | Status |
|-----------|----------|-------|--------|
| 3.1.1 | "eiffel tower" | 2-3 sentences | ⬜ |
| 3.1.2 | | Explains why location matters | ⬜ |
| 3.1.3 | | Easy to understand | ⬜ |
| 3.1.4 | | Factually accurate | ⬜ |

---

### Test 3.2: Key Facts Quality
**Objective:** Verify facts are relevant and interesting

| Test Case | Requirement | Status |
|-----------|------------|--------|
| 3.2.1 | Exactly 5 facts | ⬜ |
| 3.2.2 | Facts are unique (no duplicates) | ⬜ |
| 3.2.3 | Facts are relevant to location | ⬜ |
| 3.2.4 | Facts are interesting/educational | ⬜ |
| 3.2.5 | Facts are concise (1-2 sentences each) | ⬜ |

**Test Input:** "show map taj mahal"

---

### Test 3.3: Related Topics Quality
**Objective:** Verify topics are relevant and useful

| Test Case | Requirement | Status |
|-----------|------------|--------|
| 3.3.1 | Exactly 3 topics | ⬜ |
| 3.3.2 | Topics are related to location | ⬜ |
| 3.3.3 | Topics are diverse (not redundant) | ⬜ |
| 3.3.4 | Topics suitable for further learning | ⬜ |

**Test Input:** "show map pyramids of giza"

---

### Test 3.4: Quiz Quality
**Objective:** Verify quiz questions are educational

| Test Case | Requirement | Status |
|-----------|------------|--------|
| 3.4.1 | Questions are clear | ⬜ |
| 3.4.2 | 4 options per question | ⬜ |
| 3.4.3 | Only 1 correct answer | ⬜ |
| 3.4.4 | Options are plausible | ⬜ |
| 3.4.5 | Explanations are educational | ⬜ |
| 3.4.6 | Difficulty is appropriate | ⬜ |

**Test Input:** "show map mount everest"

---

## 4️⃣ Error Handling Tests

### Test 4.1: Network Errors
**Objective:** Verify graceful handling of network issues

| Test Case | Setup | Expected Behavior | Status |
|-----------|-------|-------------------|--------|
| 4.1.1 | Disable WiFi | Shows helpful error message | ⬜ |
| 4.1.2 | | Explains network issue | ⬜ |
| 4.1.3 | | Suggests troubleshooting | ⬜ |
| 4.1.4 | | Removes loading message | ⬜ |
| 4.1.5 | | No app crash | ⬜ |

**Test Input:** "show map london" (with network disabled)

**Expected Error Message:**
```
❌ Unable to generate educational map for **london**.

This could be due to:
• Network connection issues
• AI service unavailable
• Invalid location name

Please try:
• Checking your connection
• Using a more specific location name
• Trying again in a moment
```

---

### Test 4.2: Invalid Locations
**Objective:** Verify handling of nonsense inputs

| Test Case | Input | Expected | Status |
|-----------|-------|----------|--------|
| 4.2.1 | "show map asdfghjkl" | Error message or generic response | ⬜ |
| 4.2.2 | "show map 123456" | Error message or generic response | ⬜ |
| 4.2.3 | "show map !@#$%^" | Error message or generic response | ⬜ |

**Pass Criteria:** No crashes, helpful error messages

---

### Test 4.3: Empty Input
**Objective:** Verify handling of empty location

| Test Case | Input | Expected | Status |
|-----------|-------|----------|--------|
| 4.3.1 | "show map" | Opens input dialog | ⬜ |
| 4.3.2 | "show map   " (spaces) | Opens input dialog | ⬜ |
| 4.3.3 | Dialog → Click Explore with empty field | No action or error | ⬜ |

---

### Test 4.4: API Rate Limits
**Objective:** Verify handling of API limits (if applicable)

| Test Case | Setup | Expected | Status |
|-----------|-------|----------|--------|
| 4.4.1 | Rapid requests (10 in 10 seconds) | All process or rate limit message | ⬜ |
| 4.4.2 | After rate limit | Clear error message | ⬜ |

---

### Test 4.5: Missing API Keys
**Objective:** Verify handling when API keys are invalid

| Test Case | Setup | Expected | Status |
|-----------|-------|----------|--------|
| 4.5.1 | Invalid GEMINI_API_KEY | Error message | ⬜ |
| 4.5.2 | Invalid GOOGLE_MAPS_API_KEY | Content displays, no map image | ⬜ |

---

## 5️⃣ Performance Tests

### Test 5.1: Response Time
**Objective:** Verify acceptable loading times

| Test Case | Location | Max Time | Actual | Status |
|-----------|----------|----------|--------|--------|
| 5.1.1 | "paris" | 6 seconds | ___s | ⬜ |
| 5.1.2 | "tokyo" | 6 seconds | ___s | ⬜ |
| 5.1.3 | "london" | 6 seconds | ___s | ⬜ |

**Pass Criteria:** All responses under 6 seconds

---

### Test 5.2: Loading States
**Objective:** Verify loading message displays properly

| Test Case | Check | Status |
|-----------|-------|--------|
| 5.2.1 | Loading message appears immediately | ⬜ |
| 5.2.2 | Progress indicators visible | ⬜ |
| 5.2.3 | Loading removed after success | ⬜ |
| 5.2.4 | Loading removed after error | ⬜ |

---

### Test 5.3: Multiple Requests
**Objective:** Verify handling of sequential requests

| Test Case | Action | Expected | Status |
|-----------|--------|----------|--------|
| 5.3.1 | Request 1: "paris" | Completes successfully | ⬜ |
| 5.3.2 | Request 2: "tokyo" (immediately after) | Completes successfully | ⬜ |
| 5.3.3 | Request 3: "london" (immediately after) | Completes successfully | ⬜ |

**Pass Criteria:** All requests complete, no conflicts

---

## 6️⃣ UI/UX Tests

### Test 6.1: Message Display
**Objective:** Verify messages display correctly in chat

| Test Case | Check | Status |
|-----------|-------|--------|
| 6.1.1 | User message shows request | ⬜ |
| 6.1.2 | AI message shows educational content | ⬜ |
| 6.1.3 | Map image displays (if available) | ⬜ |
| 6.1.4 | Quiz message displays separately | ⬜ |
| 6.1.5 | Markdown formatting correct | ⬜ |
| 6.1.6 | Icons display (📍, 🏛️, 🔬, 🎨, 🔗) | ⬜ |

---

### Test 6.2: Scroll Behavior
**Objective:** Verify chat scrolls to show new content

| Test Case | Action | Expected | Status |
|-----------|--------|----------|--------|
| 6.2.1 | Generate map | Scrolls to bottom automatically | ⬜ |
| 6.2.2 | Long content | All content visible with scroll | ⬜ |

---

### Test 6.3: Input Dialog
**Objective:** Verify input dialog works correctly

| Test Case | Check | Status |
|-----------|-------|--------|
| 6.3.1 | Dialog opens on "show map" | ⬜ |
| 6.3.2 | TextField is focused | ⬜ |
| 6.3.3 | Placeholder text visible | ⬜ |
| 6.3.4 | Cancel button works | ⬜ |
| 6.3.5 | Explore button works | ⬜ |
| 6.3.6 | Enter key submits | ⬜ |

---

### Test 6.4: Responsive Design
**Objective:** Verify feature works on different screen sizes

| Test Case | Device | Status |
|-----------|--------|--------|
| 6.4.1 | Phone (small screen) | ⬜ |
| 6.4.2 | Tablet (medium screen) | ⬜ |
| 6.4.3 | Desktop (large screen) | ⬜ |

**Pass Criteria:** Content displays properly on all sizes

---

## 7️⃣ Edge Case Tests

### Test 7.1: Special Characters
**Objective:** Verify handling of special characters in location names

| Test Case | Input | Expected | Status |
|-----------|-------|----------|--------|
| 7.1.1 | "show map São Paulo" | Handles accents | ⬜ |
| 7.1.2 | "show map Chichén Itzá" | Handles special chars | ⬜ |
| 7.1.3 | "show map Zürich" | Handles umlauts | ⬜ |

---

### Test 7.2: Very Long Location Names
**Objective:** Verify handling of long inputs

| Test Case | Input | Expected | Status |
|-----------|-------|----------|--------|
| 7.2.1 | "show map Llanfairpwllgwyngyllgogerychwyrndrobwllllantysiliogogogoch" | Processes correctly | ⬜ |
| 7.2.2 | 200+ character location name | Handles or truncates gracefully | ⬜ |

---

### Test 7.3: Coordinates Edge Cases
**Objective:** Verify coordinate parsing

| Test Case | Input | Expected | Status |
|-----------|-------|----------|--------|
| 7.3.1 | "show map 0,0" | Valid (Gulf of Guinea) | ⬜ |
| 7.3.2 | "show map -90,180" | Valid (Antarctica) | ⬜ |
| 7.3.3 | "show map 91,0" | Invalid (out of range) | ⬜ |
| 7.3.4 | "show map 0,181" | Invalid (out of range) | ⬜ |

---

### Test 7.4: Conversation Context
**Objective:** Verify conversation title affects content

| Test Case | Setup | Expected | Status |
|-----------|-------|----------|--------|
| 7.4.1 | Conversation: "World War II" → "show map normandy" | WW2-related context | ⬜ |
| 7.4.2 | Conversation: "Climate Change" → "show map amazon" | Climate-related context | ⬜ |

---

## 📊 Test Summary Template

### Execution Date: __________
### Tester: __________
### Build/Version: __________

| Category | Total Tests | Passed | Failed | Blocked | Pass Rate |
|----------|------------|--------|--------|---------|-----------|
| Functional | 20 | ___ | ___ | ___ | ___% |
| Subject Integration | 12 | ___ | ___ | ___ | ___% |
| Content Quality | 20 | ___ | ___ | ___ | ___% |
| Error Handling | 15 | ___ | ___ | ___ | ___% |
| Performance | 10 | ___ | ___ | ___ | ___% |
| UI/UX | 15 | ___ | ___ | ___ | ___% |
| Edge Cases | 15 | ___ | ___ | ___ | ___% |
| **TOTAL** | **107** | ___ | ___ | ___ | ___% |

### Pass Criteria
- ✅ **Green Light (95%+):** Ready for production
- ⚠️ **Yellow Light (85-94%):** Minor fixes needed
- 🔴 **Red Light (<85%):** Significant issues, not ready

---

## 🐛 Bug Report Template

### Bug ID: ___
### Severity: [Critical / High / Medium / Low]
### Test Case: ___
### Date Found: ___

**Steps to Reproduce:**
1. 
2. 
3. 

**Expected Result:**


**Actual Result:**


**Screenshots/Logs:**


**Environment:**
- Device: 
- OS: 
- Build: 

---

## ✅ Quick Smoke Test (15 minutes)

For rapid verification, run these essential tests:

### 1. Basic Functionality (5 min)
- [ ] "show map paris" → Generates content ✅
- [ ] Content has 5 facts ✅
- [ ] Quiz questions appear ✅
- [ ] No errors or crashes ✅

### 2. Subject Integration (3 min)
- [ ] Select History → "show map gettysburg" → History focus ✅
- [ ] Select Science → "show map yellowstone" → Science focus ✅

### 3. Error Handling (3 min)
- [ ] "show map asdfghjkl" → Error handled gracefully ✅
- [ ] "show map" → Input dialog appears ✅

### 4. UI/UX (4 min)
- [ ] Loading message appears ✅
- [ ] Content formatted correctly ✅
- [ ] Scrolls to bottom ✅
- [ ] Looks professional ✅

**Smoke Test Result:** [✅ PASS / ❌ FAIL]

---

## 📝 Test Data Sets

### Popular Locations (Quick Tests)
```
show map eiffel tower
show map statue of liberty
show map great wall of china
show map taj mahal
show map colosseum
show map pyramids of giza
show map machu picchu
show map stonehenge
show map angkor wat
show map petra
```

### Historical Locations (Subject Tests)
```
show map gettysburg
show map pompeii
show map normandy
show map pearl harbor
show map berlin wall
show map hiroshima
show map auschwitz
show map independence hall
show map versailles
show map kremlin
```

### Natural Locations (Geography/Science Tests)
```
show map grand canyon
show map mount everest
show map amazon rainforest
show map great barrier reef
show map yellowstone
show map sahara desert
show map niagara falls
show map galapagos islands
show map mount vesuvius
show map himalayas
```

### Coordinates (Edge Cases)
```
show map 37.7749,-122.4194  (San Francisco)
show map 48.8566,2.3522      (Paris)
show map -33.8688,151.2093   (Sydney)
show map 0,0                  (Gulf of Guinea)
show map -90,0                (South Pole)
```

---

## 🎯 Acceptance Criteria

### Must Have (Blocking)
- ✅ All functional tests pass
- ✅ Zero crashes
- ✅ All error cases handled gracefully
- ✅ Subject integration works
- ✅ Content quality is high
- ✅ Response time under 6 seconds

### Should Have (Important)
- ✅ 95%+ test pass rate
- ✅ All UI elements display correctly
- ✅ Quiz questions are educational
- ✅ Related topics are relevant
- ✅ Loading states are smooth

### Nice to Have (Enhancement)
- ✅ Response time under 4 seconds
- ✅ 100% test pass rate
- ✅ Exceptional content quality
- ✅ Perfect UI polish

---

## 🚀 Test Execution Instructions

### Prerequisites
1. Build and install latest version
2. Configure API keys in `.env`:
   - `GEMINI_API_KEY`
   - `GOOGLE_MAPS_API_KEY`
3. Ensure network connectivity
4. Clear app data for fresh test

### Execution Steps
1. **Functional Tests** (30 min)
   - Follow test cases 1.1 - 1.5
   - Document results in checklist

2. **Subject Integration** (20 min)
   - Follow test cases 2.1 - 2.4
   - Test each subject thoroughly

3. **Content Quality** (20 min)
   - Follow test cases 3.1 - 3.4
   - Verify content accuracy

4. **Error Handling** (20 min)
   - Follow test cases 4.1 - 4.5
   - Test all error scenarios

5. **Performance** (15 min)
   - Follow test cases 5.1 - 5.3
   - Measure response times

6. **UI/UX** (20 min)
   - Follow test cases 6.1 - 6.4
   - Test on multiple devices

7. **Edge Cases** (15 min)
   - Follow test cases 7.1 - 7.4
   - Test unusual inputs

### Reporting
1. Mark each test: ✅ Pass / ❌ Fail / ⚠️ Blocked
2. File bugs for failures
3. Calculate pass rate
4. Provide go/no-go recommendation

---

## 📞 Support

### Issues During Testing
- Check `.env` file has valid API keys
- Verify network connectivity
- Review logs for error messages
- Restart app if needed

### Questions
- Refer to `✅_EDUCATIONAL_MAPS_COMPLETE.md`
- Check `⚡_EDUCATIONAL_MAPS_QUICK_START.md`
- Review code comments

---

*Educational Maps Test Plan*
*Complete QA coverage for Priority 1 implementation*
*Status: ✅ Ready for Testing*
