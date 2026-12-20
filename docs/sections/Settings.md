# Ustawienia

Ten plik jest źródłem prawdy dla organizacji ekranu Konto / Ustawienia / Preferencje w aplikacji.

## Zasada główna
Ustawienia są otwierane z avatara albo inicjałów agenta w prawym górnym rogu topbara.
Panel ustawień wysuwa się z prawej strony i przykrywa cały ekran aplikacji.
W panelu ustawień na górze po prawej stronie jest przycisk `X`, który zamyka ustawienia.

Ekran główny ustawień pokazuje profil agenta oraz krótką listę kategorii.
Po kliknięciu kategorii użytkownik przechodzi do osobnego ekranu szczegółów tej kategorii.
Na ekranie szczegółów widzi dopiero konkretne ustawienia.

## Główny ekran ustawień
Na górze ekranu widoczny jest profil agenta:
- imię / nazwa użytkownika
- adres e-mail
- inicjały albo zdjęcie profilowe

Główny ekran ustawień pokazuje tylko następujące elementy:
- Konto
- Kontakty
- Niesprzedane
- Historia
- Archiwum
- Wersja aplikacji: 0.0.1

Nie pokazujemy teraz sekcji:
- Dashboard
- Wygląd aplikacji
- Pomoc i informacje
- Mechanika 1.2

Powiadomienia nie są kategorią ustawień i nie mają osobnej ikony w topbarze.
Niedomknięte sprawy są porządkowane w Historii.

## 1. Konto
Po zalogowaniu użytkownik przechodzi bezpośrednio do dashboardu, bez dodatkowego kreatora.
W Ustawieniach nie ma opcji uruchamiania wprowadzenia do aplikacji.

Sekcja Konto zawiera:
- Imię i nazwisko
- Adres e-mail
- Numer telefonu
- Numer agenta
- Wyloguj

Na obecnym etapie nie pokazujemy w tej sekcji:
- nieprzerobionych spotkań
- zmiany hasła
- usuwania konta
- branży sprzedażowej

## Organizacja pracy
Aplikacja nie ma już sekcji `System pracy`, `System pracy - leadowanie` ani ustawienia liczby cykli.
Agent organizuje czas pracy w kalendarzu w sekcji Statystyka.

Kalendarz jest źródłem prawdy dla typu dnia:
- dzień umawiania spotkań,
- dzień odbywania spotkań,
- dzień mieszany,
- dzień wolny.

Ustawienia nie decydują już, kiedy agent ma dzień leadowy albo sprzedażowy.

## 2. Kontakty
Sekcja Kontakty pozwala agentowi zarządzać typami kontaktów i szablonami SMS.

Agent może:
- dodać typ kontaktu,
- edytować nazwę typu,
- usunąć własny typ,
- zmienić kolejność typów przez przeciąganie kafelków,
- dodać szablon SMS,
- edytować szablon SMS,
- usunąć szablon SMS.

Agent wpisuje tylko nazwę typu.
Typy kontaktów nie mają kolorów.
Są zwykłymi tekstowymi etykietami.
Kolorystyka i wyróżnienie należą do jakości kontaktu, czyli gwiazdek.
Typy kontaktów nie mają pola `waga`.
Kolejność typów jest ustawiana ręcznie przez agenta przez drag and drop.
Typ położony najwyżej w ustawieniach jest pokazywany najwyżej na listach wyboru.

Statusy kontaktów nie są ustawieniem użytkownika.
Aplikacja rozróżnia ukryte etapy `Kontakt` i `Umówione`; podpisana umowa jest
wynikiem spotkania zapisanym na kontakcie, a nie osobnym etapem.
Te etapy decydują, gdzie rekord jest w aplikacji, ale nie są widoczne jako edytowalne statusy.

Typy kontaktów są używane tylko w sekcji Kontakty.
Typ kontaktu nie jest pokazywany w sekcji Umówione spotkania.

### Szablony SMS

Szablony SMS są częścią sekcji Kontakty, bo SMS jest formą kontaktu z klientem.

Agent może tworzyć własne szablony, np.:
- `Spóźnię się`,
- `Nie przyjadę`,
- `Oddzwonię`.

Szablon SMS ma:
- nazwę szablonu,
- treść wiadomości.

Po wybraniu szablonu aplikacja nie wysyła SMS automatycznie.
Otwiera systemową aplikację SMS z wpisanym numerem klienta i treścią wiadomości.
Agent sam klika `Wyślij` w telefonie.

W tej sekcji ma być też przełącznik globalny:
- `Dopisuj podpis do SMS`

Tekst podpisu agenta zostaje do doprecyzowania później.
Zmienne w szablonach SMS zostają odłożone na później.

## 3. Archiwum
Sekcja Archiwum w Ustawieniach ma gromadzić kontakty i spotkania usunięte z aktywnej pracy.

Do archiwum trafiają między innymi:
- umówione spotkania oznaczone jako nieodbyte / spad,
- kontakty usunięte z aktywnej listy,
- inne rekordy odłożone poza bieżący widok pracy agenta.

Archiwum nie jest główną sekcją pracy.
Jest miejscem porządkowym w Ustawieniach, żeby aktywne ekrany nie były zaśmiecone starymi, niedomkniętymi rekordami.

## Zapamiętane spotkania
W Ustawieniach powinna istnieć sekcja Zapamiętane spotkania.
To miejsce przechowuje zakończone spotkania, które mają wartość informacyjną dla agenta, ale nie są już aktywną pracą.

W Zapamiętanych spotkaniach zapisujemy szczegóły takie jak:
- dane kontaktu,
- data spotkania,
- typy kontaktu,
- wynik spotkania,
- powód braku sprzedaży,
- wnioski na przyszłość,
- notatki agenta.

Zapamiętane spotkania służą uczeniu się z rozmów i porządkowaniu historii.
Nie jest tym samym co usunięcie kontaktu.
Z zapamiętanego spotkania agent może przywrócić kontakt, jeśli klient wróci albo zmieni zdanie.

## Wersja aplikacji
Aktualna wersja aplikacji widoczna w ustawieniach: `0.0.1`.

Wersja aplikacji jest elementem informacyjnym.
Nie otwiera osobnego ekranu szczegółów.

## UX/UI ustawień
Wygląd ekranu ustawień, kafelków kategorii, avatara, przycisku `X` i przejść opisuje `docs/appereance/UX_UI.md`.
