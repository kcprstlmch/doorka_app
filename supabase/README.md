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

## Zabezpieczenie kont administratorów

Wersja robocza funkcji admin-create-user wymaga zweryfikowanego e-maila, sesji AAL2 oraz identyfikatora UUID konta wpisanego w DOORKA_ADMIN_IDS (lista oddzielona przecinkami) lub uprawnienia doorka_admin=true w zarządzanym przez serwer app_metadata. Pola profilu i user_metadata nie przyznają dostępu.

Przed wdrożeniem sprawdź na środowisku testowym uprawnienie serwerowe, konfigurację TOTP i procedurę odzyskania konta. Ustaw uprawnienie dla właściwego konta i sparuj je z aplikacją uwierzytelniającą w „Weryfikacja dwuetapowa”. Zweryfikuj logowanie i odmowę dostępu do funkcji przy AAL1. Nie zapisuj kodu QR ani sekretu w logach. Oddzielna propozycja SQL w backend/safety chroni rolę profilu także dla starszych wersji aplikacji. Żadne z tych wdrożeń nie następuje przy zwykłym uruchomieniu Fluttera.
