/// Subject category enumeration for the intelligent knowledge ecosystem
enum SubjectCategory {
  // Academic - K-12 & University
  mathematics,
  science,
  language,
  socialStudies,
  arts,
  physicalEducation,

  // STEM Advanced
  computerScience,
  engineering,
  dataScience,
  artificialIntelligence,
  robotics,

  // Professional & Career
  business,
  finance,
  marketing,
  projectManagement,
  leadership,

  // Test Preparation
  standardizedTests,
  certifications,
  licensureExams,

  // Languages
  worldLanguages,
  programmingLanguages,

  // Creative & Design
  graphicDesign,
  videoProduction,
  music,
  photography,
  writing,

  // Technology & IT
  cloudComputing,
  cybersecurity,
  networking,
  databases,
  devOps,

  // Health & Medicine
  medicine,
  nursing,
  publicHealth,
  nutrition,
  mentalHealth,

  // Hobbies & Interests
  cooking,
  gardening,
  sports,
  gaming,
  crafts,

  // Special Education
  learningDifferences,
  giftedEducation,
  earlyChildhood,

  // Life Skills
  personalDevelopment,
  communicationSkills,
  financialLiteracy,
  parentingEducation,

  // Industry-Specific
  aviation,
  construction,
  automotive,
  culinary,
  fashion,
}

extension SubjectCategoryExtension on SubjectCategory {
  String get displayName {
    return toString()
        .split('.')
        .last
        .replaceAllMapped(
          RegExp(r'[A-Z]'),
          (match) => ' ${match.group(0)}',
        )
        .trim();
  }

  String get iconName {
    switch (this) {
      case SubjectCategory.mathematics:
        return 'calculate';
      case SubjectCategory.science:
        return 'science';
      case SubjectCategory.language:
        return 'translate';
      case SubjectCategory.socialStudies:
        return 'public';
      case SubjectCategory.arts:
        return 'palette';
      case SubjectCategory.physicalEducation:
        return 'sports';
      case SubjectCategory.computerScience:
        return 'computer';
      case SubjectCategory.engineering:
        return 'engineering';
      case SubjectCategory.dataScience:
        return 'analytics';
      case SubjectCategory.artificialIntelligence:
        return 'psychology';
      case SubjectCategory.robotics:
        return 'smart_toy';
      case SubjectCategory.business:
        return 'business';
      case SubjectCategory.finance:
        return 'account_balance';
      case SubjectCategory.marketing:
        return 'campaign';
      case SubjectCategory.projectManagement:
        return 'task_alt';
      case SubjectCategory.leadership:
        return 'groups';
      case SubjectCategory.standardizedTests:
        return 'assignment';
      case SubjectCategory.certifications:
        return 'verified';
      case SubjectCategory.licensureExams:
        return 'workspace_premium';
      case SubjectCategory.worldLanguages:
        return 'language';
      case SubjectCategory.programmingLanguages:
        return 'code';
      case SubjectCategory.graphicDesign:
        return 'design_services';
      case SubjectCategory.videoProduction:
        return 'videocam';
      case SubjectCategory.music:
        return 'music_note';
      case SubjectCategory.photography:
        return 'photo_camera';
      case SubjectCategory.writing:
        return 'edit';
      case SubjectCategory.cloudComputing:
        return 'cloud';
      case SubjectCategory.cybersecurity:
        return 'security';
      case SubjectCategory.networking:
        return 'lan';
      case SubjectCategory.databases:
        return 'storage';
      case SubjectCategory.devOps:
        return 'developer_mode';
      case SubjectCategory.medicine:
        return 'medical_services';
      case SubjectCategory.nursing:
        return 'local_hospital';
      case SubjectCategory.publicHealth:
        return 'health_and_safety';
      case SubjectCategory.nutrition:
        return 'restaurant';
      case SubjectCategory.mentalHealth:
        return 'psychology';
      case SubjectCategory.cooking:
        return 'restaurant_menu';
      case SubjectCategory.gardening:
        return 'yard';
      case SubjectCategory.sports:
        return 'sports_soccer';
      case SubjectCategory.gaming:
        return 'sports_esports';
      case SubjectCategory.crafts:
        return 'handyman';
      case SubjectCategory.learningDifferences:
        return 'accessibility_new';
      case SubjectCategory.giftedEducation:
        return 'star';
      case SubjectCategory.earlyChildhood:
        return 'child_care';
      case SubjectCategory.personalDevelopment:
        return 'self_improvement';
      case SubjectCategory.communicationSkills:
        return 'forum';
      case SubjectCategory.financialLiteracy:
        return 'savings';
      case SubjectCategory.parentingEducation:
        return 'family_restroom';
      case SubjectCategory.aviation:
        return 'flight';
      case SubjectCategory.construction:
        return 'construction';
      case SubjectCategory.automotive:
        return 'directions_car';
      case SubjectCategory.culinary:
        return 'restaurant';
      case SubjectCategory.fashion:
        return 'checkroom';
    }
  }
}

