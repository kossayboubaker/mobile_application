# AI Features User Guide

## Quick Start for Developers

### Feature Access
Both AI features are accessible ONLY to athletes and appear on the home dashboard after login.

**Dashboard Location:** Athlete Home Dashboard > "Assistant IA" section

---

## Feature 1: Calorie Calculator 🍽️

### Purpose
Helps athletes understand the caloric content of their meals by leveraging AI analysis of selected dishes.

### How to Use

#### Step 1: Navigate
- From athlete home dashboard, tap **"Calculer les Calories"** button
- Page displays a grid of 40+ common dishes

#### Step 2: Search (Optional)
- Use the search bar at top to filter dishes
- Search by dish name or description
- Example: typing "chicken" shows all chicken-based dishes

#### Step 3: Select Dishes
- Tap on dish cards to select them
- Selected cards turn green with white text
- Cards deselect by tapping again
- Multiple selections allowed

#### Step 4: View Summary
- Selected dishes appear in blue chips below the grid
- Shows count: "Plats sélectionnés (X)"
- Can remove items by tapping the X on each chip

#### Step 5: Calculate
- Tap **"Calculer les calories"** button (green)
- Loading spinner appears
- AI processes the request via Groq API

#### Step 6: View Results
- Results display in green container
- Shows detailed calorie breakdown
- Includes nutritional information
- Can select new dishes to recalculate

### Available Dishes

**Proteins (12 items):**
- 🍗 Chicken Breast
- 🐟 Salmon
- 🥩 Beef Steak
- 🐷 Pork Chop
- 🦃 Turkey
- 🥚 Eggs
- 🦐 Shrimp
- 🐙 Calamari
- 🍖 Lamb Chop
- 🦴 Beef Ribs
- 🍗 Chicken Thigh
- 🥔 Fish Fillet

**Carbohydrates (10 items):**
- 🍚 White Rice
- 🍝 Pasta
- 🍞 Wheat Bread
- 🥔 Potato
- 🍠 Sweet Potato
- 🌽 Corn
- 🥣 Oatmeal
- 🍜 Noodles
- 🥯 Bagel
- 🍞 Brown Bread

**Vegetables (8 items):**
- 🥦 Broccoli
- 🥬 Spinach
- 🥕 Carrot
- 🍆 Eggplant
- 🫑 Bell Pepper
- 🍅 Tomato
- 🥒 Cucumber
- 🧅 Onion

**Fruits (8 items):**
- 🍌 Banana
- 🍎 Apple
- 🫐 Blueberries
- 🍊 Orange
- 🍓 Strawberry
- 🍑 Peach
- 🥝 Kiwi
- 🍇 Grapes

**Dairy (5 items):**
- 🥛 Milk
- 🧀 Cheddar Cheese
- 🧈 Butter
- 🍦 Yogurt
- 🥛 Almond Milk

**Prepared Meals (5 items):**
- 🍕 Pizza
- 🍔 Burger
- 🌮 Tacos
- 🍜 Sushi
- 🍲 Soup

**Nuts & Seeds (3 items):**
- 🥜 Peanuts
- 🌰 Almonds
- 🌱 Chia Seeds

**Beverages (5 items):**
- ☕ Coffee
- 🍵 Green Tea
- 🥤 Orange Juice
- 🧃 Apple Juice
- 🥛 Protein Shake

### Example Calculation

**Input:** User selects Chicken Breast, White Rice, Broccoli

**Expected Output:**
```
Analyse Nutritionnelle - 3 plats sélectionnés

Chicken Breast:
- Calories: 165 kcal
- Protéines: 31g
- Lipides: 3.6g
- Glucides: 0g

White Rice:
- Calories: 200 kcal
- Protéines: 4g
- Lipides: 0.3g
- Glucides: 45g

Broccoli:
- Calories: 35 kcal
- Protéines: 3.7g
- Lipides: 0.4g
- Glucides: 7g

TOTAL MEAL:
- Total Calories: 400 kcal
- Protéines: 38.7g
- Lipides: 4.3g
- Glucides: 52g

Recommandation: Excellent repas équilibrée pour post-entraînement!
```

---

## Feature 2: Ask Me (Gym Questions) ❓

### Purpose
Provides personalized fitness, health, and gym-related advice powered by AI.

### How to Use

#### Step 1: Navigate
- From athlete home dashboard, tap **"Ask Me"** button
- Page displays welcome info and suggestion chips

#### Step 2: Choose Question Type

**Option A: Use Suggestions**
- Tap one of the suggestion chips:
  - 💪 **Musculation** - Strength training advice
  - 🏃 **Cardio** - Aerobic exercise guidance
  - 🥗 **Nutrition** - Diet and eating advice
  - 😴 **Récupération** - Recovery and rest strategies
  - ⚖️ **Poids** - Weight management tips
  - 🧘 **Flexibilité** - Flexibility and mobility work

**Option B: Type Custom Question**
- Click in the text area
- Type any question about:
  - Workout routines
  - Exercise techniques
  - Nutrition plans
  - Injury prevention
  - Recovery methods
  - Health concerns

#### Step 3: Submit Question
- Tap **"Obtenir une réponse"** button (blue)
- Loading spinner appears
- AI processes via Groq API

#### Step 4: View Answer
- Answer automatically scrolls into view
- Displayed in blue container with lightbulb icon
- Shows detailed, personalized advice

#### Step 5: Ask Again
- Tap **"Nouvelle question"** button
- Text area clears
- Ask another question

