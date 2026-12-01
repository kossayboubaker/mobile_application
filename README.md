# Sport Energy

Application Flutter de coaching sportif. SDK ^3.9.2.

## Rôles
- **Athlète** : dashboard, séances, IMC, nutrition, IA
- **Coach** : programmes, équipe, assignation
- **Nutritionniste** : repas, suivi athlètes
- **Administrateur** : gestion utilisateurs, rôles, audit

## Lancement rapide

```bash
flutter pub get
flutter run --dart-define=GROQ_API_KEY=votre_clé --dart-define=JWT_SECRET=votre_secret
```

Copier `.env.example` en `.env` et remplir les valeurs.

## Tests

```bash
flutter test
flutter analyze
```

## Architecture
- `lib/pages/` — UI par rôle
- `lib/services/` — accès base de données et API
- `lib/providers/` — état global (Provider)
- `lib/models/` — modèles de données
- `lib/data/` — données statiques (exercices, plats)
- `test/` — tests unitaires

## Déploiement
Voir `PHASE1_REPORT.md` pour les corrections de sécurité et `.env.example` pour la configuration.
