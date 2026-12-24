class WeeklyAvailability {
  final int daysPerWeek;
  final int minutesPerSession;
  final List<String> preferredDays;

  const WeeklyAvailability({
    required this.daysPerWeek,
    required this.minutesPerSession,
    this.preferredDays = const [],
  });

  factory WeeklyAvailability.fromJson(Map<String, dynamic> json) {
    return WeeklyAvailability(
      daysPerWeek: (json['daysPerWeek'] as num?)?.toInt() ?? 0,
      minutesPerSession: (json['minutesPerSession'] as num?)?.toInt() ?? 45,
      preferredDays: ((json['preferredDays'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'daysPerWeek': daysPerWeek,
        'minutesPerSession': minutesPerSession,
        'preferredDays': preferredDays,
      };
}

class DeclaredInjury {
  final String zone;
  final String? description;
  final String? since;

  const DeclaredInjury({required this.zone, this.description, this.since});

  factory DeclaredInjury.fromJson(Map<String, dynamic> json) {
    return DeclaredInjury(
      zone: (json['zone'] ?? '').toString(),
      description: json['description']?.toString(),
      since: json['since']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'zone': zone,
        'description': description,
        'since': since,
      };
}

class AthleteProfile {
  final String userId;
  final String nom;
  final String prenom;
  final String? birthDate;
  final int? age;
  final String? gender;
  final double? heightCm;
  final double? currentWeightKg;
  final double? bmi;
  final String? bmiCategory;
  final String? sportLevel;
  final double? experienceYears;
  final List<String> sportsPracticed;
  final List<String> personalGoals;
  final WeeklyAvailability? weeklyAvailability;
  final List<String> trainingPreferences;
  final List<String> availableEquipment;
  final List<String> dietaryPreferences;
  final List<String> restrictions;
  final List<DeclaredInjury> declaredInjuries;
  final bool shareWithCoach;
  final int profileCompleteness;
  final bool completed;
  final String? updatedAt;

  const AthleteProfile({
    required this.userId,
    this.nom = '',
    this.prenom = '',
    this.birthDate,
    this.age,
    this.gender,
    this.heightCm,
    this.currentWeightKg,
    this.bmi,
    this.bmiCategory,
    this.sportLevel,
    this.experienceYears,
    this.sportsPracticed = const [],
    this.personalGoals = const [],
    this.weeklyAvailability,
    this.trainingPreferences = const [],
    this.availableEquipment = const [],
    this.dietaryPreferences = const [],
    this.restrictions = const [],
    this.declaredInjuries = const [],
    this.shareWithCoach = false,
    this.profileCompleteness = 0,
    this.completed = false,
    this.updatedAt,
  });

  factory AthleteProfile.empty(String userId) => AthleteProfile(userId: userId);

  factory AthleteProfile.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? availability;
    if (json['weeklyAvailability'] is Map) {
      availability = Map<String, dynamic>.from(json['weeklyAvailability'] as Map);
    }
    return AthleteProfile(
      userId: (json['userId'] ?? '').toString(),
      nom: (json['nom'] ?? '').toString(),
      prenom: (json['prenom'] ?? '').toString(),
      birthDate: json['birthDate']?.toString(),
      age: (json['age'] as num?)?.toInt(),
      gender: json['gender']?.toString(),
      heightCm: (json['heightCm'] as num?)?.toDouble(),
      currentWeightKg: (json['currentWeightKg'] as num?)?.toDouble(),
      bmi: (json['bmi'] as num?)?.toDouble(),
      bmiCategory: json['bmiCategory']?.toString(),
      sportLevel: json['sportLevel']?.toString(),
      experienceYears: (json['experienceYears'] as num?)?.toDouble(),
      sportsPracticed: _stringList(json['sportsPracticed']),
      personalGoals: _stringList(json['personalGoals']),
      weeklyAvailability:
          availability == null ? null : WeeklyAvailability.fromJson(availability),
      trainingPreferences: _stringList(json['trainingPreferences']),
      availableEquipment: _stringList(json['availableEquipment']),
      dietaryPreferences: _stringList(json['dietaryPreferences']),
      restrictions: _stringList(json['restrictions']),
      declaredInjuries: ((json['declaredInjuries'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => DeclaredInjury.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      shareWithCoach: json['shareWithCoach'] == true,
      profileCompleteness: (json['profileCompleteness'] as num?)?.toInt() ?? 0,
      completed: json['completed'] == true,
      updatedAt: json['updatedAt']?.toString(),
    );
  }

  static List<String> _stringList(dynamic value) =>
      ((value as List?) ?? const []).map((e) => e.toString()).toList();

  Map<String, dynamic> toApiPayload() => {
        'nom': nom.trim(),
        'prenom': prenom.trim(),
        'birthDate': birthDate,
        'gender': gender,
        'heightCm': heightCm,
        'currentWeightKg': currentWeightKg,
        'sportLevel': sportLevel,
        'experienceYears': experienceYears,
        'sportsPracticed': sportsPracticed,
        'personalGoals': personalGoals,
        'weeklyAvailability': weeklyAvailability?.toJson(),
        'trainingPreferences': trainingPreferences,
        'availableEquipment': availableEquipment,
        'dietaryPreferences': dietaryPreferences,
        'restrictions': restrictions,
        'declaredInjuries': declaredInjuries.map((e) => e.toJson()).toList(),
        'shareWithCoach': shareWithCoach,
      };

  AthleteProfile copyWith({
    String? nom,
    String? prenom,
    String? birthDate,
    bool clearBirthDate = false,
    String? gender,
    bool clearGender = false,
    double? heightCm,
    bool clearHeightCm = false,
    double? currentWeightKg,
    bool clearCurrentWeightKg = false,
    String? sportLevel,
    bool clearSportLevel = false,
    double? experienceYears,
    bool clearExperienceYears = false,
    List<String>? sportsPracticed,
    List<String>? personalGoals,
    WeeklyAvailability? weeklyAvailability,
    bool clearWeeklyAvailability = false,
    List<String>? trainingPreferences,
    List<String>? availableEquipment,
    List<String>? dietaryPreferences,
    List<String>? restrictions,
    List<DeclaredInjury>? declaredInjuries,
    bool? shareWithCoach,
  }) {
    return AthleteProfile(
      userId: userId,
      nom: nom ?? this.nom,
      prenom: prenom ?? this.prenom,
      birthDate: clearBirthDate ? null : (birthDate ?? this.birthDate),
      age: age,
      gender: clearGender ? null : (gender ?? this.gender),
      heightCm: clearHeightCm ? null : (heightCm ?? this.heightCm),
      currentWeightKg:
          clearCurrentWeightKg ? null : (currentWeightKg ?? this.currentWeightKg),
      bmi: bmi,
      bmiCategory: bmiCategory,
      sportLevel: clearSportLevel ? null : (sportLevel ?? this.sportLevel),
      experienceYears:
          clearExperienceYears ? null : (experienceYears ?? this.experienceYears),
      sportsPracticed: sportsPracticed ?? this.sportsPracticed,
      personalGoals: personalGoals ?? this.personalGoals,
      weeklyAvailability: clearWeeklyAvailability
          ? null
          : (weeklyAvailability ?? this.weeklyAvailability),
      trainingPreferences: trainingPreferences ?? this.trainingPreferences,
      availableEquipment: availableEquipment ?? this.availableEquipment,
      dietaryPreferences: dietaryPreferences ?? this.dietaryPreferences,
      restrictions: restrictions ?? this.restrictions,
      declaredInjuries: declaredInjuries ?? this.declaredInjuries,
      shareWithCoach: shareWithCoach ?? this.shareWithCoach,
      profileCompleteness: profileCompleteness,
      completed: completed,
      updatedAt: updatedAt,
    );
  }

  static const List<String> sportLevels = [
    'beginner',
    'amateur',
    'intermediate',
    'advanced',
    'professional',
  ];

  static String sportLevelLabel(String? token) {
    switch (token) {
      case 'beginner':
        return 'Débutant';
      case 'amateur':
        return 'Amateur';
      case 'intermediate':
        return 'Intermédiaire';
      case 'advanced':
        return 'Avancé';
      case 'professional':
        return 'Professionnel';
      default:
        return 'Non renseigné';
    }
  }

  static const List<String> genderOptions = [
    'male',
    'female',
    'other',
    'prefer_not_to_say',
  ];

  static String genderLabel(String? token) {
    switch (token) {
      case 'male':
        return 'Homme';
      case 'female':
        return 'Femme';
      case 'other':
        return 'Autre';
      case 'prefer_not_to_say':
        return 'Préfère ne pas répondre';
      default:
        return 'Non renseigné';
    }
  }

  static const List<String> goalTypes = [
    'weight_loss',
    'muscle_gain',
    'fat_loss',
    'strength',
    'endurance',
    'fitness_maintenance',
    'general_wellness',
  ];

  static String goalTypeLabel(String? token) {
    switch (token) {
      case 'weight_loss':
        return 'Perte de poids';
      case 'muscle_gain':
        return 'Prise de muscle';
      case 'fat_loss':
        return 'Perte de gras';
      case 'strength':
        return 'Force';
      case 'endurance':
        return 'Endurance';
      case 'fitness_maintenance':
        return 'Maintien de la forme';
      case 'general_wellness':
        return 'Bien-être général';
      default:
        return 'Objectif';
    }
  }

  static const List<String> dayKeys = [
    'mon',
    'tue',
    'wed',
    'thu',
    'fri',
    'sat',
    'sun',
  ];

  static String dayLabel(String key) {
    switch (key) {
      case 'mon':
        return 'Lun';
      case 'tue':
        return 'Mar';
      case 'wed':
        return 'Mer';
      case 'thu':
        return 'Jeu';
      case 'fri':
        return 'Ven';
      case 'sat':
        return 'Sam';
      case 'sun':
        return 'Dim';
      default:
        return key;
    }
  }
}