/// Difficulty level for subjects and content
enum DifficultyLevel {
  beginner,
  elementary,
  intermediate,
  advanced,
  expert,
  master,
}

/// Learning style preferences
enum LearningStyle {
  visual,
  auditory,
  kinesthetic,
  readingWriting,
  mixed,
}

/// Subject model for the intelligent knowledge ecosystem
class Subject {
  final String id;
  final String name;
  final String description;
  final SubjectCategory category;
  final DifficultyLevel difficultyLevel;
  final List<String> prerequisites; // IDs of prerequisite subjects
  final List<String> relatedSubjects; // IDs of related subjects
  final List<String> skillsGained; // Skills acquired by completing this subject
  final List<String> careerPaths; // Related career paths
  final List<String> certifications; // Related industry certifications
  final int estimatedHours; // Estimated hours to complete
  final bool isOfficial; // Official/curated vs user-created
  final bool isPremium; // Requires premium subscription
  final String? partnerId; // Google, AWS, Microsoft, etc.
  final String? universityId; // Partner university ID
  final String? iconUrl;
  final String? coverImageUrl;
  final List<LearningStyle> supportedLearningStyles;
  final Map<String, dynamic> metadata; // Flexible metadata
  final int enrollmentCount;
  final double averageRating;
  final DateTime createdAt;
  final DateTime updatedAt;

