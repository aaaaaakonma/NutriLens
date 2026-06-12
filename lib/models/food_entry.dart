class FoodEntry {
  final String id;
  final String name;
  final double protein; // in grams
  final double fat; // in grams
  final double carbs; // in grams
  final DateTime timestamp;
  final String? description; // Optional user description/context

  FoodEntry({
    required this.id,
    required this.name,
    required this.protein,
    required this.fat,
    required this.carbs,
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
    DateTime? timestamp,
    String? description,
  }) {
    return FoodEntry(
      id: id ?? this.id,
      name: name ?? this.name,
      protein: protein ?? this.protein,
      fat: fat ?? this.fat,
      carbs: carbs ?? this.carbs,
      timestamp: timestamp ?? this.timestamp,
      description: description ?? this.description,
    );
  }
}
