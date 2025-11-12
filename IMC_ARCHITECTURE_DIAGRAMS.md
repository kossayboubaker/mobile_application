# IMC Feature - Architecture & Flow Diagrams

## 1. Complete Architecture Diagram

```
┌────────────────────────────────────────────────────────────────┐
│                     SPORT ENERGY APP                           │
├────────────────────────────────────────────────────────────────┤
│                                                                │
│  ┌──────────────────────────────────────────────────────┐    │
│  │           Athlete Profile Page                       │    │
│  │       (athlete_profile_page.dart)                    │    │
│  │                                                      │    │
│  │  ┌────────────────────────────────────────────────┐ │    │
│  │  │  Profile Header Section                       │ │    │
│  │  │  (Name, Email, Avatar)                        │ │    │
│  │  └────────────────────────────────────────────────┘ │    │
│  │                                                      │    │
│  │  ┌────────────────────────────────────────────────┐ │    │
│  │  │  IMC Section (NEW)                            │ │    │
│  │  │  ┌──────────────────────────────────────────┐ │ │    │
│  │  │  │ Mon IMC                           Éditer│ │ │    │
│  │  │  ├──────────────────────────────────────────┤ │ │    │
│  │  │  │ Taille: 175 cm                    IMC   │ │ │    │
│  │  │  │ Poids: 70 kg                      22.9  │ │ │    │
│  │  │  │ Âge: 25 ans                    [Normal] │ │ │    │
│  │  │  │                                  [🟢]   │ │ │    │
│  │  │  └──────────────────────────────────────────┘ │ │    │
│  │  │  [Mettre à jour IMC] ← Opens Dialog           │ │    │
│  │  └────────────────────────────────────────────────┘ │    │
│  │                                                      │    │
│  └──────────────────────────────────────────────────────┘    │
│                           ↓                                   │
│        User clicks "Mettre à jour IMC"                       │
│                           ↓                                   │
│  ┌──────────────────────────────────────────────────────┐    │
│  │         IMC Card Dialog Widget                       │    │
│  │         (imc_card.dart)                             │    │
│  │                                                      │    │
│  │  ┌────────────────────────────────────────────────┐ │    │
│  │  │ Mon IMC (Indice de Masse Corporelle)      [X]│ │    │
│  │  ├────────────────────────────────────────────────┤ │    │
│  │  │ [Taille (cm)]     [175            cm]        │ │    │
│  │  │ [Poids (kg)]      [70             kg]        │ │    │
│  │  │ [Âge (opt)]       [25             ans]       │ │    │
│  │  │ [Genre] ▼ [Homme/Femme/Non spécifié]       │ │    │
│  │  │                                              │ │    │
│  │  │ ┌──────────────────────────────────────────┐ │ │    │
│  │  │ │  Votre IMC:  22.9                        │ │ │    │
│  │  │ │  Statut:  [Normal] ✓ (Green)            │ │ │    │
│  │  │ │                                          │ │ │    │
│  │  │ │  Guide IMC:                              │ │ │    │
│  │  │ │  ■ < 18.5: Sous-poids (Blue)           │ │ │    │
│  │  │ │  ■ 18.5-25: Normal (Green)             │ │ │    │
│  │  │ │  ■ 25-30: Surpoids (Orange)            │ │ │    │
│  │  │ │  ■ > 30: Obésité (Red)                 │ │ │    │
│  │  │ └──────────────────────────────────────────┘ │ │    │
│  │  │                                              │ │    │
│  │  │           [Enregistrer]                      │ │    │
│  │  └────────────────────────────────────────────────┘ │    │
│  └──────────────────────────────────────────────────────┘    │
│                           ↓                                   │
│        User clicks "Enregistrer"                             │
│                           ↓                                   │
│  ┌──────────────────────────────────────────────────────┐    │
│  │  DatabaseHelper                                      │    │
│  │  (database_helper.dart)                             │    │
│  │                                                      │    │
│  │  updateUserIMCData(                                 │    │
│  │    userId, height, weight, age, gender             │    │
│  │  )                                                  │    │
│  │                           ↓                          │    │
│  │  SQLite Update Query                               │    │
│  │  UPDATE users SET height=?, weight=?,              │    │
│  │                  age=?, gender=?                   │    │
│  │  WHERE idUtilisateur=?                             │    │
│  │                           ↓                          │    │
│  │  Database Saved ✓                                  │    │
│  └──────────────────────────────────────────────────────┘    │
│                           ↓                                   │
│  ┌──────────────────────────────────────────────────────┐    │
│  │  AuthProvider.refreshUser()                         │    │
│  │  (auth_provider.dart)                              │    │
│  │                                                      │    │
│  │  Reload user data from database                    │    │
│  │  notifyListeners() → UI Rebuilds                   │    │
│  │                           ↓                          │    │
│  │  Profile Page Updates ✓                            │    │
│  └──────────────────────────────────────────────────────┘    │
│                           ↓                                   │
│  ┌──────────────────────────────────────────────────────┐    │
│  │  Back to Profile Page                               │    │
│  │  _buildIMCDisplay(user) renders updated data       │    │
│  │                                                      │    │
│  │  IMC Display now shows: 22.9 with status           │    │
│  └──────────────────────────────────────────────────────┘    │
│                                                                │
└────────────────────────────────────────────────────────────────┘
```

