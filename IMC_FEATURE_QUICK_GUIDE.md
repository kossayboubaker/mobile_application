# IMC Feature - Quick Start Guide

## 🎯 What's New

Athletes can now track their Body Mass Index (IMC/BMI) in the Sport Energy app with real-time calculations and color-coded health status indicators.

## 📱 User Interface

### Profile Page - IMC Section
```
┌─────────────────────────────────┐
│         Mon IMC                 │
├─────────────────────────────────┤
│ Taille: 175 cm                  │
│ Poids: 70 kg                    │
│ Âge: 25 ans                     │
│                                 │
│            IMC: 22.9            │
│           [Normal] ✓            │
│         (Green Badge)           │
├─────────────────────────────────┤
│  [Mettre à jour IMC]            │
└─────────────────────────────────┘
```

### IMC Dialog
```
┌──────────────────────────────────────┐
│ Mon IMC (Indice de Masse Corporelle) │
├──────────────────────────────────────┤
│ [Taille (cm)]     [Ex: 175      cm]  │
│ [Poids (kg)]      [Ex: 70       kg]  │
│ [Âge (optionnel)] [Ex: 25       ans] │
│ [Genre] ▼ [Homme/Femme/...]         │
│                                      │
│ ┌────────────────────────────────┐   │
│ │ Votre IMC:    22.9             │   │
│ │ Statut:  [Normal]  (Green)     │   │
│ │                                │   │
│ │ Guide IMC:                     │   │
│ │ ■ < 18.5: Sous-poids          │   │
│ │ ■ 18.5-25: Normal             │   │
│ │ ■ 25-30: Surpoids             │   │
│ │ ■ > 30: Obésité               │   │
│ └────────────────────────────────┘   │
│                                      │
│      [Enregistrer]                   │
└──────────────────────────────────────┘
```

## 🔄 How It Works

### 1. **First Time Setup**
```
Athlete Profile
    ↓
Sees "Mon IMC" placeholder
    ↓
Clicks "Mettre à jour IMC"
    ↓
IMC Dialog Opens
    ↓
Fills Height, Weight, Age, Gender
    ↓
Dialog calculates & shows result
    ↓
Clicks "Enregistrer"
    ↓
Data saved to database
    ↓
Profile updates with IMC display
```

### 2. **Real-Time Calculation**
As user types → IMC auto-calculates → Status updates → Color changes

### 3. **Update Existing**
Profile IMC Display → Click "Mettre à jour IMC" → Dialog pre-fills values → Edit & Save

## 📊 IMC Status Color Coding

| Status | Range | Color | Meaning |
|--------|-------|-------|---------|
| Sous-poids | < 18.5 | 🔵 Blue | Underweight |
| Normal | 18.5-25 | 🟢 Green | Healthy weight |
| Surpoids | 25-30 | 🟠 Orange | Overweight |
| Obésité | > 30 | 🔴 Red | Obese |

## 🔧 Technical Implementation

### Database
- New version: 4 (auto-migrates from v3)
- New columns: height, weight, age, gender
- Automatic schema migration for existing users

### Formula Used
$$IMC = \frac{\text{weight (kg)}}{(\text{height (m)})^2}$$

Example:
- Height: 175 cm = 1.75 m
- Weight: 70 kg
- IMC = 70 / (1.75 × 1.75) = **22.86** (Normal ✓)

### Files Modified
1. **database_helper.dart** - Database v4 + new methods
2. **utilisateur.dart** - Added IMC fields to model
3. **athlete_profile_page.dart** - IMC UI section
4. **auth_provider.dart** - User refresh method
5. **imc_card.dart** - NEW widget component

## 🚀 Key Features

✅ **Automatic Calculation** - Formula applied instantly as you type
✅ **Real-time Feedback** - See status update live
✅ **Color Indicators** - Visual health status at a glance
✅ **Data Persistence** - Saves to phone storage
✅ **Optional Fields** - Age & gender not required
✅ **Input Validation** - Only saves valid data
✅ **Guide Legend** - Built-in reference for IMC categories
✅ **Professional Design** - Modern Material Design UI
✅ **Fully French** - All labels and messages in French

## 💾 Data Storage

IMC data stored in SQLite database under `users` table:
- `height` - Stored in centimeters
- `weight` - Stored in kilograms  
- `age` - Stored as integer (optional)
- `gender` - Stored as text (optional)

Data persists even after app restarts.

## 🎨 Visual Examples

### IMC Display States

**No Data**
```
┌─────────────────────┐
│ Aucune donnée IMC   │
│ Cliquez sur "Éditer"│
│ pour ajouter...     │
└─────────────────────┘
```

**With Data - Normal Status**
```
┌──────────────────────┐
│ Taille: 175 cm   IMC │
│ Poids: 70 kg     22.9│
│ Âge: 25 ans    Normal│
│                 [🟢] │
└──────────────────────┘
```

**With Data - Overweight Status**
```
┌──────────────────────┐
│ Taille: 175 cm   IMC │
│ Poids: 90 kg     29.4│
│ Âge: 30 ans    Surpds│
│                 [🟠] │
└──────────────────────┘
```

## 🔐 Privacy & Security

- IMC data stored locally on device (no cloud)
- Only accessible by the athlete who owns it
- Coaches cannot see raw IMC values (future: optional sharing)
- Encrypted database storage (SQLite security)

## 📈 Future Enhancements (Optional)

- [ ] **History Graph** - Track IMC changes over time
- [ ] **Workout Integration** - Suggest workouts based on IMC
- [ ] **Coach Dashboard** - Coaches see athlete IMC trends
- [ ] **Goals & Alerts** - Set IMC targets with notifications
- [ ] **Export** - Download IMC history as PDF/CSV
- [ ] **Comparison** - See how you compare to others (anonymous)

## ❓ FAQ

**Q: Where do I find the IMC feature?**
A: Go to your Profile page (tab 3) → Look for "Mon IMC" section

**Q: Can I edit my IMC later?**
A: Yes! Click "Mettre à jour IMC" anytime to change values

**Q: What if I don't know my exact weight/height?**
A: The IMC dialog requires both values to calculate. Estimate if needed.

**Q: Is age/gender required?**
A: No, only height and weight are needed for IMC calculation

**Q: What if I update my height/weight while typing?**
A: The IMC recalculates instantly as you type

**Q: Where is my IMC data stored?**
A: Locally on your phone in the encrypted database

**Q: Can I delete my IMC data?**
A: Clear the fields and click "Enregistrer" to reset

---

**Version**: 1.0  
**Database Version**: 4  
**Status**: ✅ Production Ready
