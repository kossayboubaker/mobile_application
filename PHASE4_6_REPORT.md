# Phase 4 & 6 Report — Sport Energy

## Statut
- flutter analyze: 0 erreur
- flutter test: 61 tests passés

## Fichiers créés
- lib/services/supabase_service.dart — Service Supabase singleton
- lib/services/session_sync_repository.dart — Synchronisation séances vers Supabase
- lib/services/ai_proxy_service.dart — Proxy IA via Edge Functions
- lib/services/payment_service.dart — Service paiement Konnect + Stripe [DEMO]
- lib/models/subscription.dart — Modèle d'abonnement Premium
- lib/providers/subscription_provider.dart — Provider état abonnement
- lib/pages/subscription_page.dart — Page abonnements Premium
- lib/pages/admin/admin_backend_status_page.dart — Monitoring backend admin
- lib/widgets/common/premium_guard.dart — Guard accès fonctionnalités Premium
- supabase/functions/ai-calories/index.ts — Edge Function calcul calories
- supabase/functions/ai-ask/index.ts — Edge Function questions fitness
- supabase/README.md — Instructions déploiement Supabase

## Fichiers modifiés
- pubspec.yaml — ajout supabase_flutter: ^2.8.4
- lib/main.dart — SupabaseService.initialize(), SubscriptionProvider, nouvelles routes
- lib/routes/app_routes.dart — routes adminBackendStatus et subscription
- lib/pages/ai/calories_calculator_page.dart — GroqService → AiProxyService
- lib/pages/ai/ask_me_gym_page.dart — GroqService → AiProxyService
- lib/pages/profile/profile_page.dart — bouton Premium et backend status
- lib/pages/profile/athlete_profile_page.dart — bouton Premium

## Tests ajoutés
- test/services/supabase_service_test.dart (3 tests)
- test/services/session_sync_test.dart (3 tests)
- test/services/ai_proxy_test.dart (1 test)
- test/models/subscription_test.dart (8 tests)

## Déploiement Supabase Edge Functions
```bash
supabase link --project-ref <project-ref>
supabase secrets set GROQ_API_KEY=gsk_...
supabase functions deploy ai-calories
supabase functions deploy ai-ask
```

## Intégration Konnect (production)
1. Créer un compte Konnect : https://konnect.network
2. Implémenter l'endpoint backend POST /api/payments/konnect/init
3. Configurer le webhook Konnect pointant vers votre backend
4. Le webhook vérifie la signature HMAC et met à jour Supabase

## Intégration Stripe (production)
1. Créer un compte Stripe : https://stripe.com
2. Implémenter l'endpoint backend POST /api/payments/stripe/create-checkout-session
3. Configurer le webhook Stripe (stripe listen)
4. Le webhook vérifie avec stripe.webhooks.constructEvent()

## Table Supabase requise
Voir supabase/README.md pour le DDL complet.

## Ce qui reste (Phase 8 — Should/Could)
- Intégration réelle Konnect + Stripe via backend dédié
- Notifications push (séances, défis)
- Rapport hebdomadaire IA automatique
- Export PDF/CSV avancé
- Mode coach vidéo feedback

## Décisions en attente
- Choisir le framework backend (Supabase Functions vs Node.js séparé)
- Définir la stratégie de déploiement (Supabase hosted vs self-hosted)
- Valider les tarifs avec l'équipe commerciale