---

## 2. Data Flow Diagram

```
INPUT LAYER (User Input)
┌──────────────────┐
│ Height: 175 cm   │
│ Weight: 70 kg    │
│ Age: 25 years    │
│ Gender: Homme    │
└────────┬─────────┘
         │
         ▼
CALCULATION LAYER (IMCData)
┌──────────────────────────────────────┐
│ IMCData Class                        │
│ ├─ calculateIMC()                    │
│ │  └─ weight / (height/100)²         │
│ │     = 70 / (1.75)²                 │
│ │     = 22.86                        │
│ │                                    │
│ └─ getIMCStatus()                    │
│    └─ 18.5 ≤ 22.86 < 25            │
│       └─ "Normal" + Colors.green    │
└────────┬─────────────────────────────┘
         │
         ▼
DISPLAY LAYER (UI Update)
┌──────────────────────────────────┐
│ ┌────────────────────────────┐   │
│ │ IMC: 22.9                  │   │
│ │ Status: [Normal] 🟢        │   │
│ └────────────────────────────┘   │
└────────┬─────────────────────────┘
         │
         ▼
PERSISTENCE LAYER (Database)
┌──────────────────────────────────┐
│ SQLite users table               │
│ UPDATE with:                     │
│ ├─ height: 175                   │
│ ├─ weight: 70                    │
│ ├─ age: 25                       │
│ └─ gender: 'Homme'               │
└────────┬─────────────────────────┘
         │
         ▼
STATE MANAGEMENT (Provider)
┌──────────────────────────────────┐
│ AuthProvider.refreshUser()       │
│ ├─ Reload _user from DB          │
│ ├─ notifyListeners()             │
│ └─ UI Rebuilds                   │
└────────┬─────────────────────────┘
         │
         ▼
DISPLAY UPDATE (Final State)
┌──────────────────────────────────┐
│ Profile page shows updated IMC   │
│ Data persists across app restart │
└──────────────────────────────────┘
```

---

## 3. Class Dependency Diagram

```
                    Utilisateur Model
                    (utilisateur.dart)
                    ├─ height: double?
                    ├─ weight: double?
                    ├─ age: int?
                    └─ gender: String?
                           △
                           │
                           │ uses
                           │
                    ┌──────┴──────┐
                    │             │
          DatabaseHelper     IMCData
       (database_helper)     (imc_card)
       ├─ updateUserIMCData  ├─ calculateIMC()
       └─ SQL operations     └─ getIMCStatus()
             △                      △
             │                      │
             │ calls               │ used by
             │                     │
             │            IMCCard Widget
             │            (imc_card)
             │                 △
             │                 │
             └─────────────────┘ used by
                          │
                          │
              AthleteProfilePage
              (athlete_profile_page)
              ├─ _showIMCDialog()
              └─ _buildIMCDisplay()
                          △
                          │
                          │ notifies
                          │
                   AuthProvider
                   (auth_provider)
                   └─ refreshUser()
```

