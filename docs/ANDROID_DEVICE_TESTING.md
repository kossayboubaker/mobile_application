# SPORT ENERGY — ANDROID DEVICE TESTING

> Procédure de test sur appareil Android. Ce document distingue toujours
> **Cloud**, **émulateur** et **téléphone physique**, et n'affirme un résultat
> que s'il a été réellement observé.

Dernière mise à jour : 2026-12-26

## 1. Séparation Cloud / Local (règle)

- **TRAE Cloud ne peut PAS accéder au téléphone USB de l'utilisateur.** Constat
  du 2026-12-26 dans l'environnement Cloud : `adb`, le SDK Android, Flutter et
  Dart sont **absents**. Aucun test appareil n'est donc possible côté Cloud.
- Les commandes ci-dessous sont destinées au **PC local** de l'utilisateur
  (téléphone branché en USB, Débogage USB activé).

## 2. Préparation (machine locale)

Vérifier la chaîne d'outils :
```bash
flutter --version          # SDK Flutter
dart --version             # SDK Dart
java -version              # JDK 17
adb version                # Android Platform Tools
flutter doctor -v          # diagnostic complet
```

## 3. Détection de l'appareil

```bash
adb devices -l
```
Interpréter le 4e champ de statut :
| Statut | Signification | Action |
| --- | --- | --- |
| `device` | Autorisé et prêt | Continuer |
| `unauthorized` | Autorisation RSA non validée | **Valider la boîte de dialogue sur le téléphone** (ne jamais contourner) |
| `offline` | Connexion instable | Rebrancher le câble / `adb kill-server && adb start-server` |
| (absent) | Non détecté | Activer le Débogage USB, changer de câble/port |

Identification du modèle (facultatif) :
```bash
adb shell getprop ro.product.model
adb shell getprop ro.build.version.release
```

## 4. Exécution des tests (appareil connecté et autorisé)

```bash
flutter devices
flutter analyze
flutter test
flutter run -d <device-id> --debug
adb logcat -v time | grep -i flutter
```
- Installer sans lancer : `flutter install -d <device-id>`.
- **Ne jamais** désinstaller une autre application, réinitialiser l'appareil,
  ni désactiver une protection Android.

## 5. Checklist de tests physiques
Démarrage / splash · navigation (tabs par rôle) · inscription & connexion ·
profil & mesures (IMC) · séances (démarrage, résumé, RPE, douleur) · bibliothèque
d'exercices & médias · IA (Ask Me Gym, calculateur) · nutrition (journal, photo,
code-barres) · permissions (caméra, photo, réseau) · erreurs réseau (mode avion) ·
crashs / lenteurs / blocages / défauts d'affichage.

## 6. Résultats

| Cible | Date | Statut | Observation |
| --- | --- | --- | --- |
| Cloud | 2026-12-26 | **NON EXÉCUTÉ (bloqué)** | `adb`/Flutter/Dart absents de l'environnement Cloud |
| Émulateur | — | Non exécuté cette session | Aucun émulateur provisionné dans l'environnement Cloud |
| Téléphone physique | — | En attente | Action utilisateur (USB + débogage USB) sur sa machine locale |

> Les rapports de phases antérieurs (`docs/reports/*`) mentionnent une
> installation réussie sur émulateur Android 16 lors de certaines phases ; ces
> exécutions ont eu lieu sur la machine locale de l'utilisateur, pas dans ce Cloud.

## 7. Sécurité mobile
- Ne pas consulter les fichiers personnels (photos, contacts, messages).
- Ne pas réinitialiser l'appareil, ne pas désactiver de protection.
- Ne récupérer que les logs applicatifs strictement nécessaires.
