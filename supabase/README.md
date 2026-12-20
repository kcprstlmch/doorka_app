# Supabase

Aktualne pliki SQL sa w `docs/sql/`.

Do zwyklych zmian Supabase uzywaj `docs/sql/migrations/`.
Skrypty awaryjne, ktore moga usuwac dane, sa w `docs/sql/destructive/`.

Ten folder zostaje jako techniczny drogowskaz, zeby nie tworzyc rownoleglego miejsca na SQL.

## Edge Functions

Funkcja `functions/admin-create-user` tworzy konto agenta z potwierdzonym e-mailem.
Jest wywolywana z panelu `Konto -> Admin` i wymaga zalogowanego admina.

Do wdrozenia:

```sh
supabase functions deploy admin-create-user
```

Funkcja musi miec dostep do sekretow Supabase:

- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`
- `SUPABASE_SERVICE_ROLE_KEY`

Klucza `SUPABASE_SERVICE_ROLE_KEY` nie wolno dodawac do aplikacji Flutter.
