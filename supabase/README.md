# Supabase — Sport Energy

## Prérequis
- Supabase CLI : `npm install -g supabase`
- Compte Supabase : https://supabase.com

## Déploiement des Edge Functions

```bash
# Lier le projet
supabase link --project-ref <votre-project-ref>

# Configurer la clé Groq dans Supabase
supabase secrets set GROQ_API_KEY=gsk_...

# Déployer les fonctions
supabase functions deploy ai-calories
supabase functions deploy ai-ask
```

## Variables Flutter (--dart-define)
```
SUPABASE_URL=https://xxxx.supabase.co
SUPABASE_ANON_KEY=your_anon_key
```

## Table Supabase requise
```sql
CREATE TABLE completed_sessions (
  id TEXT PRIMARY KEY,
  athlete_id TEXT NOT NULL,
  workout_id TEXT NOT NULL,
  workout_name TEXT,
  completed_at TIMESTAMPTZ NOT NULL,
  duration_minutes INTEGER,
  rpe INTEGER CHECK (rpe BETWEEN 1 AND 10),
  estimated_calories INTEGER DEFAULT 0,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

ALTER TABLE completed_sessions ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users see own sessions" ON completed_sessions
  FOR ALL USING (auth.uid()::text = athlete_id);
```
