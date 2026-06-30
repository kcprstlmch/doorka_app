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
- System pracy - leadowanie
- Sprzedaż
- Kontakty
- Archiwum
- Wersja aplikacji: 0.0.1

Nie pokazujemy teraz sekcji:
- Dashboard
- Raporty
- Wygląd aplikacji
- Pomoc i informacje
- Mechanika 1.2

Powiadomienia nie są kategorią ustawień i nie mają osobnej ikony w topbarze.
Niedomknięte sprawy są porządkowane w Historii.

## 1. Konto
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

## 2. System pracy - leadowanie
Sekcja System pracy - leadowanie zawiera:
- Ilość cykli: do wyboru 2 albo 3
- Il. um. spotkań - cel
- Pokazywać cel tygodniowy? przełącznik tak / nie

Cel umówionych spotkań jest domyślnie ustawiany jako liczba spotkań.
Ustawienie celu ma wpływać na statystyki tygodniowe i sposób pokazywania postępu agenta.

Ten cel jest też używany przez miesięczny kalendarz celu w sekcji Statystyka.
Jeżeli agent ma ustawione `9` jako cel umówionych spotkań na dzień leadowy, każdy zaznaczony dzień leadowy w kalendarzu dodaje do planu miesiąca 9 umówionych spotkań.

Sekcja System pracy - leadowanie powinna przechowywać domyślny przelicznik pracy:
- ile umówionych spotkań przypada na dzień leadowy,
- ile odbytych spotkań wynika z umówionych spotkań,
- ile spisanych umów wynika z odbytych spotkań.

Domyślna statystyka aplikacji to 9/4/1:
- 9 umówionych spotkań,
- 4 odbyte spotkania,
- 1 spisana umowa.

Zmiana tych wartości w Ustawieniach wpływa na kalkulator celu w Statystyce.
Sam kalendarz i wybór konkretnych dni miesiąca pozostają w sekcji Statystyka, a nie w Ustawieniach.

## 3. Sprzedaż
Sekcja Sprzedaż zawiera wybór produktów, które agent może mieć aktywne w aplikacji:
- Panele
- Magazyny
- Dachy
- Zestawy
- Ocieplenia
- Ogrzewanie
- Turbiny wiatrowe

Produkty są wybierane przełącznikami.
Na obecnym etapie produkty są preferencją użytkownika w ustawieniach, a nie obowiązkowym polem podczas dodawania spotkania.

## 4. Kontakty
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
Aplikacja ma tylko trzy ukryte etapy systemowe: `Kontakt`, `Umówione`, `W realizacji`.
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

## 5. Archiwum
Sekcja Archiwum w Ustawieniach ma gromadzić elementy, które nie zostały domknięte w zakończonym cyklu pracy.

Po zakończeniu cyklu, np. następnego dnia, aplikacja powinna przenieść do archiwum wszystko, co nie zostało oznaczone wynikiem albo decyzją agenta.

Do archiwum cyklu trafiają między innymi:
- umówione spotkania bez wyniku,
- kontakty bez dalszej decyzji,
- inne rekordy pozostawione bez oznaczenia w trakcie cyklu.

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
