# IMC (BMI) Feature Implementation Summary

## Overview
A comprehensive IMC (Body Mass Index) feature has been successfully implemented for athlete users in the Sport Energy mobile application.

## What Was Added

### 1. **Database Schema Updates** (`database_helper.dart`)
- Updated database version from 3 to 4
- Added 4 new columns to the `users` table:
  - `height` (REAL) - Height in centimeters
  - `weight` (REAL) - Weight in kilograms
  - `age` (INTEGER) - User age (optional)
  - `gender` (TEXT) - User gender (optional)
- Migration handles existing databases via ALTER TABLE statements

### 2. **Data Model Updates** (`utilisateur.dart`)
- Added IMC-related fields to the `Utilisateur` class:
  - `double? height` - Height in cm
  - `double? weight` - Weight in kg
  - `int? age` - Age (optional)
  - `String? gender` - Gender (optional)
- Updated `fromJson()`, `toJson()`, and `copyWith()` methods to handle new fields

### 3. **IMC Card Widget** (`widgets/imc_card.dart`)
A new reusable widget component featuring:
- **IMCData class** - Utility class for IMC calculations
  - Calculates IMC using formula: `weight(kg) / (height(m))²`
  - Determines IMC status (Underweight, Normal, Overweight, Obese)
  - Returns color-coded status
  
- **IMCCard dialog** - Professional UI for IMC input and display:
  - Height input field (in cm)
  - Weight input field (in kg)
  - Age input field (optional)
  - Gender dropdown (Homme, Femme, Non spécifié)
  - Real-time IMC calculation as user types
  - Color-coded status display with visual badge
  - IMC category guide legend
  - Save button to persist data

### 4. **Database Helper Methods** (`database_helper.dart`)
New method for persistence:
```dart
Future<int> updateUserIMCData({
  required String userId,
  required double? height,
  required double? weight,
  required int? age,
  required String? gender,
})
```

### 5. **Athlete Profile Page** (`pages/profile/athlete_profile_page.dart`)
Enhanced with IMC section featuring:
- **IMC Display Card** - Shows current IMC stats:
  - Height and weight display
  - Age (if provided)
  - IMC value with color coding
  - Status badge (Sous-poids, Normal, Surpoids, Obésité)
  - Fallback message if no data exists
  
- **Update Button** - Opens IMC dialog for editing
- **Display Logic** - Shows placeholder if no IMC data, otherwise displays full IMC card

### 6. **Auth Provider Enhancement** (`providers/auth_provider.dart`)
New method to refresh user data:
```dart
Future<void> refreshUser() async {
  _user = _authService.currentUser;
  notifyListeners();
}
```

## IMC Status Ranges (Color-Coded)

| IMC Range | Status | Color |
|-----------|--------|-------|
| < 18.5 | Sous-poids (Underweight) | 🔵 Blue |
| 18.5 - 25 | Normal | 🟢 Green |
| 25 - 30 | Surpoids (Overweight) | 🟠 Orange |
| > 30 | Obésité (Obese) | 🔴 Red |

## User Flows

### First-Time Setup
1. Athlete opens profile page
2. Sees "Mon IMC" section with placeholder text
3. Clicks "Mettre à jour IMC" button
4. IMC dialog opens with empty fields
5. Enters height, weight, age (optional), gender (optional)
6. Dialog shows real-time IMC calculation with status
7. Clicks "Enregistrer" to save
8. Returns to profile with IMC data displayed

### Updating IMC
1. Athlete views profile and sees current IMC
2. Clicks "Mettre à jour IMC" button
3. Dialog pre-fills with current values
4. Makes changes and clicks "Enregistrer"
5. Data persists to database
6. Profile updates automatically

## Features Implemented

✅ **Real-time Calculation** - IMC updates as user types
✅ **Instant Visual Feedback** - Color-coded status with badge
✅ **Data Persistence** - Saves to SQLite database
✅ **Professional UI** - Modern dialog with guide legend
✅ **Optional Fields** - Age and gender are optional
✅ **Input Validation** - Only saves with valid height and weight
✅ **Status Guide** - Built-in IMC category reference
✅ **Responsive Design** - Works on all screen sizes
✅ **French Labels** - All text in French for consistency

## Technical Stack

- **Framework**: Flutter + Dart
- **State Management**: Provider (with refreshUser method)
- **Database**: SQLite v4 with migration support
- **UI Components**: Material Design with custom theming

## Files Created/Modified

### Created:
- `lib/widgets/imc_card.dart` (167 lines)

### Modified:
- `lib/models/utilisateur.dart` - Added IMC fields
- `lib/services/database_helper.dart` - Version 4, new migration, update methods
- `lib/pages/profile/athlete_profile_page.dart` - IMC section UI and dialogs
- `lib/providers/auth_provider.dart` - refreshUser method

## How to Use in Code

### Show IMC Dialog
```dart
_showIMCDialog(context, user.idUtilisateur, user);
```

### Access IMC Data
```dart
if (user.height != null && user.weight != null) {
  double heightInMeters = user.height! / 100;
  double imc = user.weight! / (heightInMeters * heightInMeters);
  // Use IMC value
}
```

### IMC Data Class
```dart
final imcData = IMCData(
  height: 175,
  weight: 70,
  age: 25,
  gender: 'Homme',
);
final imc = imcData.calculateIMC(); // 22.86
final (status, color) = imcData.getIMCStatus(); // ('Normal', Colors.green)
```

## Next Steps (Optional)

1. **Coach Analytics** - Display athlete IMC trends in coach dashboard
2. **Notifications** - Alert athletes if IMC status changes
3. **Historical Data** - Track IMC changes over time with graphs
4. **Goals** - Allow athletes to set and track IMC targets
5. **Integration** - Link IMC to workout recommendations

## Testing Checklist

- [ ] Create athlete account and navigate to profile
- [ ] Click "Mettre à jour IMC" button
- [ ] Enter height, weight, age, gender
- [ ] Verify IMC calculation is correct
- [ ] Verify status label matches IMC range
- [ ] Verify color coding is correct
- [ ] Save and return to profile
- [ ] Verify data persists after app restart
- [ ] Update IMC with different values
- [ ] Verify updated values display correctly
- [ ] Test with minimal data (height + weight only)
- [ ] Test on different screen sizes
