/// AI Tutor conversation templates and knowledge base
/// Pre-made helpful conversations for various subjects
class AiConversationTemplatesSeed {
  static List<Map<String, dynamic>> getConversationTemplates() {
    return [
      // ============================================================================
      // MATHEMATICS TEMPLATES
      // ============================================================================
      {
        'id': 'math_algebra_intro',
        'subject': 'Mathematics',
        'topic': 'Algebra Basics',
        'difficulty': 'beginner',
        'title': 'Understanding Variables',
        'conversation': [
          {
            'role': 'user',
            'message': 'What is a variable in algebra?',
          },
          {
            'role': 'assistant',
            'message':
                'Great question! A variable is a symbol (usually a letter like x, y, or z) that represents an unknown value. Think of it as a placeholder for a number we don\'t know yet.\n\nFor example, in the equation "x + 5 = 10", x is the variable representing the unknown number. Can you guess what x equals?',
          },
          {
            'role': 'user',
            'message': 'Is it 5?',
          },
          {
            'role': 'assistant',
            'message':
                'Exactly! 🎯 x = 5 because 5 + 5 = 10.\n\nVariables are powerful because they let us:\n1. Represent unknown quantities\n2. Write general formulas (like A = πr² for circle area)\n3. Solve problems systematically\n\nWould you like to try solving another equation with variables?',
          },
        ],
        'keyPoints': [
          'Variables represent unknown values',
          'Common variables: x, y, z',
          'Used to solve equations and write formulas',
        ],
        'relatedTopics': [
          'Solving equations',
          'Algebraic expressions',
          'Order of operations',
        ],
      },

      {
        'id': 'math_geometry_pythagorean',
        'subject': 'Mathematics',
        'topic': 'Geometry',
        'difficulty': 'intermediate',
        'title': 'Pythagorean Theorem Explained',
        'conversation': [
          {
            'role': 'user',
            'message': 'Can you explain the Pythagorean theorem?',
          },
          {
            'role': 'assistant',
            'message':
                'Absolutely! The Pythagorean theorem is one of the most famous formulas in math. It states:\n\n**a² + b² = c²**\n\nWhere:\n- a and b are the lengths of the two shorter sides (legs) of a right triangle\n- c is the length of the longest side (hypotenuse)\n\nVisually, if you draw squares on each side of a right triangle, the areas of the two smaller squares add up to equal the area of the largest square!',
          },
          {
            'role': 'user',
            'message': 'How do I use it to find a missing side?',
          },
          {
            'role': 'assistant',
            'message':
                'Great question! Let\'s try an example:\n\nImagine a right triangle with legs of 3 and 4. What\'s the hypotenuse?\n\n**Step 1:** Write the formula: a² + b² = c²\n**Step 2:** Plug in values: 3² + 4² = c²\n**Step 3:** Calculate: 9 + 16 = c²\n**Step 4:** Simplify: 25 = c²\n**Step 5:** Take square root: c = 5\n\nThe hypotenuse is 5! This is called a "3-4-5 triangle" - a famous Pythagorean triple.\n\nWant to try one yourself?',
          },
        ],
        'keyPoints': [
          'Formula: a² + b² = c²',
          'Only works for right triangles',
          'Pythagorean triples: 3-4-5, 5-12-13, 8-15-17',
        ],
        'relatedTopics': [
          'Right triangles',
          'Square roots',
          'Distance formula',
        ],
      },

      {
        'id': 'math_calculus_derivatives',
        'subject': 'Mathematics',
        'topic': 'Calculus',
        'difficulty': 'advanced',
        'title': 'Introduction to Derivatives',
        'conversation': [
          {
            'role': 'user',
            'message': 'What is a derivative?',
          },
          {
            'role': 'assistant',
            'message':
                'Excellent question! A derivative measures **rate of change** - how quickly something is changing at any given moment.\n\nThink of it this way:\n- If you\'re driving, your **position** is where you are\n- Your **velocity** (speed) is the derivative of position - how fast your position is changing\n- Your **acceleration** is the derivative of velocity - how fast your speed is changing\n\nMathematically, the derivative of f(x) is written as f\'(x) or df/dx.',
          },
          {
            'role': 'user',
            'message': 'How do I calculate a derivative?',
          },
          {
            'role': 'assistant',
            'message':
                'The **Power Rule** is the easiest method for basic functions:\n\n**If f(x) = xⁿ, then f\'(x) = n·xⁿ⁻¹**\n\nExamples:\n1. f(x) = x³ → f\'(x) = 3x²\n2. f(x) = x² → f\'(x) = 2x\n3. f(x) = x → f\'(x) = 1\n4. f(x) = 5 (constant) → f\'(x) = 0\n\nNotice the pattern?\n- Bring the exponent down as a coefficient\n- Reduce the exponent by 1\n- Constants become 0\n\nWant to practice with a few examples?',
          },
        ],
        'keyPoints': [
          'Derivative = rate of change',
          'Power Rule: d/dx(xⁿ) = n·xⁿ⁻¹',
          'Derivative of constant = 0',
        ],
        'relatedTopics': [
          'Limits',
          'Chain rule',
          'Integration',
        ],
      },

      // ============================================================================
      // SCIENCE TEMPLATES
      // ============================================================================
      {
        'id': 'science_biology_cells',
        'subject': 'Science',
        'topic': 'Cell Biology',
        'difficulty': 'beginner',
        'title': 'Understanding Cells',
        'conversation': [
          {
            'role': 'user',
            'message': 'What\'s the difference between plant and animal cells?',
          },
          {
            'role': 'assistant',
            'message':
                'Great question! Both are **eukaryotic cells** (they have a nucleus), but they have some key differences:\n\n**Plant Cells have:**\n✅ Cell wall (rigid outer layer)\n✅ Chloroplasts (for photosynthesis)\n✅ Large central vacuole (stores water)\n✅ Rectangular shape\n\n**Animal Cells have:**\n❌ No cell wall (only cell membrane)\n❌ No chloroplasts\n✅ Small vacuoles (if any)\n✅ Irregular/round shape\n\n**Both have:**\n- Nucleus (control center)\n- Mitochondria (powerhouse)\n- Cell membrane\n- Cytoplasm',
          },
          {
            'role': 'user',
            'message': 'Why do plant cells have a cell wall?',
          },
          {
            'role': 'assistant',
            'message':
                'Excellent follow-up! The cell wall serves several critical functions:\n\n1. **Structural Support** - Plants don\'t have skeletons, so the rigid cell wall helps them stand upright\n2. **Protection** - Provides extra defense against pathogens and physical damage\n3. **Pressure Regulation** - Prevents the cell from bursting when it absorbs water\n4. **Shape Maintenance** - Keeps the cell\'s rectangular shape\n\nFun fact: The cell wall is made of **cellulose**, which is why we can\'t digest plant fiber - humans don\'t have enzymes to break down cellulose!',
          },
        ],
        'keyPoints': [
          'Plant cells: cell wall, chloroplasts, large vacuole',
          'Animal cells: no wall, no chloroplasts, small vacuoles',
          'Both: nucleus, mitochondria, membrane',
        ],
        'relatedTopics': [
          'Photosynthesis',
          'Cell organelles',
          'Prokaryotic vs Eukaryotic',
        ],
      },

      {
        'id': 'science_chemistry_periodic_table',
        'subject': 'Science',
        'topic': 'Chemistry',
        'difficulty': 'intermediate',
        'title': 'Understanding the Periodic Table',
        'conversation': [
          {
            'role': 'user',
            'message': 'How is the periodic table organized?',
          },
          {
            'role': 'assistant',
            'message':
                'The periodic table is brilliantly organized! Here\'s the key:\n\n**Rows (Periods):**\n- Elements in the same row have the same number of electron shells\n- There are 7 periods (rows)\n\n**Columns (Groups):**\n- Elements in the same column have similar chemical properties\n- They have the same number of valence electrons (outer shell electrons)\n- Example: Group 1 (alkali metals) all have 1 valence electron\n\n**Left to Right:**\n- Atomic number increases (more protons)\n- Elements go from metals → metalloids → nonmetals\n\n**Top to Bottom:**\n- Atomic size increases\n- Reactivity varies by group',
          },
          {
            'role': 'user',
            'message': 'What are valence electrons?',
          },
          {
            'role': 'assistant',
            'message':
                'Valence electrons are the **electrons in the outermost shell** of an atom. They\'re crucial because:\n\n**Why they matter:**\n1. They determine how an atom bonds with other atoms\n2. They control chemical reactivity\n3. Atoms want 8 valence electrons (octet rule) to be stable\n\n**Examples:**\n- Carbon: 4 valence electrons → forms 4 bonds\n- Oxygen: 6 valence electrons → needs 2 more, forms 2 bonds\n- Neon: 8 valence electrons → stable, doesn\'t react (noble gas)\n\n**Groups & Valence:**\n- Group 1: 1 valence electron\n- Group 2: 2 valence electrons\n- Groups 13-18: 3-8 valence electrons\n\nUnderstanding valence electrons is the key to predicting chemical behavior!',
          },
        ],
        'keyPoints': [
          'Rows = periods (electron shells)',
          'Columns = groups (similar properties)',
          'Valence electrons determine bonding',
        ],
        'relatedTopics': [
          'Chemical bonding',
          'Electron configuration',
          'Periodic trends',
        ],
      },

      {
        'id': 'science_physics_newtons_laws',
        'subject': 'Science',
        'topic': 'Physics',
        'difficulty': 'intermediate',
        'title': 'Newton\'s Laws of Motion',
        'conversation': [
          {
            'role': 'user',
            'message': 'Can you explain Newton\'s three laws?',
          },
          {
            'role': 'assistant',
            'message':
                'Absolutely! Newton\'s three laws explain how objects move:\n\n**1st Law (Inertia):**\n"An object at rest stays at rest, and an object in motion stays in motion, unless acted upon by a force."\n- Your body lurches forward when a car suddenly stops\n- A hockey puck keeps sliding on ice (low friction)\n\n**2nd Law (F = ma):**\n"Force equals mass times acceleration."\n- Heavier objects need more force to move\n- Formula: F = m × a\n\n**3rd Law (Action-Reaction):**\n"For every action, there\'s an equal and opposite reaction."\n- When you jump, you push Earth down, Earth pushes you up\n- Rocket engines push gas down, rocket goes up',
          },
          {
            'role': 'user',
            'message': 'Can you give an example using F = ma?',
          },
          {
            'role': 'assistant',
            'message':
                'Sure! Let\'s calculate the force needed to push a shopping cart:\n\n**Given:**\n- Mass of cart: 20 kg\n- Desired acceleration: 2 m/s²\n\n**Formula:** F = m × a\n\n**Solution:**\nF = 20 kg × 2 m/s²\nF = 40 Newtons (N)\n\nSo you need to push with a force of 40 Newtons!\n\n**Key insights:**\n1. Doubling the mass doubles the force needed\n2. Doubling the acceleration doubles the force needed\n3. Force is measured in Newtons (N)\n\n**Real-world connection:**\nThis is why it\'s easier to push an empty shopping cart (less mass) than a full one - less force is required for the same acceleration!',
          },
        ],
        'keyPoints': [
          '1st Law: Objects resist changes in motion',
          '2nd Law: F = ma',
          '3rd Law: Action-reaction pairs',
        ],
        'relatedTopics': [
          'Acceleration',
          'Friction',
          'Momentum',
        ],
      },

      // ============================================================================
      // LANGUAGE TEMPLATES
      // ============================================================================
      {
        'id': 'language_spanish_basics',
        'subject': 'Languages',
        'topic': 'Spanish',
        'difficulty': 'beginner',
        'title': 'Spanish Greetings',
        'conversation': [
          {
            'role': 'user',
            'message': 'How do I say "How are you?" in Spanish?',
          },
          {
            'role': 'assistant',
            'message':
                'Great question! There are several ways depending on formality:\n\n**Informal (friends, family):**\n- "¿Cómo estás?" (KOH-moh es-TAHS)\n\n**Formal (strangers, elders, professionals):**\n- "¿Cómo está?" (KOH-moh es-TAH)\n- "¿Cómo está usted?" (more polite)\n\n**Common responses:**\n- "Bien, gracias" (Good, thanks)\n- "Muy bien" (Very good)\n- "Más o menos" (So-so)\n- "¿Y tú?" or "¿Y usted?" (And you?)\n\nPro tip: "Estás" (informal) vs "Está" (formal) - the key difference is the final "s"!',
          },
          {
            'role': 'user',
            'message': 'When should I use tú vs usted?',
          },
          {
            'role': 'assistant',
            'message':
                'Excellent question! This is a key aspect of Spanish culture:\n\n**Use TÚ (informal) with:**\n✅ Friends\n✅ Family members\n✅ Children\n✅ Peers (same age/status)\n✅ People who tell you to use tú\n\n**Use USTED (formal) with:**\n✅ Strangers\n✅ Elders\n✅ Authority figures (teachers, bosses)\n✅ Professionals (doctors, lawyers)\n✅ Customer service situations\n\n**Pro tips:**\n1. When in doubt, start with "usted" - it\'s respectful\n2. In Spain, people use "tú" more casually than in Latin America\n3. If someone says "Puedes tutearme" (You can use tú with me), switch to tú\n4. In Latin America, "usted" is more common, even among friends in some regions\n\nCultural sensitivity with pronouns shows respect! 🌟',
          },
        ],
        'keyPoints': [
          '¿Cómo estás? (informal) vs ¿Cómo está? (formal)',
          'Tú = informal, Usted = formal',
          'When in doubt, use usted',
        ],
        'relatedTopics': [
          'Spanish pronouns',
          'Verb conjugation',
          'Cultural etiquette',
        ],
      },

      {
        'id': 'language_french_pronunciation',
        'subject': 'Languages',
        'topic': 'French',
        'difficulty': 'beginner',
        'title': 'French Pronunciation Basics',
        'conversation': [
          {
            'role': 'user',
            'message': 'Why are there silent letters in French?',
          },
          {
            'role': 'assistant',
            'message':
                'Ah, the famous French silent letters! Here\'s the rule:\n\n**General Rule:**\nMost final consonants are silent (except C, R, F, L - remember "CaReFuL")\n\n**Examples:**\n- "Paris" → Sounds like "Pah-REE" (s is silent)\n- "et" (and) → Sounds like "ay" (t is silent)\n- "beaucoup" → "boh-KOO" (p is silent)\n\n**BUT these finals are pronounced:**\n- "sac" (bag) → "sak" (C pronounced)\n- "pour" (for) → "poor" (R pronounced)\n- "neuf" (nine) → "nuhf" (F pronounced)\n- "hotel" → "oh-TEL" (L pronounced)\n\n**Exceptions:**\nFrench has many exceptions, but CaReFuL is a good starting point!',
          },
          {
            'role': 'user',
            'message': 'What about "h" at the beginning of words?',
          },
          {
            'role': 'assistant',
            'message':
                'Great observation! In French, **H is ALWAYS silent** at the start of words.\n\n**Examples:**\n- "homme" (man) → sounds like "om"\n- "hôtel" (hotel) → sounds like "oh-tel"\n- "heure" (hour) → sounds like "uhr"\n\nBUT there are two types:\n\n**1. H muet (silent H):**\n- Allows liaison/elision\n- "l\'homme" (the man) - we drop the vowel\n- "les hommes" → "lay-ZOM" - liaison with Z sound\n\n**2. H aspiré (aspirated H):**\n- No liaison/elision\n- "le héros" (the hero) - we keep "le", not "l\'"\n- "les héros" → "lay AY-roh" - no Z sound\n\nHow do you know which? Unfortunately, you have to memorize, but most words use h muet!\n\nPro tip: Dictionaries mark h aspiré with * or \' to help you.',
          },
        ],
        'keyPoints': [
          'Most final consonants silent except C, R, F, L',
          'H is always silent in French',
          'H muet allows liaison, H aspiré doesn\'t',
        ],
        'relatedTopics': [
          'French liaison',
          'Accent marks',
          'Nasalized vowels',
        ],
      },

      // ============================================================================
      // TEST PREP TEMPLATES
      // ============================================================================
      {
        'id': 'test_sat_reading_strategy',
        'subject': 'Test Prep',
        'topic': 'SAT Reading',
        'difficulty': 'advanced',
        'title': 'SAT Reading Comprehension Strategy',
        'conversation': [
          {
            'role': 'user',
            'message': 'What\'s the best strategy for SAT reading passages?',
          },
          {
            'role': 'assistant',
            'message':
                'Excellent question! Here\'s a proven 5-step strategy:\n\n**1. Preview (30 seconds)**\n- Read intro blurb and author info\n- Skim first & last paragraphs\n- Note the topic and tone\n\n**2. Active Reading (3-4 minutes)**\n- Read passage once, marking key ideas\n- Circle transition words (however, moreover)\n- Underline main claims\n- Note shifts in perspective\n\n**3. Question Approach**\n- Read question stem CAREFULLY\n- Identify question type (inference, main idea, detail, etc.)\n- Return to passage to find evidence\n\n**4. Eliminate Wrong Answers**\n- Cross out obviously wrong choices\n- Look for extreme words (always, never) - usually wrong\n- Check for out-of-scope answers\n\n**5. Verify (10 seconds)**\n- Can you cite line numbers for your answer?\n- Does it answer what the question asked?\n\nTime management: 13 minutes per passage (52 questions ÷ 4 passages = 13 min each)',
          },
          {
            'role': 'user',
            'message': 'What are the most common question types?',
          },
          {
            'role': 'assistant',
            'message':
                'Great follow-up! Here are the 7 main SAT Reading question types:\n\n**1. Main Idea / Purpose**\n- "The main purpose of the passage is..."\n- Tip: Focus on introduction and conclusion\n\n**2. Detail / Evidence**\n- "According to the passage..."\n- Tip: Look for direct citations, don\'t infer\n\n**3. Inference**\n- "It can be reasonably inferred..."\n- Tip: Answer must be supported by text, but not directly stated\n\n**4. Vocabulary in Context**\n- "As used in line 12, \'X\' most nearly means..."\n- Tip: Plug in answer choices, ignore dictionary definition\n\n**5. Function / Purpose**\n- "The author mentions X in order to..."\n- Tip: Why is this detail included? What\'s its role?\n\n**6. Evidence / Dual Questions**\n- "Which choice provides the best evidence..."\n- Tip: This follows previous question - work backwards!\n\n**7. Tone / Attitude**\n- "The author\'s attitude toward X is..."\n- Tip: Look for adjectives and descriptive language\n\n**Frequency:**\nDetail (30%) > Inference (25%) > Function (15%) > Evidence (15%) > Main Idea (10%) > Vocab (5%)',
          },
        ],
        'keyPoints': [
          '5-step strategy: Preview, Read, Question, Eliminate, Verify',
          '7 question types: Main idea, Detail, Inference, Vocab, Function, Evidence, Tone',
          'Time management: 13 min per passage',
        ],
        'relatedTopics': [
          'Process of elimination',
          'Evidence-based answers',
          'Time management strategies',
        ],
      },

      {
        'id': 'test_act_math_strategy',
        'subject': 'Test Prep',
        'topic': 'ACT Math',
        'difficulty': 'advanced',
        'title': 'ACT Math Time Management',
        'conversation': [
          {
            'role': 'user',
            'message': 'How do I finish ACT Math in time?',
          },
          {
            'role': 'assistant',
            'message':
                'Time management is THE key to ACT Math success! You have 60 minutes for 60 questions = **1 minute per question**.\n\n**Strategy:**\n\n**Pass 1: Easy Questions (30 min)**\n- Do questions 1-30 FAST (these are easier)\n- Skip anything that takes >90 seconds\n- Mark skipped questions clearly\n- Goal: Answer 40-45 questions\n\n**Pass 2: Medium Questions (20 min)**\n- Return to skipped questions\n- Spend up to 2 minutes each\n- Use elimination if stuck\n- Goal: Answer 10-15 more questions\n\n**Pass 3: Guess & Check (10 min)**\n- Guess strategically on remaining questions\n- **NEVER leave blanks** (no penalty for wrong answers!)\n- If stuck, choose C or H (middle options)\n- Double-check answer sheet\n\n**Pro Tips:**\n1. Use your calculator wisely - mental math is often faster\n2. Plug in answer choices on algebra questions\n3. Draw diagrams for geometry\n4. Estimate to eliminate wrong answers',
          },
          {
            'role': 'user',
            'message': 'What math topics appear most often?',
          },
          {
            'role': 'assistant',
            'message':
                'Great question! Here\'s the breakdown of ACT Math content:\n\n**Pre-Algebra (20-25%)**\n- Basic operations, fractions, decimals, percentages\n- Factors, multiples, absolute value\n- Ratios and proportions\n\n**Elementary Algebra (15-20%)**\n- Linear equations and inequalities\n- Substitution\n- Exponents and square roots\n\n**Intermediate Algebra (15-20%)**\n- Quadratic equations\n- Systems of equations\n- Functions and patterns\n\n**Coordinate Geometry (15-20%)**\n- Graphing lines and equations\n- Slope and distance\n- Midpoint formula\n\n**Plane Geometry (20-25%)**\n- Angles, triangles, circles\n- Perimeter, area, volume\n- Similar figures\n\n**Trigonometry (5-10%)**\n- Right triangle trig (SOH CAH TOA)\n- Basic trig identities\n- Graphing trig functions\n\n**Focus Areas:**\n1. Geometry + Pre-Algebra = 45% of test!\n2. Know formulas cold (they\'re not provided)\n3. Practice word problems (appear in all categories)\n\nMemorise these formulas: Distance (d=rt), Area (circles, triangles, rectangles), Pythagorean theorem, Slope (m = Δy/Δx)',
          },
        ],
        'keyPoints': [
          '3-pass strategy: Easy → Medium → Guess',
          '60 questions in 60 minutes = 1 min each',
          'Geometry (20-25%) + Pre-Algebra (20-25%) = 45% of test',
        ],
        'relatedTopics': [
          'ACT calculator strategies',
          'Essential formulas to memorize',
          'Process of elimination',
        ],
      },

      {
        'id': 'test_gre_verbal_vocabulary',
        'subject': 'Test Prep',
        'topic': 'GRE Verbal',
        'difficulty': 'advanced',
        'title': 'GRE Vocabulary Building Strategy',
        'conversation': [
          {
            'role': 'user',
            'message': 'How many vocabulary words do I need to know for GRE?',
          },
          {
            'role': 'assistant',
            'message':
                'The GRE tests sophisticated vocabulary, but you don\'t need to memorize a dictionary! Here\'s the reality:\n\n**Target: 1000-1500 high-frequency GRE words**\n\n**Why this number?**\n- These words appear repeatedly on GRE tests\n- They represent 80% of tested vocabulary\n- Manageable with focused study (8-12 weeks)\n\n**How to study effectively:**\n\n**1. Use Word Groups (not alphabetical lists!)**\n- Group by meaning: positive/negative words\n- Study synonyms together: happy = elated, jubilant, ecstatic\n- Antonym pairs: ephemeral ↔ permanent\n\n**2. Learn Roots, Prefixes, Suffixes**\n- "bene-" = good → benefit, benevolent, benign\n- "-ology" = study of → biology, geology, psychology\n- This unlocks 100s of words!\n\n**3. Context Over Definitions**\n- Don\'t just memorize "abate = decrease"\n- Learn: "The storm\'s intensity abated as it moved inland"\n- Understand connotation and usage\n\n**4. Spaced Repetition**\n- Review words multiple times with increasing intervals\n- Day 1, Day 3, Day 7, Day 14, Day 30\n- Use flashcard apps like Anki or Quizlet',
          },
          {
            'role': 'user',
            'message': 'What are the most important word roots to learn?',
          },
          {
            'role': 'assistant',
            'message':
                'Fantastic question! Here are the TOP 20 roots that unlock hundreds of GRE words:\n\n**Positive Roots:**\n1. **bene-** (good): benefit, benevolent, benign\n2. **eu-** (good): euphoria, eulogy, euphemism\n3. **phil-** (love): philosophy, philanthropy, bibliophile\n4. **pro-** (forward): progress, promote, propel\n\n**Negative Roots:**\n5. **mal-** (bad): malicious, malady, malevolent\n6. **mis-** (wrong): misfortune, misguided, misconstrue\n7. **dys-** (bad): dysfunction, dyslexia, dystopia\n8. **a-/an-** (without): apathy, anonymous, anarchy\n\n**Quantity/Size:**\n9. **mono-** (one): monotonous, monologue, monopoly\n10. **poly-** (many): polygon, polyglot, polymorphic\n11. **macro-** (large): macroscopic, macroeconomics\n12. **micro-** (small): microscopic, microorganism\n\n**Time:**\n13. **chron-** (time): chronological, chronic, anachronism\n14. **temp-** (time): temporary, contemporary, temporal\n\n**Seeing/Knowing:**\n15. **vid/vis-** (see): video, visible, supervise\n16. **cogn-** (know): recognize, cognition, incognito\n17. **scrib/script-** (write): describe, manuscript, inscription\n\n**Action:**\n18. **ject-** (throw): reject, project, eject\n19. **duct-** (lead): conduct, deduce, induce\n20. **port-** (carry): transport, portable, export\n\n**Study Tip:**\nMake flashcards with root on front, 3-5 example words on back. This multiplies your vocabulary learning!',
          },
        ],
        'keyPoints': [
          'Target: 1000-1500 high-frequency GRE words',
          'Learn roots, prefixes, suffixes',
          'Use spaced repetition for retention',
        ],
        'relatedTopics': [
          'Text completion strategies',
          'Sentence equivalence tips',
          'Reading comprehension vocabulary',
        ],
      },
    ];
  }

