import 'tunisian_dishes_data.dart';

class Dish {
  final String name;
  final String description;
  final String emoji;
  final double defaultPortionG;
  final String category;

  const Dish({
    required this.name,
    required this.description,
    required this.emoji,
    required this.defaultPortionG,
    required this.category,
  });
}

final List<Dish> commonDishes = [
  // Proteins
  Dish(
    name: 'Chicken Breast (100g)',
    description: 'Grilled chicken breast',
    emoji: '🍗',
    defaultPortionG: 150,
    category: 'Protein',
  ),
  Dish(
    name: 'Salmon Fillet (100g)',
    description: 'Grilled salmon with omega-3',
    emoji: '🐟',
    defaultPortionG: 150,
    category: 'Protein',
  ),
  Dish(
    name: 'Beef Steak (100g)',
    description: 'Lean beef steak',
    emoji: '🥩',
    defaultPortionG: 150,
    category: 'Protein',
  ),
  Dish(
    name: 'Turkey (100g)',
    description: 'Turkey breast',
    emoji: '🦃',
    defaultPortionG: 150,
    category: 'Protein',
  ),
  Dish(
    name: 'Eggs (2)',
    description: 'Boiled or scrambled eggs',
    emoji: '🥚',
    defaultPortionG: 120,
    category: 'Protein',
  ),
  Dish(
    name: 'Tofu (200g)',
    description: 'Plant-based protein',
    emoji: '🟫',
    defaultPortionG: 200,
    category: 'Protein',
  ),

  // Carbs
  Dish(
    name: 'Brown Rice (1 cup cooked)',
    description: 'Complex carbs and fiber',
    emoji: '🍚',
    defaultPortionG: 200,
    category: 'Carbs',
  ),
  Dish(
    name: 'Pasta (1 cup cooked)',
    description: 'Whole wheat pasta',
    emoji: '🍝',
    defaultPortionG: 200,
    category: 'Carbs',
  ),
  Dish(
    name: 'Sweet Potato (1 medium)',
    description: 'Rich in vitamins and carbs',
    emoji: '🍠',
    defaultPortionG: 150,
    category: 'Carbs',
  ),
  Dish(
    name: 'Oatmeal (1 cup)',
    description: 'Breakfast with fiber',
    emoji: '🥣',
    defaultPortionG: 240,
    category: 'Carbs',
  ),
  Dish(
    name: 'Bread (1 slice)',
    description: 'Whole grain bread',
    emoji: '🍞',
    defaultPortionG: 30,
    category: 'Carbs',
  ),
  Dish(
    name: 'Quinoa (1 cup cooked)',
    description: 'Complete protein grain',
    emoji: '🌾',
    defaultPortionG: 185,
    category: 'Carbs',
  ),

  // Vegetables
  Dish(
    name: 'Broccoli (1 cup)',
    description: 'Green cruciferous vegetable',
    emoji: '🥦',
    defaultPortionG: 90,
    category: 'Vegetables',
  ),
  Dish(
    name: 'Spinach Salad',
    description: 'Iron-rich leafy greens',
    emoji: '🥬',
    defaultPortionG: 100,
    category: 'Vegetables',
  ),
  Dish(
    name: 'Carrots (1 medium)',
    description: 'Rich in beta-carotene',
    emoji: '🥕',
    defaultPortionG: 60,
    category: 'Vegetables',
  ),
  Dish(
    name: 'Bell Peppers',
    description: 'Colorful vegetable',
    emoji: '🫑',
    defaultPortionG: 120,
    category: 'Vegetables',
  ),
  Dish(
    name: 'Tomato Salad',
    description: 'Fresh tomatoes',
    emoji: '🍅',
    defaultPortionG: 150,
    category: 'Vegetables',
  ),
  Dish(
    name: 'Cucumber (1)',
    description: 'Low calorie, hydrating',
    emoji: '🥒',
    defaultPortionG: 200,
    category: 'Vegetables',
  ),

  // Fruits
  Dish(
    name: 'Banana (1)',
    description: 'Potassium and carbs',
    emoji: '🍌',
    defaultPortionG: 120,
    category: 'Fruits',
  ),
  Dish(
    name: 'Apple (1)',
    description: 'Fiber and vitamins',
    emoji: '🍎',
    defaultPortionG: 180,
    category: 'Fruits',
  ),
  Dish(
    name: 'Berries (1 cup)',
    description: 'Antioxidant rich',
    emoji: '🫐',
    defaultPortionG: 150,
    category: 'Fruits',
  ),
  Dish(
    name: 'Orange (1)',
    description: 'Vitamin C rich',
    emoji: '🍊',
    defaultPortionG: 130,
    category: 'Fruits',
  ),
  Dish(
    name: 'Watermelon (1 slice)',
    description: 'Hydrating fruit',
    emoji: '🍉',
    defaultPortionG: 300,
    category: 'Fruits',
  ),
  Dish(
    name: 'Avocado (1)',
    description: 'Healthy fats',
    emoji: '🥑',
    defaultPortionG: 150,
    category: 'Fruits',
  ),

  // Dairy
  Dish(
    name: 'Greek Yogurt (200g)',
    description: 'High protein yogurt',
    emoji: '🥛',
    defaultPortionG: 200,
    category: 'Dairy',
  ),
  Dish(
    name: 'Milk (1 cup)',
    description: 'Whole milk',
    emoji: '🥛',
    defaultPortionG: 240,
    category: 'Dairy',
  ),
  Dish(
    name: 'Cheese (50g)',
    description: 'Cheddar cheese',
    emoji: '🧀',
    defaultPortionG: 50,
    category: 'Dairy',
  ),
  Dish(
    name: 'Cottage Cheese (200g)',
    description: 'Protein packed',
    emoji: '🍶',
    defaultPortionG: 200,
    category: 'Dairy',
  ),

  // Prepared Meals
  Dish(
    name: 'Grilled Chicken with Rice',
    description: 'Complete meal',
    emoji: '🍱',
    defaultPortionG: 350,
    category: 'Plat principal',
  ),
  Dish(
    name: 'Salmon with Vegetables',
    description: 'Protein and veggies',
    emoji: '🍲',
    defaultPortionG: 300,
    category: 'Plat principal',
  ),
  Dish(
    name: 'Tuna Salad',
    description: 'Fresh tuna salad',
    emoji: '🥗',
    defaultPortionG: 200,
    category: 'Plat principal',
  ),
  Dish(
    name: 'Vegetable Soup',
    description: 'Homemade soup',
    emoji: '🍜',
    defaultPortionG: 300,
    category: 'Plat principal',
  ),
  Dish(
    name: 'Pizza (1 slice)',
    description: 'Regular pizza',
    emoji: '🍕',
    defaultPortionG: 100,
    category: 'Plat principal',
  ),
  Dish(
    name: 'Hamburger',
    description: 'Beef burger',
    emoji: '🍔',
    defaultPortionG: 200,
    category: 'Plat principal',
  ),

  // Nuts & Seeds
  Dish(
    name: 'Almonds (handful)',
    description: 'Healthy nuts',
    emoji: '🥜',
    defaultPortionG: 30,
    category: 'Nuts & Seeds',
  ),
  Dish(
    name: 'Peanut Butter (2 tbsp)',
    description: 'Protein and fats',
    emoji: '🥜',
    defaultPortionG: 32,
    category: 'Nuts & Seeds',
  ),
  Dish(
    name: 'Chia Seeds (2 tbsp)',
    description: 'Omega-3 rich',
    emoji: '⚫',
    defaultPortionG: 28,
    category: 'Nuts & Seeds',
  ),

  // Beverages
  Dish(
    name: 'Protein Shake',
    description: 'Whey protein shake',
    emoji: '🥤',
    defaultPortionG: 300,
    category: 'Beverages',
  ),
  Dish(
    name: 'Green Tea',
    description: 'Antioxidant tea',
    emoji: '🍵',
    defaultPortionG: 240,
    category: 'Beverages',
  ),
  Dish(
    name: 'Coffee (1 cup)',
    description: 'Black coffee',
    emoji: '☕',
    defaultPortionG: 240,
    category: 'Beverages',
  ),
];

/// Combined list of all dishes (international + Tunisian/Maghrebi).
final List<Dish> allDishes = [...commonDishes, ...tunisianDishes];
