# Procesy użytkownika

Ten plik opisuje najważniejsze procesy pracy agenta w aplikacji.

## Założenia
Na teraz nie opisujemy osobno dnia leadowego i dnia sprzedażowego jako osobnych procesów, ponieważ ich finalny kształt nie jest jeszcze przesądzony.
Proces dodawania kontaktu będzie najprawdopodobniej dostępny głównie przez Przycisk Szybkiej Akcji.
Istniejąca aplikacja webowa w `/Users/kacstelmach/crm` jest używana jako techniczna referencja dla działających procesów, ale nowe procesy Fluttera muszą być zgodne z aktualną dokumentacją.

## Sekcje aplikacji
Aktualny glowny przeplyw aplikacji opiera sie na dwoch sekcjach:
- Kontakty / Zebrane leady
- Umowione spotkania

Rekord moze przechodzic:
- z `Kontakty` do `Umowione spotkania`,
- z `Umowione spotkania` do `Kontakty`,
- z `Umowione spotkania` do zapisanego wyniku `Spisana umowa`.

Szczegółowe procesy dla głównych sekcji znajdują się w:
- Dashboard: `docs/sections/Dashboard.md`
- Kontakty: `docs/sections/Contacts.md`
- Statystyka: `docs/sections/Statistics.md`
- Ustawienia: `docs/sections/Settings.md`

## Dzwonienie
Kliknięcie numeru telefonu ma korzystać z funkcji dzwonienia w telefonie.
Aplikacja nie pokazuje po zakończeniu połączenia pytania o zmianę statusu ani notatkę.

## Mapy
Przy adresie klienta albo kontaktu aplikacja ma mieć przycisk otwarcia zewnętrznej mapy.
Agent może dzięki temu uruchomić nawigację bez ręcznego wpisywania adresu.

## Szczegóły kontaktu
Kliknięcie kafelka otwiera szczegóły kontaktu.
Edycja danych jest dostępna na ekranie szczegółów.
Kafelków kontaktów nie przesuwa się i nie zaznacza długim przytrzymaniem.

## Raport kontaktu OZE — ustalony proces do wdrożenia
Raport jest osobną częścią szczegółowych informacji każdego kontaktu z branży OZE.
Planowany dostęp: szczegóły kontaktu → tekstowy przycisk `Raport` pod `Produktem` → osobne okno raportu.
Dane raportu są widoczne dopiero po naciśnięciu `Raport`.
Pierwszy zakres obejmuje wyłącznie PV: moc w `kWp`, datę montażu, produkcję w `kWh` dla wybranego roku `2020–2026`, wynik procentowy, całkowitą produkcję oraz wybór `wschód/zachód`, `południe`, `grunt`.
Agent będzie wpisywał dane ręcznie; nie musi uzupełniać wszystkich lat.
Wynik: `produkcja roczna / (moc instalacji × 1000) × 100%`.
Docelowa akcja `Dodaj raport` w menu kafelka jest przewidziana na później.
Szczegółowy zakres i kolejność etapów opisuje `docs/sections/Contacts.md`.
Na teraz zapisujemy wyłącznie ustalenia w dokumentacji, bez zmian interfejsu i bazy danych.

## Usunięcie konta
Agent może sam usunąć konto po potwierdzeniu przez e-mail.
Z perspektywy aplikacji konto znika od razu.
Technicznie konto może mieć 30 dni karencji w bazie danych, ale agent nie powinien widzieć tej informacji w aplikacji.

## Reset hasła
Na ekranie logowania ma być opcja Nie pamiętasz hasła?.
Reset hasła dotyczy kont zakładanych przez e-mail i hasło.
Agent wpisuje swój e-mail, a system wysyła wiadomość z resetem hasła.

## Rejestracja
Agent może samodzielnie utworzyć konto w aplikacji.
Na teraz do rejestracji konta wymagane są tylko e-mail i hasło.
Nie wymagamy imienia, nazwiska, telefonu ani innych danych profilu na etapie rejestracji.
Po założeniu konta aplikacja pokazuje informację, że na adres e-mail został wysłany link aktywacyjny.
Agent kończy rejestrację przez wejście w link aktywacyjny z wiadomości e-mail.
