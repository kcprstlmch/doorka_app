# Dashboard

Aktualne odstepy pionowego kafelka: nazwa-termin 4; termin-linia 8; linia-produkt 5; produkt-typ 5; typ-telefon 5; telefon-adres 5; adres-linia 5; linia-notatka 8. Obie przerywane linie nadal maja grubosc 1 i szerokosc 60%. Padding gora/dol 12 i boki 10 bez zmian.

Separatory pionowych kafelkow spotkan sa przerywane: kreski 4, przerwy okolo 3, grubosc 1. Szerokosc 60%, wycentrowanie, kolor appBorder i odstepy gora/dol 4 pozostaja bez zmian.

Pionowe kafelki spotkan maja separatory miedzy terminem i produktem oraz adresem i notatka: grubosc 1, szerokosc 60% calego kafelka (z uwzglednieniem bocznego paddingu), wycentrowanie, odstep gora/dol po 4, kolor appBorder. Separatory zastepuja w tych miejscach zwykly odstep 4; panel historii bez zmian.

W pionowych kafelkach spotkan wszystkie odstepy miedzy kolejnymi blokami danych wynosza 4: nazwa-termin, termin-produkt, produkt-typ klienta, typ-telefon, telefon-adres, adres-notatka. Padding kafelka i odstepy miedzy kafelkami pozostaja bez zmian.

