/// Sample exam templates for content seeding
/// Covers: SAT, ACT, GRE practice tests
class ExamsSeed {
  static List<Map<String, dynamic>> getExams() {
    return [
      // ============================================================================
      // SAT PRACTICE EXAMS (3 exams)
      // ============================================================================
      {
        'id': 'sat_math_practice_1',
        'name': 'SAT Math Practice Test #1',
        'type': 'SAT',
        'subject': 'Mathematics',
        'difficulty': 'intermediate',
        'description':
            'Full-length SAT Math section practice test with 58 questions',
        'duration': 80, // minutes
        'totalQuestions': 58,
        'passingScore': 70,
        'imageUrl':
            'https://images.unsplash.com/photo-1434030216411-0b793f4b4173',
        'tags': ['SAT', 'math', 'practice test', 'college prep'],
        'isPublic': true,
        'isPremium': true,
        'sections': [
          {
            'name': 'Calculator Not Permitted',
            'duration': 25,
            'questionCount': 20,
          },
          {
            'name': 'Calculator Permitted',
            'duration': 55,
            'questionCount': 38,
          },
        ],
        'questions': [
          {
            'id': 'sat_m1_q1',
            'question': 'If 2x + 3 = 11, what is the value of x?',
            'type': 'multiple_choice',
            'options': ['2', '3', '4', '5'],
            'correctAnswer': 2, // index: '4'
            'explanation':
                'Subtract 3 from both sides: 2x = 8\nDivide by 2: x = 4',
            'difficulty': 'easy',
            'points': 1,
          },
          {
            'id': 'sat_m1_q2',
            'question':
                'What is the slope of a line passing through points (2, 3) and (6, 11)?',
            'type': 'multiple_choice',
            'options': ['1', '2', '3', '4'],
            'correctAnswer': 1, // index: '2'
            'explanation': 'm = (y₂-y₁)/(x₂-x₁) = (11-3)/(6-2) = 8/4 = 2',
            'difficulty': 'medium',
            'points': 1,
          },
          {
            'id': 'sat_m1_q3',
            'question': 'If f(x) = 2x² - 3x + 1, what is f(3)?',
            'type': 'multiple_choice',
            'options': ['8', '10', '12', '14'],
            'correctAnswer': 1, // index: '10'
            'explanation':
                'f(3) = 2(3)² - 3(3) + 1 = 2(9) - 9 + 1 = 18 - 9 + 1 = 10',
            'difficulty': 'medium',
            'points': 1,
          },
          {
            'id': 'sat_m1_q4',
            'question':
                'A circle has a radius of 5. What is its area? (Use π ≈ 3.14)',
            'type': 'multiple_choice',
            'options': ['15.7', '31.4', '78.5', '157'],
            'correctAnswer': 2, // index: '78.5'
            'explanation': 'A = πr² = 3.14 × 5² = 3.14 × 25 = 78.5',
            'difficulty': 'easy',
            'points': 1,
          },
          {
            'id': 'sat_m1_q5',
            'question': 'Solve for x: x² - 5x + 6 = 0',
            'type': 'multiple_choice',
            'options': [
              'x = 2 or x = 3',
              'x = 1 or x = 6',
              'x = -2 or x = -3',
              'x = -1 or x = -6'
            ],
            'correctAnswer': 0,
            'explanation': 'Factor: (x-2)(x-3) = 0\nTherefore: x = 2 or x = 3',
            'difficulty': 'medium',
            'points': 1,
          },
        ],
      },

      {
        'id': 'sat_reading_practice_1',
        'name': 'SAT Reading Practice Test #1',
        'type': 'SAT',
        'subject': 'English/Reading',
        'difficulty': 'intermediate',
        'description':
            'SAT Reading comprehension test with passages and questions',
        'duration': 65, // minutes
        'totalQuestions': 52,
        'passingScore': 70,
        'imageUrl':
            'https://images.unsplash.com/photo-1456513080510-7bf3a84b82f8',
        'tags': ['SAT', 'reading', 'comprehension', 'english'],
        'isPublic': true,
        'isPremium': true,
        'sections': [
          {
            'name': 'Reading Comprehension',
            'duration': 65,
            'questionCount': 52,
          },
        ],
        'questions': [
          {
            'id': 'sat_r1_q1',
            'passage':
                'The Industrial Revolution transformed manufacturing and daily life across Europe and North America during the 18th and 19th centuries. It marked a shift from hand production to machine-based manufacturing, leading to unprecedented economic growth and social change.',
            'question':
                'According to the passage, what was the primary characteristic of the Industrial Revolution?',
            'type': 'multiple_choice',
            'options': [
              'Political reform',
              'Shift to machine-based manufacturing',
              'Agricultural advancement',
              'Educational improvement',
            ],
            'correctAnswer': 1,
            'explanation':
                'The passage explicitly states "shift from hand production to machine-based manufacturing"',
            'difficulty': 'easy',
            'points': 1,
          },
          {
            'id': 'sat_r1_q2',
            'passage':
                'The Industrial Revolution transformed manufacturing and daily life across Europe and North America during the 18th and 19th centuries. It marked a shift from hand production to machine-based manufacturing, leading to unprecedented economic growth and social change.',
            'question': 'The word "unprecedented" most nearly means:',
            'type': 'multiple_choice',
            'options': [
              'Expected',
              'Never seen before',
              'Gradual',
              'Temporary'
            ],
            'correctAnswer': 1,
            'explanation': 'Unprecedented means "never done or known before"',
            'difficulty': 'medium',
            'points': 1,
          },
        ],
      },

      // ============================================================================
      // ACT PRACTICE EXAMS (2 exams)
      // ============================================================================
      {
        'id': 'act_math_practice_1',
        'name': 'ACT Math Practice Test #1',
        'type': 'ACT',
        'subject': 'Mathematics',
        'difficulty': 'intermediate',
        'description': 'Complete ACT Math section with 60 questions',
        'duration': 60, // minutes
        'totalQuestions': 60,
        'passingScore': 70,
        'imageUrl':
            'https://images.unsplash.com/photo-1509228627152-72ae9ae6848d',
        'tags': ['ACT', 'math', 'practice test', 'college prep'],
        'isPublic': true,
        'isPremium': true,
        'sections': [
          {
            'name': 'Mathematics',
            'duration': 60,
            'questionCount': 60,
          },
        ],
        'questions': [
          {
            'id': 'act_m1_q1',
            'question': 'What is 25% of 80?',
            'type': 'multiple_choice',
            'options': ['15', '20', '25', '30'],
            'correctAnswer': 1,
            'explanation': '25% = 0.25\n0.25 × 80 = 20',
            'difficulty': 'easy',
            'points': 1,
          },
          {
            'id': 'act_m1_q2',
            'question':
                'If a rectangle has length 12 and width 5, what is its perimeter?',
            'type': 'multiple_choice',
            'options': ['17', '34', '60', '120'],
            'correctAnswer': 1,
            'explanation': 'Perimeter = 2(l + w) = 2(12 + 5) = 2(17) = 34',
            'difficulty': 'easy',
            'points': 1,
          },
          {
            'id': 'act_m1_q3',
            'question': 'Solve: 3(x - 2) = 15',
            'type': 'multiple_choice',
            'options': ['3', '5', '7', '9'],
            'correctAnswer': 2,
            'explanation': '3(x - 2) = 15\n3x - 6 = 15\n3x = 21\nx = 7',
            'difficulty': 'medium',
            'points': 1,
          },
          {
            'id': 'act_m1_q4',
            'question':
                'What is the distance between points (1, 2) and (4, 6)?',
            'type': 'multiple_choice',
            'options': ['3', '4', '5', '7'],
            'correctAnswer': 2,
            'explanation': 'd = √[(4-1)² + (6-2)²] = √[9 + 16] = √25 = 5',
            'difficulty': 'medium',
            'points': 1,
          },
          {
            'id': 'act_m1_q5',
            'question': 'If sin(θ) = 3/5 and θ is acute, what is cos(θ)?',
            'type': 'multiple_choice',
            'options': ['3/5', '4/5', '5/3', '5/4'],
            'correctAnswer': 1,
            'explanation':
                'Using Pythagorean theorem: cos²(θ) = 1 - sin²(θ) = 1 - 9/25 = 16/25\ncos(θ) = 4/5',
            'difficulty': 'hard',
            'points': 1,
          },
        ],
      },

      {
        'id': 'act_science_practice_1',
        'name': 'ACT Science Practice Test #1',
        'type': 'ACT',
        'subject': 'Science',
        'difficulty': 'intermediate',
        'description': 'ACT Science reasoning test with data interpretation',
        'duration': 35, // minutes
        'totalQuestions': 40,
        'passingScore': 70,
        'imageUrl':
            'https://images.unsplash.com/photo-1532094349884-543bc11b234d',
        'tags': ['ACT', 'science', 'data interpretation', 'reasoning'],
        'isPublic': true,
        'isPremium': true,
        'sections': [
          {
            'name': 'Science Reasoning',
            'duration': 35,
            'questionCount': 40,
          },
        ],
        'questions': [
          {
            'id': 'act_s1_q1',
            'passage':
                'Experiment: Students measured the time it takes for ice cubes to melt at different temperatures.\n\nResults:\n20°C: 45 minutes\n25°C: 30 minutes\n30°C: 20 minutes\n35°C: 15 minutes',
            'question':
                'Based on the data, what is the relationship between temperature and melting time?',
            'type': 'multiple_choice',
            'options': [
              'As temperature increases, melting time increases',
              'As temperature increases, melting time decreases',
              'Temperature has no effect on melting time',
              'The relationship is unpredictable',
            ],
            'correctAnswer': 1,
            'explanation':
                'The data shows that higher temperatures result in faster melting (less time)',
            'difficulty': 'easy',
            'points': 1,
          },
          {
            'id': 'act_s1_q2',
            'passage':
                'Experiment: Students measured the time it takes for ice cubes to melt at different temperatures.\n\nResults:\n20°C: 45 minutes\n25°C: 30 minutes\n30°C: 20 minutes\n35°C: 15 minutes',
            'question':
                'Approximately how long would it take for ice to melt at 40°C?',
            'type': 'multiple_choice',
            'options': ['20 minutes', '15 minutes', '10 minutes', '5 minutes'],
            'correctAnswer': 2,
            'explanation':
                'Following the trend, we can estimate approximately 10 minutes at 40°C',
            'difficulty': 'medium',
            'points': 1,
          },
        ],
      },

      // ============================================================================
      // GRE PRACTICE EXAMS (3 exams)
      // ============================================================================
      {
        'id': 'gre_verbal_practice_1',
        'name': 'GRE Verbal Reasoning #1',
        'type': 'GRE',
        'subject': 'Verbal Reasoning',
        'difficulty': 'advanced',
        'description':
            'GRE Verbal section with text completion and reading comprehension',
        'duration': 30, // minutes per section
        'totalQuestions': 20,
        'passingScore': 75,
        'imageUrl':
            'https://images.unsplash.com/photo-1456513080510-7bf3a84b82f8',
        'tags': ['GRE', 'verbal', 'graduate', 'advanced'],
        'isPublic': true,
        'isPremium': true,
        'sections': [
          {
            'name': 'Verbal Reasoning',
            'duration': 30,
            'questionCount': 20,
          },
        ],
        'questions': [
          {
            'id': 'gre_v1_q1',
            'question':
                'The scientist\'s theory was so _____ that even experts in the field found it difficult to comprehend.',
            'type': 'text_completion',
            'options': ['abstruse', 'lucid', 'mundane', 'pedestrian'],
            'correctAnswer': 0,
            'explanation':
                'Abstruse means "difficult to understand" - fitting the context that even experts found it hard to comprehend',
            'difficulty': 'medium',
            'points': 1,
          },
          {
            'id': 'gre_v1_q2',
            'question':
                'Despite her _____ demeanor, the CEO was known for making bold and risky business decisions.',
            'type': 'text_completion',
            'options': ['audacious', 'diffident', 'brazen', 'intrepid'],
            'correctAnswer': 1,
            'explanation':
                'Diffident means "modest or shy" - contrasting with "bold and risky" (indicated by "Despite")',
            'difficulty': 'medium',
            'points': 1,
          },
          {
            'id': 'gre_v1_q3',
            'passage':
                'The debate over artificial intelligence has intensified in recent years, with proponents arguing that AI will revolutionize industries and improve quality of life, while critics warn of potential job displacement and ethical concerns regarding autonomous decision-making.',
            'question': 'The passage suggests that opinions on AI are:',
            'type': 'multiple_choice',
            'options': [
              'Unanimously positive',
              'Divided between benefits and concerns',
              'Primarily focused on job creation',
              'Irrelevant to modern society',
            ],
            'correctAnswer': 1,
            'explanation':
                'The passage presents both proponents (positive) and critics (concerns), indicating divided opinions',
            'difficulty': 'easy',
            'points': 1,
          },
        ],
      },

      {
        'id': 'gre_quant_practice_1',
        'name': 'GRE Quantitative Reasoning #1',
        'type': 'GRE',
        'subject': 'Quantitative Reasoning',
        'difficulty': 'advanced',
        'description':
            'GRE Quantitative section with arithmetic, algebra, and geometry',
        'duration': 35, // minutes
        'totalQuestions': 20,
        'passingScore': 75,
        'imageUrl':
            'https://images.unsplash.com/photo-1509228627152-72ae9ae6848d',
        'tags': ['GRE', 'quantitative', 'math', 'graduate'],
        'isPublic': true,
        'isPremium': true,
        'sections': [
          {
            'name': 'Quantitative Reasoning',
            'duration': 35,
            'questionCount': 20,
          },
        ],
        'questions': [
          {
            'id': 'gre_q1_q1',
            'question': 'Quantity A: 2³ × 2⁵\nQuantity B: 4⁴',
            'type': 'quantitative_comparison',
            'options': [
              'Quantity A is greater',
              'Quantity B is greater',
              'The two quantities are equal',
              'Cannot be determined',
            ],
            'correctAnswer': 2,
            'explanation':
                'Quantity A: 2³ × 2⁵ = 2⁸ = 256\nQuantity B: 4⁴ = (2²)⁴ = 2⁸ = 256\nEqual!',
            'difficulty': 'medium',
            'points': 1,
          },
          {
            'id': 'gre_q1_q2',
            'question': 'If x + y = 10 and x - y = 4, what is x?',
            'type': 'multiple_choice',
            'options': ['3', '5', '7', '9'],
            'correctAnswer': 2,
            'explanation': 'Add equations: 2x = 14, so x = 7',
            'difficulty': 'medium',
            'points': 1,
          },
          {
            'id': 'gre_q1_q3',
            'question':
                'A cylinder has radius 3 and height 4. What is its volume? (Use π ≈ 3.14)',
            'type': 'multiple_choice',
            'options': ['36π', '48π', '108', '113'],
            'correctAnswer': 0,
            'explanation': 'V = πr²h = π(3)²(4) = π(9)(4) = 36π',
            'difficulty': 'easy',
            'points': 1,
          },
        ],
      },

      {
        'id': 'gre_writing_practice_1',
        'name': 'GRE Analytical Writing #1',
        'type': 'GRE',
        'subject': 'Analytical Writing',
        'difficulty': 'advanced',
        'description':
            'GRE essay prompts: Analyze an Issue and Analyze an Argument',
        'duration': 60, // 30 min each
        'totalQuestions': 2,
        'passingScore': 70,
        'imageUrl':
            'https://images.unsplash.com/photo-1455390582262-044cdead277a',
        'tags': ['GRE', 'writing', 'essays', 'analytical'],
        'isPublic': true,
        'isPremium': true,
        'sections': [
          {
            'name': 'Issue Task',
            'duration': 30,
            'questionCount': 1,
          },
          {
            'name': 'Argument Task',
            'duration': 30,
            'questionCount': 1,
          },
        ],
        'questions': [
          {
            'id': 'gre_w1_q1',
            'question':
                'Issue Task: "The best way to teach is to praise positive actions and ignore negative ones."\n\nWrite a response in which you discuss the extent to which you agree or disagree with the recommendation and explain your reasoning.',
            'type': 'essay',
            'rubric':
                'Scored 0-6 on clarity of ideas, organization, reasoning, and language use',
            'difficulty': 'advanced',
            'points': 50,
          },
          {
            'id': 'gre_w1_q2',
            'question':
                'Argument Task: "A recent study found that employees who work from home are 15% more productive than office workers. Therefore, all companies should adopt remote work policies."\n\nWrite a response analyzing the logical flaws in the argument.',
            'type': 'essay',
            'rubric':
                'Scored 0-6 on identification of assumptions, analysis of evidence, and coherence',
            'difficulty': 'advanced',
            'points': 50,
          },
        ],
      },
    ];
  }
}
