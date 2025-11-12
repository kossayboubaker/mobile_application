class Meal {
  final String name;
  final String time;
  final String description;
  final int calories;
  final List<String> ingredients;

  Meal({
    required this.name,
    required this.time,
    required this.description,
    required this.calories,
    this.ingredients = const [],
  });
}

class Diet {
  final String id;
  final String name;
  final String description;
  final String imageUrl;
  final String type;
  final List<Meal> meals;
  final int dailyCalories;

  Diet({
    required this.id,
    required this.name,
    required this.description,
    required this.imageUrl,
    required this.type,
    required this.meals,
    required this.dailyCalories,
  });
}