class UserProfile {
  final String userId;
  final double height; // in cm
  final double weight; // in kg
  final double targetBmi;
  final String geminiApiKey;
  final String
  backendUrl; // Vercel proxy URL (e.g. https://nutrilens-backend.vercel.app)
  final String internalSecret; // Pre-shared secret key
  final String gender;
  final int age;
  final String dietaryChoice;
  final String customPreference;
  final String languagePreference;

  UserProfile({
    this.userId = '',
    required this.height,
    required this.weight,
    required this.targetBmi,
    this.geminiApiKey = '',
    this.backendUrl = 'https://nutrilens-api.vercel.app/',
    this.internalSecret = 'Somnia',
    this.gender = 'General',
    this.age = 25,
    this.dietaryChoice = 'None',
    this.customPreference = '',
    this.languagePreference = 'English',
  });



  // Calculate current BMI
  double get currentBmi {
    if (height <= 0) return 0.0;
    double heightInMeters = height / 100;
    return weight / (heightInMeters * heightInMeters);
  }

  // Calculate target weight based on target BMI
  double get targetWeight {
    if (height <= 0) return 0.0;
    double heightInMeters = height / 100;
    return targetBmi * (heightInMeters * heightInMeters);
  }

  // BMI Category text and color
  String get bmiCategory {
    double bmi = currentBmi;
    if (bmi < 18.5) return 'Underweight';
    if (bmi < 25.0) return 'Normal';
    if (bmi < 30.0) return 'Overweight';
    return 'Obese';
  }

  // Recommended daily calorie intake based on BMR (Mifflin-St Jeor) and activity level
  double get recommendedCalories {
    if (height <= 0 || weight <= 0) return 2000.0;

    // Base BMR estimate
    double bmr;
    if (gender == 'Male') {
      bmr = (10 * weight) + (6.25 * height) - (5 * age) + 5;
    } else if (gender == 'Female') {
      bmr = (10 * weight) + (6.25 * height) - (5 * age) - 161;
    } else {
      bmr = (10 * weight) + (6.25 * height) - (5 * age) - 78; // Neutral average
    }

    // Moderate activity level multiplier
    double tdee = bmr * 1.375;

    // Adjust based on Target BMI vs Current BMI
    double bmiDiff = targetBmi - currentBmi;
    if (bmiDiff < -0.5) {
      // User wants to lose weight (deficit)
      return (tdee - 400).clamp(1200.0, 4000.0);
    } else if (bmiDiff > 0.5) {
      // User wants to gain weight (surplus)
      return (tdee + 300).clamp(1500.0, 5000.0);
    } else {
      // Maintenance
      return tdee.clamp(1200.0, 4000.0);
    }
  }

  // Macro split: 30% Protein, 30% Fat, 40% Carbs
  // Protein: 4 kcal/g, Fat: 9 kcal/g, Carbs: 4 kcal/g
  double get targetProtein {
    return (recommendedCalories * 0.30) / 4;
  }

  double get targetFat {
    return (recommendedCalories * 0.30) / 9;
  }

  double get targetCarbs {
    return (recommendedCalories * 0.40) / 4;
  }

  Map<String, dynamic> toJson() => {
    'userId': userId,
    'height': height,
    'weight': weight,
    'targetBmi': targetBmi,
    'geminiApiKey': geminiApiKey,
    'backendUrl': backendUrl,
    'internalSecret': internalSecret,
    'gender': gender,
    'age': age,
    'dietaryChoice': dietaryChoice,
    'customPreference': customPreference,
    'languagePreference': languagePreference,
  };

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      userId: json['userId'] as String? ?? '',
      height: (json['height'] as num?)?.toDouble() ?? 170.0,
      weight: (json['weight'] as num?)?.toDouble() ?? 65.0,
      targetBmi: (json['targetBmi'] as num?)?.toDouble() ?? 22.0,
      geminiApiKey: json['geminiApiKey'] as String? ?? '',
      backendUrl: json['backendUrl'] as String? ?? 'https://nutrilens-api.vercel.app/',
      internalSecret: json['internalSecret'] as String? ?? 'Somnia',
      gender: json['gender'] as String? ?? 'General',
      age: json['age'] as int? ?? 25,
      dietaryChoice: json['dietaryChoice'] as String? ?? 'None',
      customPreference: json['customPreference'] as String? ?? '',
      languagePreference: json['languagePreference'] as String? ?? 'English',
    );
  }


  UserProfile copyWith({
    String? userId,
    double? height,
    double? weight,
    double? targetBmi,
    String? geminiApiKey,
    String? backendUrl,
    String? internalSecret,
    String? gender,
    int? age,
    String? dietaryChoice,
    String? customPreference,
    String? languagePreference,
  }) {
    return UserProfile(
      userId: userId ?? this.userId,
      height: height ?? this.height,
      weight: weight ?? this.weight,
      targetBmi: targetBmi ?? this.targetBmi,
      geminiApiKey: geminiApiKey ?? this.geminiApiKey,
      backendUrl: backendUrl ?? this.backendUrl,
      internalSecret: internalSecret ?? this.internalSecret,
      gender: gender ?? this.gender,
      age: age ?? this.age,
      dietaryChoice: dietaryChoice ?? this.dietaryChoice,
      customPreference: customPreference ?? this.customPreference,
      languagePreference: languagePreference ?? this.languagePreference,
    );
  }

}
