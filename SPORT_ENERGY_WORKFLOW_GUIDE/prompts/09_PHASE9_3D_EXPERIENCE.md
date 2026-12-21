# PROMPT — PHASE 9 : EXPÉRIENCE 3D RÉELLE

Précondition : design/technique approuvés, modèle 3D avec droits vérifiés.

Lis `SPORT_ENERGY_VISUAL_TRANSFORMATION.md`. Compare les options compatibles avec le SDK existant : `model_viewer_plus`, `flutter_3d_controller`, `interactive_3d`, `flutter_scene`, ou viewer Three.js WebView si les options natives ne satisfont pas le POC. Vérifie versions, maintenance, plateformes et licences avant toute installation.

Asset anatomique :
- modèle humain musculaire sous licence explicite pour l'usage de l'application ;
- muscles sélectionnables en meshes/nodes distincts ;
- Blender : https://www.blender.org/
- Khronos glTF Validator : https://github.khronos.org/glTF-Validator/
- glTF Transform : https://gltf-transform.dev/

Commence par un POC isolé : chargement, rotation, zoom, reset, sélection d'un muscle, highlight, mapping vers exercices existants, fallback et disposal. Budget indicatif du brief : GLB inférieur à 3 Mo, textures max 1024 px, à confirmer selon qualité réelle.

Ne déclare pas une anatomie interactive si le modèle est un seul mesh non sélectionnable. Présente la comparaison technique avant intégration dans l'application. Arrête-toi.