### Example Questions & Answers

**Question 1:** "Comment bien débuter la musculation?"

**Expected Answer:**
```
Bienvenue dans votre parcours de musculation! Voici les principes fondamentaux:

1. PROGRAMME D'ENTRAÎNEMENT:
   - Commencez 3 fois par semaine
   - Cibles: Haut du corps (jour 1), Bas (jour 2), Repos
   - 8-12 répétitions par exercice

2. EXERCICES ESSENTIELS:
   - Haut du corps: Bench press, Row, Pull-ups
   - Bas du corps: Squats, Deadlifts, Leg press

3. ALIMENTATION:
   - 0.8-1g protéine par livres de poids corporel
   - 3 repas + 2 collations
   - 500 calories surplus pour prise de masse

4. PROGRESSION:
   - Augmentez le poids de 5% quand c'est facile
   - Gardez un journal d'entraînement
   - Évaluez tous les 4 semaines

5. REPOS:
   - 7-8 heures de sommeil
   - 48h entre les séances du même groupe

Bonne chance! 💪
```

**Question 2:** "Quel est le meilleur programme de cardio?"

**Expected Answer:**
```
Excellente question! Le cardio dépend de votre objectif:

POUR LA PERTE DE POIDS:
- HIIT: 20-30 min, 2-3 fois/semaine
- Intensité: 80-90% du maximum cardiaque
- Format: 30s haute intensité, 30s repos
- Exemple: Sprint/Walk alternance

POUR L'ENDURANCE:
- Course longue: 45-60 min, 1 fois/semaine
- Rythme: 60-70% du maximum cardiaque
- État stable, conversation possible

POUR LA SANTÉ GÉNÉRALE:
- 150 min modéré ou 75 min vigoureux/semaine
- Marche rapide: 5 jours
- Cyclisme: 3 jours
- Natation: 2 jours

MON RECOMMANDATION:
- Mélangez HIIT + Endurance
- Lundi: HIIT 25 min
- Mercredi: Course 40 min
- Vendredi: Cyclisme 45 min

Résultat: Meilleure condition, plus de calories brûlées!
```

### Tips for Best Results

1. **Be Specific:** More detail = better advice
   - ❌ "How to get fit?"
   - ✅ "I'm 80kg, want to lose 5kg in 8 weeks for beach body"

2. **Ask Follow-ups:** Continue conversation
   - "What if I have only 30 minutes?"
   - "How about a vegetarian diet?"

3. **Different Topics:** Each question can be on any topic
   - Workout design
   - Injury prevention
   - Nutrition
   - Mental health
   - Rest and recovery

4. **Save Answers:** Copy-paste answers to notes app
   - Create your own coach database
   - Reference later

### Common Question Patterns

**Pattern 1: Program Design**
```
"Je suis débutant avec 1 heure libre, 4 jours par semaine. 
Créez-moi un programme pour gagner du muscle."
```

**Pattern 2: Nutrition**
```
"Je suis lactose-intolérant et végétarien. 
Comment obtenir 150g de protéine par jour?"
```

**Pattern 3: Injury Recovery**
```
"J'ai mal à l'épaule depuis 2 semaines. 
Quels exercices puis-je faire sans aggraver?"
```

**Pattern 4: Performance**
```
"Mon 5km est 35 minutes. 
Comment l'améliorer à 28 minutes en 12 semaines?"
```

---

## Technical Details

### API Specifications

**Groq API Configuration:**
- **Model:** OpenAI GPT-OSS-20B
- **Temperature:** 0.7 (balanced between creative and factual)
- **Max Tokens:** 1024 (detailed responses)
- **Response Time:** Usually < 3 seconds

### Supported Languages
- **Input:** French (Français)
- **Output:** French (Français)

### Data Privacy
- ✅ Your questions are NOT saved
- ✅ Responses are NOT stored permanently
- ✅ Only current session data in memory
- ✅ No personal data tracking

---

## Troubleshooting

### "Erreur lors de la recherche"
**Problem:** API connection failed

**Solutions:**
1. Check internet connection
2. Verify Groq API is online
3. Wait 5 seconds and try again
4. Restart the app

### "Aucun plat sélectionné"
**Problem:** Button is disabled

**Solution:** Select at least one dish before calculating

### "Bouton Obtenir une réponse grisé"
**Problem:** Can't ask question

**Solutions:**
1. Type at least 5 characters
2. Check internet connection
3. Verify API is running

### Loading Never Completes
**Problem:** Spinner keeps spinning

**Solutions:**
1. Wait up to 10 seconds (normal for complex questions)
2. Check internet connection
3. Try again
4. Report to support if persists

---

## Best Practices

### For Calorie Calculator
1. ✅ Select realistic portion sizes (use descriptions as guide)
2. ✅ Round numbers if unsure of weight
3. ✅ Cross-reference with other nutritionists for accuracy
4. ✅ Remember: AI estimates, consult professional if critical

### For Ask Me
1. ✅ Ask realistic, actionable questions
2. ✅ Provide context (age, weight, experience level)
3. ✅ Don't rely solely for medical advice
4. ✅ Consult doctor for health conditions
5. ✅ Combine with professional coaching

---

## Feedback & Suggestions

If you have suggestions:
- Cuisines not covered? Suggest additions
- Questions not answered well? Rephrase and try again
- UI too cluttered? Let us know
- Want additional features? Send feedback

---

**Last Updated:** 2024  
**Status:** Production Ready  
**Support:** Available in app