  /// Helper prompts for different subjects
  static Map<String, List<String>> getSubjectPrompts() {
    return {
      'Mathematics': [
        'Can you explain [topic] step by step?',
        'I\'m stuck on this problem: [problem]',
        'What\'s the formula for [concept]?',
        'Can you show me an example of [topic]?',
        'How do I solve [type] of equations?',
      ],
      'Science': [
        'What is the difference between [X] and [Y]?',
        'Can you explain how [process] works?',
        'Why does [phenomenon] happen?',
        'What are the main parts of [system]?',
        'Can you give me a real-world example of [concept]?',
      ],
      'Languages': [
        'How do I say [phrase] in [language]?',
        'What\'s the difference between [word1] and [word2]?',
        'Can you explain [grammar rule]?',
        'When do I use [form A] vs [form B]?',
        'What are common phrases for [situation]?',
      ],
      'Test Prep': [
        'What\'s the best strategy for [section] of the [test]?',
        'How should I approach [question type]?',
        'Can you explain this [test] question?',
        'What are the most important topics for [test]?',
        'How can I improve my time management for [test]?',
      ],
    };
  }

  /// Quick tips database for AI responses
  static Map<String, List<String>> getQuickTips() {
    return {
      'study_strategies': [
        'Use spaced repetition: Review material at increasing intervals (1 day, 3 days, 7 days, 14 days)',
        'Practice active recall: Test yourself instead of re-reading',
        'Use the Feynman Technique: Explain concepts in simple terms to identify gaps',
        'Take breaks: Study for 25-50 min, then break for 5-10 min (Pomodoro)',
        'Teach others: Explaining to someone else reinforces your learning',
      ],
      'exam_tips': [
        'Read all questions first: Identify easy ones to build confidence',
        'Manage your time: Allocate time per question and stick to it',
        'Eliminate wrong answers: Narrow down choices before selecting',
        'Don\'t leave blanks: Guess strategically if no penalty for wrong answers',
        'Review your work: Budget 10% of time to check answers',
      ],
      'memory_techniques': [
        'Use mnemonics: Create memorable acronyms (e.g., PEMDAS for order of operations)',
        'Create mental images: Visualize concepts for better retention',
        'Use chunking: Group related information together',
        'Make connections: Link new info to what you already know',
        'Practice retrieval: Quiz yourself frequently',
      ],
      'motivation': [
        'Set SMART goals: Specific, Measurable, Achievable, Relevant, Time-bound',
        'Celebrate small wins: Acknowledge progress to stay motivated',
        'Find your why: Connect studies to long-term goals',
        'Use positive self-talk: Replace "I can\'t" with "I can\'t yet"',
        'Create a study routine: Consistency builds momentum',
      ],
    };
  }
}
