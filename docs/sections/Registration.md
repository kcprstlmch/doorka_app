# Utworzenie i aktywacja konta

Ustalenia z 2026-11-16.

## Wymagania

Do utworzenia konta wymagamy tylko:

1. Adresu e-mail uzytkownika.
2. Hasla uzytkownika.
3. Potwierdzenia adresu e-mail przez klikniecie linku aktywacyjnego wyslanego na ten adres.

Nie wymagamy na tym etapie imienia, nazwiska, telefonu, nazwy firmy,
zespolu, roli ani preferencji pracy. Onboarding jest osobnym procesem.

## Przebieg

- Uzytkownik podaje e-mail i haslo, a aplikacja rozpoczyna rejestracje przez Supabase Auth.
- Uzytkownik otrzymuje wiadomosc z linkiem aktywacyjnym.
- Do czasu potwierdzenia adresu konto nie daje dostepu do chronionych danych aplikacji.
- Klikniecie prawidlowego linku potwierdza adres e-mail i pozwala kontynuowac korzystanie z konta.
- Haslo obsluguje Supabase Auth; nie zapisujemy go w dokumentacji ani tabelach danych aplikacji.

## Stan sprawdzony w kodzie

Formularz w `lib/features/auth/auth.dart` wywoluje `signUp` z e-mailem,
haslem i adresem powrotu do aplikacji mobilnej, a potem pokazuje komunikat
o linku aktywacyjnym. Obecny formularz ma tez pole powtorzenia hasla;
nie jest to dodatkowa informacja o uzytkowniku.

Samo istnienie formularza nie potwierdza konfiguracji serwera.
Przed potwierdzeniem dzialania calego procesu trzeba zweryfikowac na
docelowym projekcie Supabase: wymaganie potwierdzenia e-maila,
dostarczenie wiadomosci oraz poprawne otwarcie linku aktywacyjnego.
Nie przeprowadzono jeszcze testowej rejestracji nowego konta w ramach tego ustalenia.
