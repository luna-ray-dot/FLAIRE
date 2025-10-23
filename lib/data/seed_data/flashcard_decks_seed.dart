/// Sample flashcard decks for initial content seeding
/// Covers: Math, Science, Languages, Test Prep
class FlashcardDecksSeed {
  static List<Map<String, dynamic>> getFlashcardDecks() {
    return [
      // ============================================================================
      // MATHEMATICS (5 decks)
      // ============================================================================
      {
        'id': 'math_algebra_basics',
        'name': 'Algebra Basics',
        'subject': 'Mathematics',
        'category': 'Algebra',
        'difficulty': 'beginner',
        'description': 'Master fundamental algebra concepts and equations',
        'imageUrl':
            'https://images.unsplash.com/photo-1635070041078-e363dbe005cb',
        'cardsCount': 25,
        'estimatedTime': 15,
        'tags': ['algebra', 'equations', 'math', 'basics'],
        'isPublic': true,
        'isPremium': false,
        'cards': [
          {
            'front': 'What is a variable?',
            'back':
                'A symbol (usually a letter) that represents an unknown or changing value.',
            'hint': 'Think about x and y in equations',
            'example': 'In 2x + 5 = 11, x is the variable',
          },
          {
            'front': 'Solve: x + 7 = 12',
            'back':
                'x = 5\n\nSubtract 7 from both sides:\nx + 7 - 7 = 12 - 7\nx = 5',
            'hint': 'Isolate x by performing the inverse operation',
          },
          {
            'front': 'What is the distributive property?',
            'back':
                'a(b + c) = ab + ac\n\nMultiply the term outside the parentheses by each term inside.',
            'example': '3(x + 4) = 3x + 12',
          },
          {
            'front': 'Simplify: 2x + 3x',
            'back': '5x\n\nCombine like terms by adding coefficients.',
            'hint': 'Coefficients are the numbers in front of variables',
          },
          {
            'front': 'What is a coefficient?',
            'back':
                'The number multiplied by a variable.\n\nIn 5x, the coefficient is 5.',
            'example': 'In 3y², the coefficient is 3',
          },
          {
            'front': 'Solve: 2x = 10',
            'back': 'x = 5\n\nDivide both sides by 2:\n2x ÷ 2 = 10 ÷ 2\nx = 5',
            'hint': 'Use the inverse operation of multiplication',
          },
          {
            'front': 'What is an equation?',
            'back':
                'A mathematical statement that shows two expressions are equal, connected by an = sign.',
            'example': '2x + 3 = 7 is an equation',
          },
          {
            'front': 'Simplify: 4x - 2x + 6',
            'back': '2x + 6\n\nCombine like terms (4x - 2x = 2x)',
          },
          {
            'front': 'What does "solve for x" mean?',
            'back': 'Find the value of x that makes the equation true.',
            'hint': 'Isolate x on one side of the equation',
          },
          {
            'front': 'Solve: x/3 = 4',
            'back':
                'x = 12\n\nMultiply both sides by 3:\n(x/3) × 3 = 4 × 3\nx = 12',
          },
        ],
      },

      {
        'id': 'math_geometry_fundamentals',
        'name': 'Geometry Fundamentals',
        'subject': 'Mathematics',
        'category': 'Geometry',
        'difficulty': 'beginner',
        'description':
            'Learn essential geometry concepts, shapes, and formulas',
        'imageUrl':
            'https://images.unsplash.com/photo-1509228627152-72ae9ae6848d',
        'cardsCount': 20,
        'estimatedTime': 12,
        'tags': ['geometry', 'shapes', 'area', 'perimeter'],
        'isPublic': true,
        'isPremium': false,
        'cards': [
          {
            'front': 'What is the formula for the area of a rectangle?',
            'back': 'Area = length × width\n\nA = l × w',
            'example': 'Rectangle: l=5, w=3\nArea = 5 × 3 = 15 square units',
          },
          {
            'front': 'What is the sum of angles in a triangle?',
            'back':
                '180 degrees\n\nAll three interior angles of any triangle always add up to 180°.',
          },
          {
            'front': 'What is the formula for the circumference of a circle?',
            'back': 'C = 2πr or C = πd\n\nWhere r = radius, d = diameter',
            'example': 'Circle with radius 5:\nC = 2π(5) = 10π ≈ 31.4',
          },
          {
            'front': 'What is a right angle?',
            'back':
                'An angle measuring exactly 90 degrees (¼ of a full rotation).',
            'example': 'The corner of a square is a right angle',
          },
          {
            'front': 'What is the formula for the area of a circle?',
            'back': 'A = πr²\n\nWhere r is the radius',
            'example': 'Circle with radius 4:\nA = π(4)² = 16π ≈ 50.3',
          },
          {
            'front': 'What is the Pythagorean theorem?',
            'back':
                'a² + b² = c²\n\nIn a right triangle, the square of the hypotenuse equals the sum of squares of the other two sides.',
            'example':
                'Triangle with sides 3, 4, 5:\n3² + 4² = 9 + 16 = 25 = 5²',
          },
          {
            'front': 'What is perimeter?',
            'back': 'The total distance around the outside of a shape.',
            'example': 'Square with side 4:\nPerimeter = 4 + 4 + 4 + 4 = 16',
          },
          {
            'front': 'What is the formula for the area of a triangle?',
            'back': 'A = ½ × base × height\n\nA = ½bh',
            'example': 'Triangle: base=6, height=4\nA = ½(6)(4) = 12',
          },
          {
            'front': 'How many degrees in a full circle?',
            'back': '360 degrees',
          },
          {
            'front': 'What is a diameter?',
            'back':
                'A straight line passing through the center of a circle, connecting two points on the circumference.\n\nDiameter = 2 × radius',
          },
        ],
      },

      {
        'id': 'math_calculus_intro',
        'name': 'Introduction to Calculus',
        'subject': 'Mathematics',
        'category': 'Calculus',
        'difficulty': 'intermediate',
        'description':
            'Explore limits, derivatives, and basic calculus concepts',
        'imageUrl':
            'https://images.unsplash.com/photo-1596495578065-6e0763fa1178',
        'cardsCount': 15,
        'estimatedTime': 20,
        'tags': ['calculus', 'derivatives', 'limits', 'advanced'],
        'isPublic': true,
        'isPremium': true,
        'cards': [
          {
            'front': 'What is a limit in calculus?',
            'back':
                'The value that a function approaches as the input approaches some value.',
            'example': 'lim(x→2) x² = 4',
          },
          {
            'front': 'What is a derivative?',
            'back':
                'The rate of change of a function. It measures how a function changes as its input changes.',
            'hint': 'Think about slope or velocity',
          },
          {
            'front': 'What is the power rule for derivatives?',
            'back':
                'd/dx(xⁿ) = nxⁿ⁻¹\n\nMultiply by the exponent, then reduce the exponent by 1.',
            'example': 'd/dx(x³) = 3x²',
          },
          {
            'front': 'What is the derivative of a constant?',
            'back': '0\n\nThe derivative of any constant is always zero.',
            'example': 'd/dx(5) = 0',
          },
          {
            'front': 'What does ∫ represent?',
            'back':
                'The integral symbol. Integration is the reverse of differentiation.',
            'hint': 'Think about finding area under a curve',
          },
        ],
      },

      // ============================================================================
      // SCIENCE (5 decks)
      // ============================================================================
      {
        'id': 'science_biology_cells',
        'name': 'Cell Biology Basics',
        'subject': 'Science',
        'category': 'Biology',
        'difficulty': 'beginner',
        'description':
            'Understand cell structure, organelles, and basic functions',
        'imageUrl':
            'https://images.unsplash.com/photo-1576086213369-97a306d36557',
        'cardsCount': 20,
        'estimatedTime': 15,
        'tags': ['biology', 'cells', 'organelles', 'life science'],
        'isPublic': true,
        'isPremium': false,
        'cards': [
          {
            'front': 'What is a cell?',
            'back':
                'The basic unit of life. All living things are made of one or more cells.',
            'example': 'Humans have about 37 trillion cells',
          },
          {
            'front': 'What is the nucleus?',
            'back':
                'The control center of the cell that contains DNA and regulates gene expression.',
            'hint': 'Think of it as the "brain" of the cell',
          },
          {
            'front': 'What is the function of mitochondria?',
            'back':
                'The "powerhouse of the cell" - produces energy (ATP) through cellular respiration.',
            'example': 'ATP = Adenosine Triphosphate',
          },
          {
            'front': 'What is the cell membrane?',
            'back':
                'A protective barrier that controls what enters and exits the cell.',
            'hint': 'Selectively permeable',
          },
          {
            'front': 'What is photosynthesis?',
            'back':
                'The process by which plants convert light energy into chemical energy (glucose).\n\n6CO₂ + 6H₂O + light → C₆H₁₂O₆ + 6O₂',
          },
          {
            'front': 'What are ribosomes?',
            'back': 'Organelles that synthesize proteins by translating mRNA.',
            'hint': 'Think "protein factories"',
          },
          {
            'front': 'What is DNA?',
            'back':
                'Deoxyribonucleic Acid - the molecule that carries genetic information.',
            'example': 'Double helix structure discovered by Watson & Crick',
          },
          {
            'front':
                'What is the difference between prokaryotic and eukaryotic cells?',
            'back':
                'Prokaryotic: No nucleus (bacteria)\nEukaryotic: Has nucleus (plants, animals, fungi)',
          },
          {
            'front': 'What is the cell wall?',
            'back':
                'A rigid outer layer (in plants, fungi, bacteria) that provides structure and protection.',
            'hint': 'Made of cellulose in plants',
          },
          {
            'front': 'What is osmosis?',
            'back':
                'The movement of water molecules across a semi-permeable membrane from high to low concentration.',
          },
        ],
      },

      {
        'id': 'science_chemistry_periodic',
        'name': 'Periodic Table Essentials',
        'subject': 'Science',
        'category': 'Chemistry',
        'difficulty': 'beginner',
        'description': 'Master elements, atomic structure, and periodic trends',
        'imageUrl':
            'https://images.unsplash.com/photo-1603126857599-f6e157fa2fe6',
        'cardsCount': 25,
        'estimatedTime': 18,
        'tags': ['chemistry', 'elements', 'periodic table', 'atoms'],
        'isPublic': true,
        'isPremium': false,
        'cards': [
          {
            'front': 'What is an atom?',
            'back':
                'The smallest unit of matter that retains the properties of an element.',
            'example': 'Made of protons, neutrons, and electrons',
          },
          {
            'front': 'What is the atomic number?',
            'back':
                'The number of protons in an atom\'s nucleus. Defines the element.',
            'example': 'Carbon has atomic number 6 (6 protons)',
          },
          {
            'front': 'What is the first element on the periodic table?',
            'back': 'Hydrogen (H)\n\nAtomic number: 1',
          },
          {
            'front': 'What are the three main subatomic particles?',
            'back':
                '1. Protons (positive charge, in nucleus)\n2. Neutrons (no charge, in nucleus)\n3. Electrons (negative charge, orbit nucleus)',
          },
          {
            'front': 'What is a chemical bond?',
            'back':
                'A force that holds atoms together in molecules or compounds.',
            'example': 'H₂O has covalent bonds between H and O',
          },
          {
            'front': 'What are the noble gases?',
            'back':
                'Group 18 elements that are chemically inert (don\'t react easily).\n\nHe, Ne, Ar, Kr, Xe, Rn',
            'hint': 'Full outer electron shells',
          },
          {
            'front': 'What is a molecule?',
            'back': 'Two or more atoms chemically bonded together.',
            'example': 'O₂ (oxygen molecule), H₂O (water molecule)',
          },
          {
            'front': 'What is the symbol for Gold?',
            'back': 'Au\n\nFrom Latin: Aurum',
          },
          {
            'front': 'What is an ion?',
            'back':
                'An atom or molecule with a net electric charge due to gain or loss of electrons.',
            'example': 'Na⁺ (sodium ion), Cl⁻ (chloride ion)',
          },
          {
            'front': 'What is the formula for water?',
            'back': 'H₂O\n\n2 hydrogen atoms + 1 oxygen atom',
          },
        ],
      },

      {
        'id': 'science_physics_motion',
        'name': 'Physics: Laws of Motion',
        'subject': 'Science',
        'category': 'Physics',
        'difficulty': 'intermediate',
        'description': 'Newton\'s laws, force, energy, and motion principles',
        'imageUrl':
            'https://images.unsplash.com/photo-1635070041078-e363dbe005cb',
        'cardsCount': 20,
        'estimatedTime': 15,
        'tags': ['physics', 'motion', 'force', 'Newton'],
        'isPublic': true,
        'isPremium': false,
        'cards': [
          {
            'front': 'What is Newton\'s First Law of Motion?',
            'back':
                'Law of Inertia:\nAn object at rest stays at rest, and an object in motion stays in motion at constant velocity, unless acted upon by a force.',
          },
          {
            'front': 'What is Newton\'s Second Law?',
            'back':
                'F = ma\n\nForce = mass × acceleration\n\nThe acceleration of an object is proportional to the force applied.',
          },
          {
            'front': 'What is Newton\'s Third Law?',
            'back':
                'For every action, there is an equal and opposite reaction.',
            'example': 'Rocket thrust pushes down, rocket goes up',
          },
          {
            'front': 'What is velocity?',
            'back':
                'Speed in a specific direction.\n\nVelocity = displacement / time',
            'example': '60 mph north is a velocity',
          },
          {
            'front': 'What is acceleration?',
            'back': 'The rate of change of velocity.\n\na = Δv / Δt',
            'example': 'A car going from 0 to 60 mph in 6 seconds',
          },
          {
            'front': 'What is gravity?',
            'back':
                'The force of attraction between objects with mass.\n\nOn Earth: g = 9.8 m/s²',
          },
          {
            'front': 'What is kinetic energy?',
            'back': 'Energy of motion.\n\nKE = ½mv²',
            'example': 'A moving car has kinetic energy',
          },
          {
            'front': 'What is potential energy?',
            'back':
                'Stored energy due to position or configuration.\n\nPE = mgh (gravitational)',
            'example': 'A ball held at height h',
          },
          {
            'front': 'What is friction?',
            'back': 'A force that opposes motion between surfaces in contact.',
          },
          {
            'front': 'What is momentum?',
            'back':
                'p = mv\n\nMomentum = mass × velocity\n\nThe "quantity of motion" an object has.',
          },
        ],
      },

      // ============================================================================
      // LANGUAGES (4 decks)
      // ============================================================================
      {
        'id': 'lang_spanish_basics',
        'name': 'Spanish Vocabulary - Beginner',
        'subject': 'Languages',
        'category': 'Spanish',
        'difficulty': 'beginner',
        'description':
            'Essential Spanish words and phrases for everyday conversation',
        'imageUrl': 'https://images.unsplash.com/photo-1543783207-ec64e4d95325',
        'cardsCount': 30,
        'estimatedTime': 15,
        'tags': ['spanish', 'vocabulary', 'language learning', 'beginner'],
        'isPublic': true,
        'isPremium': false,
        'cards': [
          {
            'front': 'Hello',
            'back': 'Hola',
            'hint': 'Pronunciation: OH-lah',
          },
          {
            'front': 'Goodbye',
            'back': 'Adiós',
            'hint': 'Pronunciation: ah-dee-OHS',
          },
          {
            'front': 'Please',
            'back': 'Por favor',
            'hint': 'Pronunciation: por fah-VOR',
          },
          {
            'front': 'Thank you',
            'back': 'Gracias',
            'hint': 'Pronunciation: GRAH-see-ahs',
          },
          {
            'front': 'Yes',
            'back': 'Sí',
            'hint': 'Pronunciation: SEE',
          },
          {
            'front': 'No',
            'back': 'No',
            'hint': 'Same as English!',
          },
          {
            'front': 'I don\'t understand',
            'back': 'No entiendo',
            'hint': 'Pronunciation: noh en-tee-EN-doh',
          },
          {
            'front': 'How are you?',
            'back': '¿Cómo estás?',
            'hint': 'Informal. Formal: ¿Cómo está?',
          },
          {
            'front': 'My name is...',
            'back': 'Me llamo...',
            'hint': 'Literally: "I call myself..."',
          },
          {
            'front': 'Good morning',
            'back': 'Buenos días',
            'hint': 'Pronunciation: BWEN-ohs DEE-ahs',
          },
        ],
      },

      {
        'id': 'lang_french_basics',
        'name': 'French Essentials',
        'subject': 'Languages',
        'category': 'French',
        'difficulty': 'beginner',
        'description': 'Common French phrases and vocabulary for travelers',
        'imageUrl':
            'https://images.unsplash.com/photo-1511739001486-6bfe10ce785f',
        'cardsCount': 25,
        'estimatedTime': 12,
        'tags': ['french', 'vocabulary', 'travel', 'beginner'],
        'isPublic': true,
        'isPremium': false,
        'cards': [
          {
            'front': 'Hello',
            'back': 'Bonjour',
            'hint': 'Pronunciation: bon-ZHOOR',
          },
          {
            'front': 'Goodbye',
            'back': 'Au revoir',
            'hint': 'Pronunciation: oh ruh-VWAHR',
          },
          {
            'front': 'Please',
            'back': 'S\'il vous plaît',
            'hint': 'Pronunciation: seel voo PLEH',
          },
          {
            'front': 'Thank you',
            'back': 'Merci',
            'hint': 'Pronunciation: mehr-SEE',
          },
          {
            'front': 'Yes',
            'back': 'Oui',
            'hint': 'Pronunciation: WEE',
          },
          {
            'front': 'No',
            'back': 'Non',
            'hint': 'Pronunciation: NOHN',
          },
          {
            'front': 'Excuse me',
            'back': 'Excusez-moi',
            'hint': 'Pronunciation: eks-kew-zay-MWAH',
          },
          {
            'front': 'I don\'t understand',
            'back': 'Je ne comprends pas',
            'hint': 'Pronunciation: zhuh nuh kom-PRAHN pah',
          },
          {
            'front': 'Do you speak English?',
            'back': 'Parlez-vous anglais?',
            'hint': 'Pronunciation: par-lay-VOO ahn-GLAY',
          },
          {
            'front': 'Good evening',
            'back': 'Bonsoir',
            'hint': 'Pronunciation: bon-SWAHR',
          },
        ],
      },

      // ============================================================================
      // TEST PREP (6 decks)
      // ============================================================================
      {
        'id': 'test_sat_vocab',
        'name': 'SAT Vocabulary Essentials',
        'subject': 'Test Prep',
        'category': 'SAT',
        'difficulty': 'intermediate',
        'description': 'High-frequency SAT vocabulary words and definitions',
        'imageUrl':
            'https://images.unsplash.com/photo-1434030216411-0b793f4b4173',
        'cardsCount': 50,
        'estimatedTime': 25,
        'tags': ['SAT', 'vocabulary', 'test prep', 'college'],
        'isPublic': true,
        'isPremium': true,
        'cards': [
          {
            'front': 'Aberration',
            'back':
                'noun: A departure from what is normal, usual, or expected.',
            'example': 'The warm weather in January was an aberration.',
          },
          {
            'front': 'Benevolent',
            'back': 'adjective: Well-meaning and kindly.',
            'example': 'The benevolent king cared for his people.',
          },
          {
            'front': 'Candid',
            'back': 'adjective: Truthful and straightforward; frank.',
            'example': 'She gave a candid response to the difficult question.',
          },
          {
            'front': 'Diligent',
            'back':
                'adjective: Having or showing care in one\'s work or duties.',
            'example': 'The diligent student studied every night.',
          },
          {
            'front': 'Eloquent',
            'back': 'adjective: Fluent or persuasive in speaking or writing.',
            'example': 'The speaker gave an eloquent speech.',
          },
          {
            'front': 'Frugal',
            'back': 'adjective: Sparing or economical with money or resources.',
            'example': 'His frugal lifestyle allowed him to save money.',
          },
          {
            'front': 'Gregarious',
            'back': 'adjective: Fond of company; sociable.',
            'example': 'Her gregarious nature made her popular.',
          },
          {
            'front': 'Hypothetical',
            'back': 'adjective: Based on a suggested idea or theory; not real.',
            'example': 'Let\'s consider a hypothetical situation.',
          },
          {
            'front': 'Inevitable',
            'back': 'adjective: Certain to happen; unavoidable.',
            'example': 'Change is inevitable.',
          },
          {
            'front': 'Jeopardize',
            'back': 'verb: To put at risk of being harmed or destroyed.',
            'example': 'Don\'t jeopardize your chances of success.',
          },
        ],
      },

      {
        'id': 'test_act_math',
        'name': 'ACT Math Formulas',
        'subject': 'Test Prep',
        'category': 'ACT',
        'difficulty': 'intermediate',
        'description': 'Essential formulas and concepts for ACT Math section',
        'imageUrl':
            'https://images.unsplash.com/photo-1509228627152-72ae9ae6848d',
        'cardsCount': 30,
        'estimatedTime': 20,
        'tags': ['ACT', 'math', 'formulas', 'test prep'],
        'isPublic': true,
        'isPremium': true,
        'cards': [
          {
            'front': 'Distance Formula',
            'back':
                'd = √[(x₂-x₁)² + (y₂-y₁)²]\n\nCalculates distance between two points on a coordinate plane.',
          },
          {
            'front': 'Quadratic Formula',
            'back': 'x = [-b ± √(b²-4ac)] / 2a\n\nSolves ax² + bx + c = 0',
          },
          {
            'front': 'Slope Formula',
            'back': 'm = (y₂-y₁) / (x₂-x₁)\n\nm = rise / run',
          },
          {
            'front': 'Area of a Circle',
            'back': 'A = πr²\n\nWhere r is the radius',
          },
          {
            'front': 'Volume of a Cylinder',
            'back': 'V = πr²h\n\nWhere r = radius, h = height',
          },
          {
            'front': 'Volume of a Sphere',
            'back': 'V = (4/3)πr³\n\nWhere r is the radius',
          },
          {
            'front': 'Slope-Intercept Form',
            'back': 'y = mx + b\n\nWhere m = slope, b = y-intercept',
          },
          {
            'front': 'Sum of Interior Angles (Polygon)',
            'back': '(n-2) × 180°\n\nWhere n = number of sides',
            'example': 'Pentagon (5 sides): (5-2)×180° = 540°',
          },
          {
            'front': 'Average (Mean)',
            'back': 'Mean = Sum of all values / Number of values',
          },
          {
            'front': 'Percent Change',
            'back': '[(New - Old) / Old] × 100%',
            'example': 'From 50 to 60: [(60-50)/50]×100 = 20%',
          },
        ],
      },

      {
        'id': 'test_gre_verbal',
        'name': 'GRE Verbal Reasoning',
        'subject': 'Test Prep',
        'category': 'GRE',
        'difficulty': 'advanced',
        'description': 'Advanced vocabulary and verbal reasoning for GRE',
        'imageUrl':
            'https://images.unsplash.com/photo-1456513080510-7bf3a84b82f8',
        'cardsCount': 40,
        'estimatedTime': 30,
        'tags': ['GRE', 'vocabulary', 'graduate', 'advanced'],
        'isPublic': true,
        'isPremium': true,
        'cards': [
          {
            'front': 'Abate',
            'back':
                'verb: To become less intense or widespread; to reduce in amount or degree.',
            'example': 'The storm abated by morning.',
          },
          {
            'front': 'Acrimony',
            'back': 'noun: Bitterness or ill feeling.',
            'example': 'The debate was filled with acrimony.',
          },
          {
            'front': 'Ameliorate',
            'back': 'verb: To make something better; to improve.',
            'example': 'The new policy will ameliorate working conditions.',
          },
          {
            'front': 'Anomaly',
            'back':
                'noun: Something that deviates from what is standard, normal, or expected.',
            'example': 'The test result was an anomaly in the data.',
          },
          {
            'front': 'Assuage',
            'back': 'verb: To make less intense; to ease or relieve.',
            'example': 'She tried to assuage his fears.',
          },
          {
            'front': 'Bolster',
            'back': 'verb: To support or strengthen.',
            'example': 'The research bolsters the theory.',
          },
          {
            'front': 'Capricious',
            'back':
                'adjective: Given to sudden and unaccountable changes of mood or behavior.',
            'example': 'The capricious weather made planning difficult.',
          },
          {
            'front': 'Corroborate',
            'back':
                'verb: To confirm or give support to (a statement, theory, or finding).',
            'example': 'The witness corroborated his story.',
          },
          {
            'front': 'Deference',
            'back': 'noun: Humble submission and respect.',
            'example': 'He showed deference to the elder.',
          },
          {
            'front': 'Ephemeral',
            'back': 'adjective: Lasting for a very short time.',
            'example': 'Fame can be ephemeral.',
          },
        ],
      },
    ];
  }
}
