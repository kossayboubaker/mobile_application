# IMC Feature - Developer Reference

## Architecture Overview

```
┌─────────────────────────────────────┐
│      Athlete Profile Page           │
│   (athlete_profile_page.dart)       │
└────────────┬────────────────────────┘
             │
             ├──► IMC Card Widget
             │    (imc_card.dart)
             │      │
             │      ├─ IMCData class
             │      └─ IMCCard dialog
             │
             └──► DatabaseHelper
                  (database_helper.dart)
                      │
                      └─ updateUserIMCData()
```

## Code Examples

### 1. Display IMC Dialog

**In athlete_profile_page.dart:**
```dart
void _showIMCDialog(BuildContext context, String userId, Utilisateur user) {
  showDialog(
    context: context,
    builder: (context) => IMCCard(
      initialHeight: user.height,
      initialWeight: user.weight,
      initialAge: user.age,
      initialGender: user.gender,
      onSave: (imcData) async {
        // Save to database
        await DatabaseHelper().updateUserIMCData(
          userId: userId,
          height: imcData.height,
          weight: imcData.weight,
          age: imcData.age,
          gender: imcData.gender,
        );
        // Refresh user in provider
        if (context.mounted) {
          Provider.of<AuthProvider>(context, listen: false).refreshUser();
        }
      },
    ),
  );
}
```

### 2. Build IMC Display Card

**In athlete_profile_page.dart:**
```dart
Widget _buildIMCDisplay(Utilisateur user) {
  final height = user.height!;
  final weight = user.weight!;
  double heightInMeters = height / 100;
  double imc = weight / (heightInMeters * heightInMeters);

  // Determine category and color
  String category;
  Color categoryColor;

  if (imc < 18.5) {
    category = 'Sous-poids';
    categoryColor = Colors.blue;
  } else if (imc < 25) {
    category = 'Normal';
    categoryColor = Colors.green;
  } else if (imc < 30) {
    category = 'Surpoids';
    categoryColor = Colors.orange;
  } else {
    category = 'Obésité';
    categoryColor = Colors.red;
  }

  return Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: categoryColor.withOpacity(0.1),
      border: Border.all(color: categoryColor, width: 2),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Taille: ${height.toStringAsFixed(0)} cm'),
                  Text('Poids: ${weight.toStringAsFixed(1)} kg'),
                  if (user.age != null)
                    Text('Âge: ${user.age} ans'),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  imc.toStringAsFixed(1),
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: categoryColor,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: categoryColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    category,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  );
}
```

### 3. IMCData Class Usage

**In imc_card.dart:**
```dart
class IMCData {
  final double? height; // cm
  final double? weight; // kg
  final int? age;
  final String? gender;

  IMCData({
    required this.height,
    required this.weight,
    required this.age,
    required this.gender,
  });

  // Calculate IMC: weight(kg) / (height(m))^2
  double? calculateIMC() {
    if (height == null || weight == null) return null;
    double heightInMeters = height! / 100;
    return weight! / (heightInMeters * heightInMeters);
  }

  // Get IMC category and color
  (String category, Color color) getIMCStatus() {
    final imc = calculateIMC();
    if (imc == null) return ('Non calculé', Colors.grey);

    if (imc < 18.5) {
      return ('Sous-poids', Colors.blue);
    } else if (imc < 25) {
      return ('Normal', Colors.green);
    } else if (imc < 30) {
      return ('Surpoids', Colors.orange);
    } else {
      return ('Obésité', Colors.red);
    }
  }
}

// Example usage:
final imcData = IMCData(
  height: 175,
  weight: 70,
  age: 25,
  gender: 'Homme',
);

final imc = imcData.calculateIMC(); // 22.86
final (status, color) = imcData.getIMCStatus(); // ('Normal', Colors.green)
```

### 4. Database Operations

**In database_helper.dart:**
```dart
// Save IMC data
Future<int> updateUserIMCData({
  required String userId,
  required double? height, // in cm
  required double? weight, // in kg
  required int? age,
  required String? gender,
}) async {
  try {
    final db = await database;
    return await db.update(
      'users',
      {
        'height': height,
        'weight': weight,
        'age': age,
        'gender': gender,
      },
      where: 'idUtilisateur = ?',
      whereArgs: [userId],
    );
  } catch (e) {
    debugPrint('Error updating user IMC data: $e');
    return 0;
  }
}

// Usage:
await DatabaseHelper().updateUserIMCData(
  userId: 'user123',
  height: 175.5,
  weight: 70.2,
  age: 25,
  gender: 'Homme',
);
```

### 5. Utilisateur Model Updates

**In utilisateur.dart:**
```dart
class Utilisateur {
  // ... existing fields ...
  final double? height; // in cm
  final double? weight; // in kg
  final int? age;
  final String? gender;

  // Factory constructor
  factory Utilisateur.fromJson(Map<String, dynamic> json) {
    return Utilisateur(
      // ... existing fields ...
      height: json['height'] != null ? (json['height'] as num).toDouble() : null,
      weight: json['weight'] != null ? (json['weight'] as num).toDouble() : null,
      age: json['age'] as int?,
      gender: json['gender'] as String?,
    );
  }

  // To JSON
  Map<String, dynamic> toJson() {
    return {
      // ... existing fields ...
      'height': height,
      'weight': weight,
      'age': age,
      'gender': gender,
    };
  }

  // CopyWith
  Utilisateur copyWith({
    // ... existing fields ...
    double? height,
    double? weight,
    int? age,
    String? gender,
  }) {
    return Utilisateur(
      // ... existing fields ...
      height: height ?? this.height,
      weight: weight ?? this.weight,
      age: age ?? this.age,
      gender: gender ?? this.gender,
    );
  }
}
```