  Subject({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    this.difficultyLevel = DifficultyLevel.beginner,
    this.prerequisites = const [],
    this.relatedSubjects = const [],
    this.skillsGained = const [],
    this.careerPaths = const [],
    this.certifications = const [],
    this.estimatedHours = 0,
    this.isOfficial = false,
    this.isPremium = false,
    this.partnerId,
    this.universityId,
    this.iconUrl,
    this.coverImageUrl,
    this.supportedLearningStyles = const [],
    this.metadata = const {},
    this.enrollmentCount = 0,
    this.averageRating = 0.0,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'category': category.toString().split('.').last,
      'difficultyLevel': difficultyLevel.toString().split('.').last,
      'prerequisites': prerequisites,
      'relatedSubjects': relatedSubjects,
      'skillsGained': skillsGained,
      'careerPaths': careerPaths,
      'certifications': certifications,
      'estimatedHours': estimatedHours,
      'isOfficial': isOfficial,
      'isPremium': isPremium,
      'partnerId': partnerId,
      'universityId': universityId,
      'iconUrl': iconUrl,
      'coverImageUrl': coverImageUrl,
      'supportedLearningStyles': supportedLearningStyles
          .map((s) => s.toString().split('.').last)
          .toList(),
      'metadata': metadata,
      'enrollmentCount': enrollmentCount,
      'averageRating': averageRating,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory Subject.fromMap(Map<String, dynamic> map) {
    return Subject(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      category: SubjectCategory.values.firstWhere(
        (c) => c.toString().split('.').last == map['category'],
        orElse: () => SubjectCategory.mathematics,
      ),
      difficultyLevel: DifficultyLevel.values.firstWhere(
        (d) => d.toString().split('.').last == map['difficultyLevel'],
        orElse: () => DifficultyLevel.beginner,
      ),
      prerequisites: List<String>.from(map['prerequisites'] ?? []),
      relatedSubjects: List<String>.from(map['relatedSubjects'] ?? []),
      skillsGained: List<String>.from(map['skillsGained'] ?? []),
      careerPaths: List<String>.from(map['careerPaths'] ?? []),
      certifications: List<String>.from(map['certifications'] ?? []),
      estimatedHours: map['estimatedHours'] ?? 0,
      isOfficial: map['isOfficial'] ?? false,
      isPremium: map['isPremium'] ?? false,
      partnerId: map['partnerId'],
      universityId: map['universityId'],
      iconUrl: map['iconUrl'],
      coverImageUrl: map['coverImageUrl'],
      supportedLearningStyles:
          (map['supportedLearningStyles'] as List<dynamic>?)
                  ?.map((s) => LearningStyle.values.firstWhere(
                        (ls) => ls.toString().split('.').last == s,
                        orElse: () => LearningStyle.mixed,
                      ))
                  .toList() ??
              [],
      metadata: Map<String, dynamic>.from(map['metadata'] ?? {}),
      enrollmentCount: map['enrollmentCount'] ?? 0,
      averageRating: (map['averageRating'] ?? 0.0).toDouble(),
      createdAt: DateTime.parse(map['createdAt']),
      updatedAt: DateTime.parse(map['updatedAt']),
    );
  }

  Subject copyWith({
    String? id,
    String? name,
    String? description,
    SubjectCategory? category,
    DifficultyLevel? difficultyLevel,
    List<String>? prerequisites,
    List<String>? relatedSubjects,
    List<String>? skillsGained,
    List<String>? careerPaths,
    List<String>? certifications,
    int? estimatedHours,
    bool? isOfficial,
    bool? isPremium,
    String? partnerId,
    String? universityId,
    String? iconUrl,
    String? coverImageUrl,
    List<LearningStyle>? supportedLearningStyles,
    Map<String, dynamic>? metadata,
    int? enrollmentCount,
    double? averageRating,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Subject(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      category: category ?? this.category,
      difficultyLevel: difficultyLevel ?? this.difficultyLevel,
      prerequisites: prerequisites ?? this.prerequisites,
      relatedSubjects: relatedSubjects ?? this.relatedSubjects,
      skillsGained: skillsGained ?? this.skillsGained,
      careerPaths: careerPaths ?? this.careerPaths,
      certifications: certifications ?? this.certifications,
      estimatedHours: estimatedHours ?? this.estimatedHours,
      isOfficial: isOfficial ?? this.isOfficial,
      isPremium: isPremium ?? this.isPremium,
      partnerId: partnerId ?? this.partnerId,
      universityId: universityId ?? this.universityId,
      iconUrl: iconUrl ?? this.iconUrl,
      coverImageUrl: coverImageUrl ?? this.coverImageUrl,
      supportedLearningStyles:
          supportedLearningStyles ?? this.supportedLearningStyles,
      metadata: metadata ?? this.metadata,
      enrollmentCount: enrollmentCount ?? this.enrollmentCount,
      averageRating: averageRating ?? this.averageRating,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// Custom hybrid subject (user-created combinations)
class HybridSubject extends Subject {
  final List<String> componentSubjectIds; // IDs of combined subjects
  final String creatorId;
  final bool isPublic;

  HybridSubject({
    required super.id,
    required super.name,
    required super.description,
    required super.category,
    required this.componentSubjectIds,
    required this.creatorId,
    this.isPublic = false,
    super.difficultyLevel,
    super.prerequisites,
    super.relatedSubjects,
    super.skillsGained,
    super.careerPaths,
    super.certifications,
    super.estimatedHours,
    super.isOfficial,
    super.isPremium,
    super.partnerId,
    super.universityId,
    super.iconUrl,
    super.coverImageUrl,
    super.supportedLearningStyles,
    super.metadata,
    super.enrollmentCount,
    super.averageRating,
    super.createdAt,
    super.updatedAt,
  });

  @override
  Map<String, dynamic> toMap() {
    final map = super.toMap();
    map.addAll({
      'componentSubjectIds': componentSubjectIds,
      'creatorId': creatorId,
      'isPublic': isPublic,
      'isHybrid': true,
    });
    return map;
  }

  factory HybridSubject.fromMap(Map<String, dynamic> map) {
    final subject = Subject.fromMap(map);
    return HybridSubject(
      id: subject.id,
      name: subject.name,
      description: subject.description,
      category: subject.category,
      componentSubjectIds: List<String>.from(map['componentSubjectIds'] ?? []),
      creatorId: map['creatorId'] ?? '',
      isPublic: map['isPublic'] ?? false,
      difficultyLevel: subject.difficultyLevel,
      prerequisites: subject.prerequisites,
      relatedSubjects: subject.relatedSubjects,
      skillsGained: subject.skillsGained,
      careerPaths: subject.careerPaths,
      certifications: subject.certifications,
      estimatedHours: subject.estimatedHours,
      isOfficial: subject.isOfficial,
      isPremium: subject.isPremium,
      partnerId: subject.partnerId,
      universityId: subject.universityId,
      iconUrl: subject.iconUrl,
      coverImageUrl: subject.coverImageUrl,
      supportedLearningStyles: subject.supportedLearningStyles,
      metadata: subject.metadata,
      enrollmentCount: subject.enrollmentCount,
      averageRating: subject.averageRating,
      createdAt: subject.createdAt,
      updatedAt: subject.updatedAt,
    );
  }
}

/// Learning path - ordered sequence of subjects
class LearningPath {
  final String id;
  final String name;
  final String description;
  final List<String> subjectIds; // Ordered list of subject IDs
  final String goalDescription;
  final List<String> targetCertifications;
  final List<String> targetCareerPaths;
  final int totalEstimatedHours;
  final DateTime createdAt;

  LearningPath({
    required this.id,
    required this.name,
    required this.description,
    required this.subjectIds,
    required this.goalDescription,
    this.targetCertifications = const [],
    this.targetCareerPaths = const [],
    this.totalEstimatedHours = 0,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'subjectIds': subjectIds,
      'goalDescription': goalDescription,
      'targetCertifications': targetCertifications,
      'targetCareerPaths': targetCareerPaths,
      'totalEstimatedHours': totalEstimatedHours,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory LearningPath.fromMap(Map<String, dynamic> map) {
    return LearningPath(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      subjectIds: List<String>.from(map['subjectIds'] ?? []),
      goalDescription: map['goalDescription'] ?? '',
      targetCertifications:
          List<String>.from(map['targetCertifications'] ?? []),
      targetCareerPaths: List<String>.from(map['targetCareerPaths'] ?? []),
      totalEstimatedHours: map['totalEstimatedHours'] ?? 0,
      createdAt: DateTime.parse(map['createdAt']),
    );
  }
}
