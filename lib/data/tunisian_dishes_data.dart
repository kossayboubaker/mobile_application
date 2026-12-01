// Donnees nutritionnelles basees sur des estimations standard - a valider avec CIQUAL/USDA

import 'dishes_data.dart';

final List<Dish> tunisianDishes = [
  // Plat principal
  Dish(
    name: 'Couscous au mouton',
    description: 'Couscous traditionnel avec mouton et légumes',
    emoji: '🍲',
    defaultPortionG: 350,
    category: 'Plat principal',
  ),
  Dish(
    name: 'Couscous poulet',
    description: 'Couscous au poulet avec légumes mijotés',
    emoji: '🍲',
    defaultPortionG: 300,
    category: 'Plat principal',
  ),
  Dish(
    name: 'Lablabi',
    description: 'Soupe de pois chiches épicée au cumin',
    emoji: '🍜',
    defaultPortionG: 300,
    category: 'Plat principal',
  ),
  Dish(
    name: 'Ojja merguez',
    description: 'Œufs pochés avec merguez et sauce tomate',
    emoji: '🍳',
    defaultPortionG: 250,
    category: 'Plat principal',
  ),
  Dish(
    name: 'Ojja crevettes',
    description: 'Œufs pochés avec crevettes et sauce tomate',
    emoji: '🍳',
    defaultPortionG: 250,
    category: 'Plat principal',
  ),
  Dish(
    name: 'Chakchouka',
    description: 'Ragoût de légumes avec œufs pochés',
    emoji: '🫑',
    defaultPortionG: 250,
    category: 'Plat principal',
  ),
  Dish(
    name: 'Makloub',
    description: 'Riz renversé aux légumes et viande',
    emoji: '🍚',
    defaultPortionG: 300,
    category: 'Plat principal',
  ),
  Dish(
    name: 'Kafteji',
    description: 'Légumes frits avec œufs et harissa',
    emoji: '🥘',
    defaultPortionG: 200,
    category: 'Plat principal',
  ),
  Dish(
    name: 'Marqa ragout',
    description: 'Ragoût de viande aux épices tunisiennes',
    emoji: '🍖',
    defaultPortionG: 300,
    category: 'Plat principal',
  ),
  Dish(
    name: 'Loubia haricots',
    description: 'Haricots blancs en sauce tomate épicée',
    emoji: '🫘',
    defaultPortionG: 250,
    category: 'Plat principal',
  ),
  Dish(
    name: 'Tajine tunisien',
    description: 'Gratin aux œufs, viande hachée et fromage',
    emoji: '🥧',
    defaultPortionG: 200,
    category: 'Plat principal',
  ),
  Dish(
    name: 'Mloukhiya',
    description: 'Sauce aux feuilles de corète avec viande',
    emoji: '🍛',
    defaultPortionG: 200,
    category: 'Plat principal',
  ),
  Dish(
    name: 'Merguez grillees',
    description: 'Saucisses épicées grillées',
    emoji: '🌭',
    defaultPortionG: 150,
    category: 'Plat principal',
  ),
  Dish(
    name: 'Kefta',
    description: 'Boulettes de viande épicées au four',
    emoji: '🥩',
    defaultPortionG: 200,
    category: 'Plat principal',
  ),
  Dish(
    name: 'Pastilla au poulet',
    description: 'Feuilleté au poulet, amandes et cannelle',
    emoji: '🥐',
    defaultPortionG: 200,
    category: 'Plat principal',
  ),

  // Entree
  Dish(
    name: 'Brik a l\'oeuf',
    description: 'Feuille de brick croustillante farcie à l\'œuf',
    emoji: '🥚',
    defaultPortionG: 150,
    category: 'Entree',
  ),
  Dish(
    name: 'Chorba frik',
    description: 'Soupe de blé vert concassé à la viande',
    emoji: '🍵',
    defaultPortionG: 300,
    category: 'Entree',
  ),
  Dish(
    name: 'Chorba vermicelle',
    description: 'Soupe aux vermicelles et légumes',
    emoji: '🍜',
    defaultPortionG: 300,
    category: 'Entree',
  ),
  Dish(
    name: 'Fricasse tunisien',
    description: 'Petit sandwich frit garni de thon et olives',
    emoji: '🥙',
    defaultPortionG: 150,
    category: 'Entree',
  ),
  Dish(
    name: 'Salade mechouia',
    description: 'Salade de légumes grillés à l\'huile d\'olive',
    emoji: '🥗',
    defaultPortionG: 150,
    category: 'Entree',
  ),
  Dish(
    name: 'Salade tunisienne',
    description: 'Tomates, concombres, poivrons et thon',
    emoji: '🥗',
    defaultPortionG: 200,
    category: 'Entree',
  ),
  Dish(
    name: 'Slata jida',
    description: 'Salade fraîche aux herbes et citron',
    emoji: '🥬',
    defaultPortionG: 100,
    category: 'Entree',
  ),

  // Petit-dejeuner
  Dish(
    name: 'Mlawi Msemen',
    description: 'Galette feuilletée croustillante à la poêle',
    emoji: '🫓',
    defaultPortionG: 100,
    category: 'Petit-dejeuner',
  ),

  // Dessert
  Dish(
    name: 'Bambalouni',
    description: 'Beignet tunisien soufflé au sucre glace',
    emoji: '🍩',
    defaultPortionG: 80,
    category: 'Dessert',
  ),

  // Condiment
  Dish(
    name: 'Harissa',
    description: 'Pâte de piment rouge épicée',
    emoji: '🌶️',
    defaultPortionG: 20,
    category: 'Condiment',
  ),

  // Fruit sec
  Dish(
    name: 'Dattes Deglet Nour',
    description: 'Dattes dorées de qualité supérieure',
    emoji: '🌴',
    defaultPortionG: 50,
    category: 'Fruit sec',
  ),
  Dish(
    name: 'Figues seches',
    description: 'Figues séchées riches en fibres',
    emoji: '🍈',
    defaultPortionG: 40,
    category: 'Fruit sec',
  ),
  Dish(
    name: 'Amandes',
    description: 'Amandes grillées, source de bons lipides',
    emoji: '🥜',
    defaultPortionG: 30,
    category: 'Fruit sec',
  ),

  // Boisson
  Dish(
    name: 'The a la menthe',
    description: 'Thé vert traditionnel à la menthe fraîche',
    emoji: '🍵',
    defaultPortionG: 200,
    category: 'Boisson',
  ),
  Dish(
    name: 'Jus de grenade',
    description: 'Jus de grenade frais, riche en antioxydants',
    emoji: '🧃',
    defaultPortionG: 250,
    category: 'Boisson',
  ),
];