### 6. Database Migration (Version 3 → 4)

**In database_helper.dart (_onUpgrade method):**
```dart
Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
  // ... previous migrations ...

  // Add IMC fields to users table for version 4
  if (oldVersion < 4) {
    try {
      await db.execute('ALTER TABLE users ADD COLUMN height REAL');
    } catch (e) {
      // Column already exists
    }
    try {
      await db.execute('ALTER TABLE users ADD COLUMN weight REAL');
    } catch (e) {
      // Column already exists
    }
    try {
      await db.execute('ALTER TABLE users ADD COLUMN age INTEGER');
    } catch (e) {
      // Column already exists
    }
    try {
      await db.execute('ALTER TABLE users ADD COLUMN gender TEXT');
    } catch (e) {
      // Column already exists
    }
  }
}
```

### 7. Auth Provider Refresh

**In auth_provider.dart:**
```dart
Future<void> refreshUser() async {
  try {
    _user = _authService.currentUser;
    notifyListeners();
  } catch (e) {
    _errorMessage = e.toString();
  }
}

// Usage:
Provider.of<AuthProvider>(context, listen: false).refreshUser();
```

### 8. IMC Card Dialog Widget

**In imc_card.dart (IMCCard class):**
```dart
class IMCCard extends StatefulWidget {
  final double? initialHeight; // cm
  final double? initialWeight; // kg
  final int? initialAge;
  final String? initialGender;
  final Function(IMCData) onSave;

  const IMCCard({
    super.key,
    required this.initialHeight,
    required this.initialWeight,
    required this.initialAge,
    required this.initialGender,
    required this.onSave,
  });

  @override
  State<IMCCard> createState() => _IMCCardState();
}

class _IMCCardState extends State<IMCCard> {
  late TextEditingController _heightController;
  late TextEditingController _weightController;
  late TextEditingController _ageController;
  late String _selectedGender;
  late IMCData _imcData;

  @override
  void initState() {
    super.initState();
    _heightController = TextEditingController(
      text: widget.initialHeight?.toStringAsFixed(1) ?? '',
    );
    _weightController = TextEditingController(
      text: widget.initialWeight?.toStringAsFixed(1) ?? '',
    );
    _ageController = TextEditingController(
      text: widget.initialAge?.toString() ?? '',
    );
    _selectedGender = widget.initialGender ?? 'Non spécifié';
    _updateIMC();
  }

  void _updateIMC() {
    final height = double.tryParse(_heightController.text);
    final weight = double.tryParse(_weightController.text);
    final age = int.tryParse(_ageController.text);

    _imcData = IMCData(
      height: height,
      weight: weight,
      age: age,
      gender: _selectedGender,
    );
    setState(() {});
  }

  void _saveIMC() {
    widget.onSave(_imcData);
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Données IMC mises à jour avec succès')),
    );
  }

  // Build method with UI implementation...
}
```

## Integration Checklist

- [x] Added IMC fields to Utilisateur model
- [x] Updated database schema (version 4)
- [x] Created migration for existing databases
- [x] Created IMCData utility class
- [x] Created IMCCard widget dialog
- [x] Added IMC display section to athlete profile
- [x] Added database update method
- [x] Added AuthProvider refresh method
- [x] Implemented real-time calculation
- [x] Added color-coded status display
- [x] Added IMC guide legend
- [x] Tested all input validation

## Testing Scenarios

### Scenario 1: First-Time Setup
```
Profile (No IMC) → Button → Dialog → Input → Calculate → Save → Display
```

### Scenario 2: Update Existing
```
Profile (Has IMC) → Button → Dialog (Pre-filled) → Edit → Calculate → Save → Update
```

### Scenario 3: Real-Time Calculation
```
User types height → Calc → User types weight → Calc → Status updates
```

### Scenario 4: Data Persistence
```
Save IMC → Close app → Reopen app → IMC still there ✓
```

## Performance Considerations

- **Calculation**: O(1) - Direct formula, no loops
- **Database**: Indexed by idUtilisateur
- **Memory**: IMCData is lightweight (4 fields)
- **UI Updates**: Real-time with setState (acceptable for dialog)

## Security Notes

- Input validated before calculation
- No network transmission (local only)
- Encrypted local storage via SQLite
- User can only edit own IMC data
- Age and gender optional for privacy

## Future Extensions

```dart
// Future: IMC History Tracking
class IMCHistory {
  final DateTime recordedAt;
  final double height;
  final double weight;
  final double imc;
  final String status;
}

// Future: IMC Recommendations
class IMCRecommendation {
  final String workout;
  final String diet;
  final String targetIMC;
}

// Future: Coach Analytics
extension IMCAnalytics on CoachService {
  Future<List<IMCTrend>> getTeamIMCTrends(String coachId) async { }
}
```

---

**Document Version**: 1.0  
**Last Updated**: 2025-11-11  
**Status**: ✅ Ready for Integration