---

## 4. Database Schema Evolution

```
VERSION 3 (Before)
┌─────────────────────────────────────────┐
│ users                                   │
├─────────────────────────────────────────┤
│ idUtilisateur (PK)                      │
│ nom                                     │
│ prenom                                  │
│ email (UNIQUE)                          │
│ motDePasse                              │
│ role                                    │
│ createdAt                               │
│ isActive                                │
│ preferences                             │
│ profileImage                            │
│ bio                                     │
└─────────────────────────────────────────┘

                    ▼ MIGRATION ▼
                    (Version 3 → 4)

VERSION 4 (After)
┌─────────────────────────────────────────┐
│ users                                   │
├─────────────────────────────────────────┤
│ idUtilisateur (PK)                      │
│ nom                                     │
│ prenom                                  │
│ email (UNIQUE)                          │
│ motDePasse                              │
│ role                                    │
│ createdAt                               │
│ isActive                                │
│ preferences                             │
│ profileImage                            │
│ bio                                     │
│ height (NEW) REAL                       │
│ weight (NEW) REAL                       │
│ age (NEW) INTEGER                       │
│ gender (NEW) TEXT                       │
└─────────────────────────────────────────┘

Migration Code:
┌──────────────────────────────────────────────────────┐
│ if (oldVersion < 4) {                                │
│   ALTER TABLE users ADD COLUMN height REAL;          │
│   ALTER TABLE users ADD COLUMN weight REAL;          │
│   ALTER TABLE users ADD COLUMN age INTEGER;          │
│   ALTER TABLE users ADD COLUMN gender TEXT;          │
│ }                                                    │
└──────────────────────────────────────────────────────┘
(Safe: try-catch prevents errors if columns exist)
```

---

## 5. User Interaction Flow

```
START
  │
  ├─ Launch App
  │   └─ Login as Athlete
  │
  ├─ Navigate to Profile
  │   └─ Bottom Nav → Tab 3 (Profil)
  │
  ├─ View Profile Page
  │   │
  │   ├─ If user.height == null
  │   │  └─ Show placeholder: "Aucune donnée IMC"
  │   │
  │   └─ If user.height != null
  │      └─ Display IMC card with values
  │
  ├─ Click "Mettre à jour IMC"
  │   └─ Show IMCCard dialog
  │
  ├─ In Dialog:
  │   │
  │   ├─ Enter Height (cm)
  │   │  └─ onChanged → _updateIMC()
  │   │
  │   ├─ Enter Weight (kg)
  │   │  └─ onChanged → _updateIMC()
  │   │
  │   ├─ Enter Age (optional)
  │   │  └─ onChanged → _updateIMC()
  │   │
  │   ├─ Select Gender
  │   │  └─ onChanged → _updateIMC()
  │   │
  │   ├─ View Calculated IMC
  │   │  └─ Real-time display with status badge
  │   │
  │   └─ Click "Enregistrer"
  │      └─ Call onSave(imcData)
  │
  ├─ Save Process:
  │   │
  │   ├─ DatabaseHelper.updateUserIMCData()
  │   │  └─ Execute SQL UPDATE
  │   │     └─ Save to local database ✓
  │   │
  │   ├─ AuthProvider.refreshUser()
  │   │  └─ Reload user from DB
  │   │     └─ notifyListeners()
  │   │        └─ UI Rebuilds
  │   │
  │   └─ Close dialog
  │      └─ Return to Profile
  │
  ├─ Profile Page Updates
  │   └─ _buildIMCDisplay() renders new IMC
  │
  ├─ User sees IMC data persisted
  │   └─ Close and Reopen App
  │      └─ IMC still there ✓
  │
  └─ END

SUCCESS ✓
```

---

## 6. State Management Flow

