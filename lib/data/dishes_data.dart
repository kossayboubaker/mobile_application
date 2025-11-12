class Dish {
  final String name;
  final String description;
  final String emoji;

  Dish({
    required this.name,
    required this.description,
    required this.emoji,
  });
}

final List<Dish> commonDishes = [
  // Proteins
  Dish(
    name: 'Chicken Breast (100g)',
    description: 'Grilled chicken breast',
    emoji: '🍗',
  ),
  Dish(
    name: 'Salmon Fillet (100g)',
    description: 'Grilled salmon with omega-3',
    emoji: '🐟',
  ),
  Dish(
    name: 'Beef Steak (100g)',
    description: 'Lean beef steak',
    emoji: '🥩',
  ),
  Dish(
    name: 'Turkey (100g)',
    description: 'Turkey breast',
    emoji: '🦃',
  ),
  Dish(
    name: 'Eggs (2)',
    description: 'Boiled or scrambled eggs',
    emoji: '🥚',
  ),
  Dish(
    name: 'Tofu (200g)',
    description: 'Plant-based protein',
    emoji: '🟫',
  ),

  // Carbs
  Dish(
    name: 'Brown Rice (1 cup cooked)',
    description: 'Complex carbs and fiber',
    emoji: '🍚',
  ),
  Dish(
    name: 'Pasta (1 cup cooked)',
    description: 'Whole wheat pasta',
    emoji: '🍝',
  ),
  Dish(
    name: 'Sweet Potato (1 medium)',
    description: 'Rich in vitamins and carbs',
    emoji: '🍠',
  ),
  Dish(
    name: 'Oatmeal (1 cup)',
    description: 'Breakfast with fiber',
    emoji: '🥣',
  ),
  Dish(
    name: 'Bread (1 slice)',
    description: 'Whole grain bread',
    emoji: '🍞',
  ),
  Dish(
    name: 'Quinoa (1 cup cooked)',
    description: 'Complete protein grain',
    emoji: '🌾',
  ),

  // Vegetables
  Dish(
    name: 'Broccoli (1 cup)',
    description: 'Green cruciferous vegetable',
    emoji: '🥦',
  ),
  Dish(
    name: 'Spinach Salad',
    description: 'Iron-rich leafy greens',
    emoji: '🥬',
  ),
  Dish(
    name: 'Carrots (1 medium)',
    description: 'Rich in beta-carotene',
    emoji: '🥕',
  ),
  Dish(
    name: 'Bell Peppers',
    description: 'Colorful vegetable',
    emoji: '🫑',
  ),
  Dish(
    name: 'Tomato Salad',
    description: 'Fresh tomatoes',
    emoji: '🍅',
  ),
  Dish(
    name: 'Cucumber (1)',
    description: 'Low calorie, hydrating',
    emoji: '🥒',
  ),

  // Fruits
  Dish(
    name: 'Banana (1)',
    description: 'Potassium and carbs',
    emoji: '🍌',
  ),
  Dish(
    name: 'Apple (1)',
    description: 'Fiber and vitamins',
    emoji: '🍎',
  ),
  Dish(
    name: 'Berries (1 cup)',
    description: 'Antioxidant rich',
    emoji: '🫐',
  ),
  Dish(
    name: 'Orange (1)',
    description: 'Vitamin C rich',
    emoji: '🍊',
  ),
  Dish(
    name: 'Watermelon (1 slice)',
    description: 'Hydrating fruit',
    emoji: '🍉',
  ),
  Dish(
    name: 'Avocado (1)',
    description: 'Healthy fats',
    emoji: '🥑',
  ),

  // Dairy
  Dish(
    name: 'Greek Yogurt (200g)',
    description: 'High protein yogurt',
    emoji: '🥛',
  ),
  Dish(
    name: 'Milk (1 cup)',
    description: 'Whole milk',
    emoji: '🥛',
  ),
  Dish(
    name: 'Cheese (50g)',
    description: 'Cheddar cheese',
    emoji: '🧀',
  ),
  Dish(
    name: 'Cottage Cheese (200g)',
    description: 'Protein packed',
    emoji: '🍶',
  ),

  // Prepared Meals
  Dish(
    name: 'Grilled Chicken with Rice',
    description: 'Complete meal',
    emoji: '🍱',
  ),
  Dish(
    name: 'Salmon with Vegetables',
    description: 'Protein and veggies',
    emoji: '🍲',
  ),
  Dish(
    name: 'Tuna Salad',
    description: 'Fresh tuna salad',
    emoji: '🥗',
  ),
  Dish(
    name: 'Vegetable Soup',
    description: 'Homemade soup',
    emoji: '🍜',
  ),
  Dish(
    name: 'Pizza (1 slice)',
    description: 'Regular pizza',
    emoji: '🍕',
  ),
  Dish(
    name: 'Hamburger',
    description: 'Beef burger',
    emoji: '🍔',
  ),

  // Nuts & Seeds
  Dish(
    name: 'Almonds (handful)',
    description: 'Healthy nuts',
    emoji: '🥜',
  ),
  Dish(
    name: 'Peanut Butter (2 tbsp)',
    description: 'Protein and fats',
    emoji: '🥜',
  ),
  Dish(
    name: 'Chia Seeds (2 tbsp)',
    description: 'Omega-3 rich',
    emoji: '⚫',
  ),

  // Beverages
  Dish(
    name: 'Protein Shake',
    description: 'Whey protein shake',
    emoji: '🥤',
  ),
  Dish(
    name: 'Green Tea',
    description: 'Antioxidant tea',
    emoji: '🍵',
  ),
  Dish(
    name: 'Coffee (1 cup)',
    description: 'Black coffee',
    emoji: '☕',
  ),
];
