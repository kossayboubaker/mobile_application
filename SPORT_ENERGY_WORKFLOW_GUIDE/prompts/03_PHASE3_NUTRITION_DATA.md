# PROMPT — PHASE 3 : FEATURE NUTRITION ET DONNÉES ALIMENTAIRES

Précondition : datasets Phase 2 approuvés.

Développe uniquement la feature de données nutritionnelles, en préservant le calculateur existant :
1. inspecter modèles, tables, services et écran actuels ;
2. concevoir un schéma unifié avec identifiants source, nutriments, unités, portions, provenance et version ;
3. importer CIQUAL/USDA/OFF selon licences et périmètre réellement acquis ;
4. normaliser unités et synonymes, gérer doublons et valeurs absentes sans inventer ;
5. calculer les nutriments par portion à partir des valeurs sourcées et quantités ;
6. garder calcul déterministe pour les aliments connus, et séparer clairement estimation IA ;
7. préparer la structure des recettes locales mais ne pas créer de valeurs nutritionnelles non vérifiées ;
8. ajouter tests sur conversions, portions, arrondis, aliments incomplets et cas limites ;
9. ajouter provenance visible et date/version des données.

Ne développe pas encore l'analyse photo, le scan code-barres si non prévu par le périmètre validé, ni le RAG. Ne change pas d'autres écrans. Rapporte couverture des aliments, données manquantes et limites. Arrête-toi.
