# SPORT ENERGY — Contenu du catalogue

Deux documents coexistent dans `book_catalogue/` :

| Fichier | Rôle | Public |
| --- | --- | --- |
| `SPORT_ENERGY_Catalogue_Concept.pdf` | Document historique « concept de marque & guide de contenu » (8 pages, préservé tel quel) | Interne / conception |
| `SPORT_ENERGY_Catalogue_2026.pdf` | **Catalogue officiel** généré, sans aucune mention technique | Utilisateurs |

## 1. Générateur

- Script : `scripts/build_catalogue_pdf.py` (ReportLab, A4 portrait, 8 pages).
- Palette : charbon `#111820`, gris acier `#26323B`, blanc cassé `#F3F5F6`,
  vert électrique `#D9FF3F`.
- Polices : `SpaceGrotesk` (titres) et `PlusJakartaSans` (textes), celles de
  l'application.
- Régénération : `python3 scripts/build_catalogue_pdf.py`
  (nécessite `reportlab`, dépendance d'outillage non embarquée dans l'app).
- **Aucune photo tierce** n'est embarquée (les médias `fitness_gym_works`
  n'ont pas de licence documentée, cf. `docs/media/IMAGE_SOURCES_AND_LICENSES.md`) :
  le catalogue repose sur une mise en page graphique et typographique.

## 2. Structure (8 pages)

1. **Couverture** — marque, signature « Train smarter. Get stronger. », édition 2026.
2. **Sommaire** — les 6 sections.
3. **01 — Notre univers** : promesse, signature, personnalité, compagnon de progression.
4. **02 — Équipements** : Cardio, Musculation guidée, Poids libres, Functional training.
5. **03 — Exercices & anatomie** : structure de fiche, démonstration animée, filtres, 12 catégories musculaires.
6. **04 — Programmes & progression** : objectifs, niveaux, fiche programme, personnalisation, sécurité.
7. **05 — Bibliothèque vidéo & conseils** : vidéothèque, nutrition & récupération, communauté.
8. **06 — Direction artistique** : palette (nuancier), typographie, style, format.

## 3. Règles éditoriales respectées

- **Aucune mention technique de développement** (nom de framework, d'API ou de
  stockage) dans le catalogue utilisateur — vérifié par extraction de texte.
- **Aucune recommandation médicale** personnalisée ; rappels de sécurité génériques.
- **Aucune photo/logo tiers** réutilisé sans licence.
- Ton encourageant, sans promesse irréaliste.

## 4. Présentation dans l'application

Le catalogue est exposé côté Flutter via un écran dédié :
`lib/pages/catalogue/catalogue_page.dart` (route `AppRoutes.catalogue` = `/catalogue`,
accessible depuis les « Actions rapides » de l'accueil).

L'écran propose :

- une présentation native des sections (couverture, sommaire 01→06, aperçu),
  construite avec les composants existants (`SportEnergyCard`, `SectionHeader`,
  `StatusBadge`, `GradientActionButton`) et la palette `#111820 / #26323B /
  #F3F5F6 / #D9FF3F` ;
- une **lecture intégrée du PDF réel** : les 8 pages du PDF sont rendues en
  images (`assets/catalogue/pages/page-1.png` … `page-8.png`, générées par
  `pdftoppm -r 150`) et affichées dans un lecteur `PageView` + `InteractiveViewer`
  (défilement, zoom, compteur de pages) ;
- un **partage / export du PDF original** (`SharePlus`) à partir de
  `book_catalogue/SPORT_ENERGY_Catalogue_2026.pdf` déclaré dans les assets.

Aucune dépendance supplémentaire n'a été introduite : le lecteur s'appuie sur
les pages rendues, ce qui évite d'ajouter un moteur PDF natif et garantit que
le document réellement consulté est bien le fichier `SPORT_ENERGY_Catalogue_2026.pdf`.

### Régénérer les pages rendues

```
python3 scripts/build_catalogue_pdf.py
pdftoppm -png -r 150 book_catalogue/SPORT_ENERGY_Catalogue_2026.pdf assets/catalogue/pages/page
```

(Si la pagination change, mettre à jour la liste `CataloguePage.cataloguePages`.)