```
USER UPDATES IMC
        │
        ▼
    IMCCard
    onSave(imcData)
        │
        ▼
DatabaseHelper
updateUserIMCData()
        │
        ▼
    SQLite DB
   UPDATE users
        │
        ▼
AuthProvider
refreshUser()
        │
        ├─ _user = _authService.currentUser
        │  (Reloads from DB)
        │
        ├─ notifyListeners()
        │
        └─ All consumers rebuild
           │
           └─ AthleteProfilePage
              │
              └─ _buildIMCDisplay()
                 │
                 └─ Display updated IMC
```

---

## 7. Error Handling Flow

```
User Input
    │
    ├─ Empty height → Try.parse() returns null
    │  │
    │  └─ calculateIMC() returns null
    │     └─ Dialog shows placeholder text
    │        └─ Save button disabled
    │
    ├─ Non-numeric input → Ignored
    │  │
    │  └─ TextField handles via TextInputType
    │
    ├─ Database error → catch block
    │  │
    │  └─ debugPrint logs error
    │     └─ Returns 0 (update fails)
    │        └─ User sees SnackBar notification
    │
    └─ Very extreme values (e.g., height=999)
       │
       └─ Still calculates (no validation range)
          └─ User sees realistic feedback
             └─ Can update manually if needed
```

---

## 8. Real-Time Calculation Visualization

```
User Types in Real-Time:

Height: 1 → No calc
         17 → No calc
         175 → Calculate!

Weight: 1 → No calc
        7 → No calc
        70 → Calculate!
            │
            ▼
        IMC = 70 / (1.75)²
            = 70 / 3.0625
            = 22.86
            │
            ▼
        Status = "Normal"
        Color = Colors.green
            │
            ▼
        UI Updates Instantly
        ✓ No lag
        ✓ No delay
        ✓ Smooth experience
```

---

## 9. Complete Integration Points

```
┌────────────────────────────────────────────────────────┐
│                    Application Layer                    │
├────────────────────────────────────────────────────────┤
│                                                        │
│  ┌────────────────────────────────────────────────┐   │
│  │        UI Layer (Flutter Widgets)              │   │
│  │                                                │   │
│  │  AthleteProfilePage                            │   │
│  │  ├─ IMC Display Section                        │   │
│  │  ├─ IMC Dialog (IMCCard)                       │   │
│  │  ├─ Input Fields                              │   │
│  │  └─ Real-time Display                         │   │
│  └────────────┬─────────────────────────────────┘   │
│               │                                      │
│  ┌────────────▼─────────────────────────────────┐   │
│  │     State Management (Provider)              │   │
│  │                                                │   │
│  │  AuthProvider                                 │   │
│  │  ├─ user (Utilisateur?)                       │   │
│  │  └─ refreshUser()                             │   │
│  └────────────┬─────────────────────────────────┘   │
│               │                                      │
│  ┌────────────▼─────────────────────────────────┐   │
│  │     Business Logic (Services)                │   │
│  │                                                │   │
│  │  DatabaseHelper                              │   │
│  │  ├─ updateUserIMCData()                       │   │
│  │  └─ SQL operations                           │   │
│  │                                                │   │
│  │  IMCData (Utility)                            │   │
│  │  ├─ calculateIMC()                            │   │
│  │  └─ getIMCStatus()                            │   │
│  └────────────┬─────────────────────────────────┘   │
│               │                                      │
│  ┌────────────▼─────────────────────────────────┐   │
│  │     Data Layer (Models & DB)                 │   │
│  │                                                │   │
│  │  Utilisateur Model                            │   │
│  │  ├─ height: double?                           │   │
│  │  ├─ weight: double?                           │   │
│  │  ├─ age: int?                                 │   │
│  │  └─ gender: String?                           │   │
│  │                                                │   │
│  │  SQLite Database (Version 4)                  │   │
│  │  └─ users table with IMC columns              │   │
│  └────────────────────────────────────────────┘   │
│                                                        │
└────────────────────────────────────────────────────────┘
```

---

**Version**: 1.0
**Status**: ✅ Complete Documentation
**Last Updated**: November 11, 2025
