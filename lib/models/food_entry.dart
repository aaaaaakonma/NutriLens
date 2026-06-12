class FoodEntry {
  final String id;
  final String name;
  final double protein; // in grams
  final double fat; // in grams
  final double carbs; // in grams
  final double fiber; // in grams
  final double iron; // in milligrams
  final double sodium; // in milligrams
  final double calcium; // in milligrams
  final double potassium; // in milligrams
  final DateTime timestamp;
  final String? description; // Optional user description/context

  FoodEntry({
    required this.id,
    required this.name,
    required this.protein,
    required this.fat,
    required this.carbs,
    this.fiber = 0.0,
    this.iron = 0.0,
    this.sodium = 0.0,
    this.calcium = 0.0,
    this.potassium = 0.0,
    required this.timestamp,
    this.description,
  });

  // Calculate calories: 4*protein + 9*fat + 4*carbs
  double get calories {
    return (protein * 4) + (fat * 9) + (carbs * 4);
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'protein': protein,
    'fat': fat,
    'carbs': carbs,
    'fiber': fiber,
    'iron': iron,
    'sodium': sodium,
    'calcium': calcium,
    'potassium': potassium,
    'timestamp': timestamp.toIso8601String(),
    'description': description,
  };

  factory FoodEntry.fromJson(Map<String, dynamic> json) {
    return FoodEntry(
      id: json['id'] as String,
      name: json['name'] as String? ?? 'Unknown Food',
      protein: (json['protein'] as num?)?.toDouble() ?? 0.0,
      fat: (json['fat'] as num?)?.toDouble() ?? 0.0,
      carbs: (json['carbs'] as num?)?.toDouble() ?? 0.0,
      fiber: (json['fiber'] as num?)?.toDouble() ?? 0.0,
      iron: (json['iron'] as num?)?.toDouble() ?? 0.0,
      sodium: (json['sodium'] as num?)?.toDouble() ?? 0.0,
      calcium: (json['calcium'] as num?)?.toDouble() ?? 0.0,
      potassium: (json['potassium'] as num?)?.toDouble() ?? 0.0,
      timestamp: DateTime.parse(json['timestamp'] as String),
      description: json['description'] as String?,
    );
  }

  FoodEntry copyWith({
    String? id,
    String? name,
    double? protein,
    double? fat,
    double? carbs,
    double? fiber,
    double? iron,
    double? sodium,
    double? calcium,
    double? potassium,
    DateTime? timestamp,
    String? description,
  }) {
    return FoodEntry(
      id: id ?? this.id,
      name: name ?? this.name,
      protein: protein ?? this.protein,
      fat: fat ?? this.fat,
      carbs: carbs ?? this.carbs,
      fiber: fiber ?? this.fiber,
      iron: iron ?? this.iron,
      sodium: sodium ?? this.sodium,
      calcium: calcium ?? this.calcium,
      potassium: potassium ?? this.potassium,
      timestamp: timestamp ?? this.timestamp,
      description: description ?? this.description,
    );
  }
}