W pionowych kafelkach spotkan produkt ma ikone inventory_2_outlined, a typ klienta person_outline. Obie konturowe, rozmiar 14, kolor appTextSecondary (#777060), odstep od tekstu 4, zgodnie z ikonami telefonu, adresu i notatki.

Korekta pionowych kafelkow: padding gora/dol 12, boki 10. Nazwa, termin, produkt, typ, telefon i adres maja naturalna wysokosc (z limitami linii), bez rezerwowania pustych wierszy i bez dodatkowego paddingu 6 przy danych. Tylko notatka zachowuje miejsce na 3 linie. Rowna wysokosc kafelkow w rzedzie wynika z dopasowania calego kafelka do najwyzszego sasiada, nie ze sztucznych przerw miedzy polami. Panel historii bez zmian.

Umowione spotkania maja obecnie dwa pionowe kafelki w rzedzie (rowne polowy dostepnej szerokosci po odjeciu odstepu 8). Kolejnosc: nazwa, termin, produkt, typ klienta, telefon, adres, notatka. Wysokosci blokow sa stale i uwzgledniaja skalowanie tekstu: nazwa/termin/produkt/adres maksymalnie 2 linie, notatka 3 linie; puste dane zachowuja miejsce i male ikony. Kafelki maja rowna wysokosc bez nakladania tekstow. Zachowujemy kolory kategorii, krycie tla 10%, obrys 1, rogi 8, Inter i akcje telefonu/adresu/szczegolow. Nie zmieniamy trzykolumnowych plaskich kafelkow panelu historii ani zakresu wyswietlanych rekordow.

Ikona historii jest w prawym gornym rogu Dashboardu, z dotychczasowym panelem dni i spotkan oraz stylem 26. Zrodlo danych panelu pozostaje zamontowane poza widokiem, aby ikona dzialala na Dashboardzie. Trzecia ikona dolnego menu to teraz lupa Szukaj zamiast Spotkan, bez zmiany stylu kapsuly. Ten krok nie wdraza globalnego wyszukiwania; jego docelowy ekran wymaga osobnego zadania.

Lista z glownego widoku Spotkan jest PRZENIESIONA na Dashboard, nie kopiowana. W dotychczasowym glownym widoku Spotkan nie renderujemy jej kafelkow; ikona historii i jej panel zachowuja swoje miejsce oraz dostep do danych.

Korekta zakresu przeniesienia: Dashboard pokazuje dokladnie liste jednego dnia z glownego panelu Spotkan, nie wszystkie terminy. Zachowuje wybor dnia (lub najblizszy dzien wedlug dotychczasowej reguly) i kolejnosc zapisana dla Spotkan. Pozostale dni i historia pozostaja w dotychczasowym panelu. Nie laczymy wszystkich biezacych ani wszystkich historycznych rekordow na Dashboardzie.

Ten plik jest zrodlem prawdy dla sekcji Dashboard.
Opisuje aktualny ekran glowny i uproszczona mechanike dnia umawiania spotkan.

## Rola sekcji
Dashboard jest glownym ekranem pracy agenta.
Ma szybko pokazac:
- szybkie akcje pracy agenta,
- zebrane kontakty,
- wyniki tygodnia.

## Szybkie akcje na gorze
Dashboard nie ma juz aktywnego kafelka dnia, przycisku Start ani licznika czasu leadowania.
Pierwszym elementem na gorze Dashboardu jest kafelek szybkich akcji.

Glowne akcje:
- Umow spotkanie
- Dodaj kontakt
- Dodaj wlasne

Akcje sa zawsze widoczne, bez rozpoczynania sesji.
Klikniecie `Umow spotkanie` otwiera formularz dodawania kontaktu jako umowione spotkanie.
Klikniecie `Dodaj kontakt` otwiera formularz zwyklego kontaktu.
Klikniecie `Dodaj wlasne` prowadzi do konfiguracji typow kontaktow i ustawien kontaktow.

## Umowione spotkania
Sekcja Umowione spotkania pokazuje rekordy z ukrytego etapu systemowego `Umowione`.
Spotkania sa filtrowane po dacie spotkania.

Pojedynczy kafelek spotkania pokazuje:
- godzine,
- dane kontaktu,
- ikone nawigacji do adresu,
- ikone telefonu,
- notatke pod spodem, jesli istnieje.

Godzina spotkania moze byc edytowana przez klikniecie godziny.

## Powiadomienia
Usuwamy widoczny mechanizm powiadomien z Dashboardu.
Na gorze aplikacji zostaje konto agenta, bez dzwonka powiadomien.

W Ustawieniach sekcja `Historia` zawiera kafelek `Do przerobienia`.
Klikniecie kafelka rozwija liste wszystkich nierozliczonych spotkan.
Ponowne klikniecie zwija liste do kafelka.

Nie pokazujemy automatycznych popupow SMS przed kolejnym spotkaniem.
Praca terenowa jest zbyt dynamiczna i aplikacja nie powinna zgadywac, czy agent faktycznie jest na spotkaniu.

## Archiwum
Spotkania i kontakty usuniete z aktywnej pracy nie powinny przepychac glownego dashboardu.
Powinny trafic do Archiwum w Ustawieniach.

Do archiwum trafiaja:
- umowione spotkania bez wybranego wyniku,
- kontakty bez dalszej decyzji,
- inne rekordy, ktore agent usuwa z aktywnych widokow.

Dashboard pokazuje aktualna prace.
Archiwum jest miejscem porzadkowym i nalezy do Ustawien.

## Zebrane kontakty
Sekcja zebranych kontaktow pokazuje rekordy z ukrytego etapu systemowego `Kontakt`.
Nie pokazuje umowionych spotkan.

Kliknięcie kafelka zwykłego kontaktu otwiera jego szczegóły.
Edycja danych jest dostępna w szczegółach kontaktu.
Przesuwanie i zaznaczanie kafelków zwykłych kontaktów nie jest obsługiwane.
Zasady kafelków umówionych spotkań pozostają osobne.

## Liczniki
Umowione spotkanie liczy sie jako umowione spotkanie wedlug daty zapisanej w rekordzie.
Kontakt jest liczony osobno.
Kontakt nie dubluje wyniku spotkania.

## W tym tygodniu
Kafelek W tym tygodniu pokazuje podsumowanie wynikow i porownania.
Jego dane powinny wynikac z kontaktow i spotkan, a nie z recznego dopisywania.

Aktualny kafelek statystyk pokazuje automatycznie:
- Spisane umowy,
- Odbyte spotkania,
- Umowione spotkania.

Tydzien liczony jest od poniedzialku 00:00 do kolejnego poniedzialku 00:00.

`Umowione spotkania` w statystyce tygodniowej oznaczaja spotkania przypadajace na dany tydzien, czyli liczone po `contact_date`.
Jesli rekord ma date spotkania i godzine, aplikacja traktuje go jako umowione spotkanie nawet wtedy, gdy agent nie kliknal dodatkowej akcji przy spotkaniu.
Przyklad: jesli agent we wtorek ma 7 spotkan, a w czwartek ma 11 spotkan, to tygodniowo powinno pokazac 18 umowionych spotkan.

Typ dnia pracy wynika z kalendarza w Statystyce, a nie z ustawien systemu pracy.

`Odbyte spotkania` wynikaja ze statusu/wyniku spotkania albo z tego, ze zaplanowana godzina spotkania juz minela.
To zabezpiecza sytuacje terenowa, w ktorej agent byl na spotkaniu, ale nie kliknal nic w aplikacji.
`Spisane umowy` wynikaja z daty podpisania umowy.
# 2026-11-04: Pelna lista spotkan

W istniejacej sekcji Umowione spotkania zamiast podgladu dzis/jutro wyswietlamy wylacznie biezace i nadchodzace spotkania (_isCurrentOrUpcomingMeeting, bez _isUnprocessedMeeting), z deduplikacja. Spotkania historyczne pozostaja w dotychczasowym panelu historii i nie pojawiaja sie na Dashboardzie. Uzywamy tych samych trzykolumnowych kafelkow ContactTile i otwierania szczegolow. Reszta Dashboardu bez zmian. Ikona historii i dotychczasowa zakladka Spotkania na razie pozostaja na swoich miejscach; nie przenosimy panelu historii ani nie dodajemy globalnego wyszukiwania w tym kroku.

## 2026-11-11: Sekcje obowiazkowe

Glosowki i Umowione spotkania sa sekcjami obowiazkowymi. Nie mozna ich wylaczyc w Ustawienia -> Ekran glowny; zamiast przelacznika maja klodke. Starsze ustawienia z ukrytymi spotkaniami sa normalizowane bez usuwania danych. Kolejne obowiazkowe sekcje dodajemy centralnie do `_requiredDashboardSections`.

Glosowki sa domyslnie pierwsze, rowniez w istniejacych ukladach bez tej sekcji. Wczytywanie i blad danych kontaktow nie blokuja samej sekcji glosowek. Limity, zapis w Supabase, odtwarzanie i wymagania uruchomienia opisuje `Voice_notes.md`.
