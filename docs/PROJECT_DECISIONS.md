# Decyzje projektowe

## 2026-11-08: Offline i synchronizacja - ustalenia bez wdrozenia

- Kontakty, szczegoly, terminy i historia maja byc dostepne lokalnie, z wczytywaniem tylko potrzebnej czesci danych.
- Niewyslane zmiany maja byc zapisane trwale; widok i filtry w pamieci podrecznej.
- Synchronizacja automatyczna; reczny przycisk Synchronizuj teraz tylko w Ustawienia -> Synchronizacja i dane, obok stanu, ostatniej synchronizacji i liczby oczekujacych zmian.
- Rozwazany model: 500 kontaktow bezplatnie, wiekszy limit platny; bez wdrazania na tym etapie.
- Szczegoly: [Offline i synchronizacja](for_the_future/offline_sync.md). Na tym etapie zmieniamy tylko dokumentacje.

## 2026-11-04: Rozmiary ikon

- Standard ikon w calej aplikacji: 26 logicznych pikseli, ustawiony w motywie i jawnych nadpisaniach.
- Wyjatek: male ikony przy danych kontaktow zachowuja rozmiar 14.
- Nie zmieniamy rozmiaru tekstu ani obszarow dotyku przyciskow.

## 2026-11-02: Kolory kategorii kontaktow

- Nowy formularz nie przypisuje automatycznie Fotowoltaiki. Bez wyboru produkt pozostaje pusty, a kontakt ma neutralny kolor #777060 i oznaczenie Bez kategorii w szczegolach produktu.
- Kolor kontaktu wynika z kategorii przypisanego produktu: OZE #5D8D3D, Odszkodowania #344563, Świadczenia zdrowotne #168B8A. Dotyczy symbolu oraz obrysu i delikatnego tla kafelka.
- Losowanie i zapis symboli pozostaja bez zmian. Zapisana barwa ikony nie ma pierwszenstwa przed kolorem kategorii.
- Nie zmieniamy istniejacych przypisan produktow ani kategorii, nie wykonujemy migracji danych. Nierozpoznane produkty maja neutralny kolor.

## 2026-11-02: Dodawanie kontaktu w topbarze

- Ikona dodawania ma kolor appTextSecondary (#777060), bez tla i obramowania. Wyrownanie do kafelkow: 20 od prawej krawedzi do pola ikony, przy zachowaniu obszaru dotyku 48x48.

- Wylacznie w sekcji Kontakty prawy gorny rog topbara zawiera ikone person_add_alt_1_rounded z akcja Dodaj kontakt.
- Ikona otwiera istniejacy formularz ze statusem contact; po zapisie lista sie odswieza. Jest dostepna takze dla pustej listy.
- Nie ma dolnego przycisku dodawania w Kontaktach. Pozostale sekcje i ich akcje pozostaja bez zmian.

## 2026-11-02: Kapsula dolnego menu

- Dolne menu ma ksztalt kapsuly (StadiumBorder), dotychczasowe pelne tlo appSurface i obrys 1 logiczny piksel w kolorze appBorderStrong.
- Bez rozmycia, przezroczystosci, cienia, gornej linii i separatorow miedzy ikonami.
- Marginesy boczne 20, dolny odstep 10 ponad systemowym obszarem bezpiecznym; SafeArea odczytuje go z telefonu.
- Ikony 26, bez podpisow; aktywna zakladka wyrozniona kolorem, bez dodatkowego tla.
- Dotkniecie ikony nie wyswietla szarego podswietlenia ani fali (NoSplash, przezroczysty highlight); zmienia sie tylko kolor aktywnej ikony.
- Kapsula unosi sie nad zawartoscia: Scaffold.extendBody jest wlaczone, a marginesy menu nie maja osobnego tla. Pelne tlo pozostaje tylko wewnatrz kapsuly. MediaQuery.removePadding(removeBottom: true) dla tresci zapobiega odcinaniu jej przez SafeArea ekranow; listy zachowuja dolny padding przewijania. SafeArea samego menu nadal chroni obszar gestow.

## 2026-11-02: Opis pod nazwiskiem w ustawieniach

- E-mail usuwamy z naglowka ustawien; pozostaje w zakladce Konto.
- Dla konta wlasciciela tymczasowo wyswietlamy: Dyrektor Regionalny · Samozatrudnienie.
- To wartosci zastepcze tylko dla tego konta, nie standard dla innych agentow i nie zapis do bazy.
- Zapisane metadane doorka_position i doorka_employment_type maja pierwszenstwo przed wartosciami tymczasowymi. Docelowo dane maja byc edytowalne w profilu i procesie powitalnym.
- Samozatrudnienie to forma zatrudnienia, nie nazwa organizacji; nie nadpisujemy nim organizacji.
- W zakladce Konto organizacja wlasciciela ma tymczasowa wartosc PRO-NETWORK; zapisane doorka_organization ma pierwszenstwo. Nie jest to domyslna organizacja innych agentow.

## 2026-11-02: Konto agenta w dolnej nawigacji

- Usuwamy powitanie i awatar z prawej gornej czesci aplikacji; to miejsce pozostaje puste.
- Ostatnia pozycja dolnego paska zamiast Statystyki pokazuje wylacznie inicjaly zalogowanego agenta, bez zdjecia i podpisu.
- Aktualny wariant przycisku konta: ikona zebatki (settings_outlined) w kolorze pozostalych ikon dolnego paska, bez tla, obramowania, inicjalow i podpisu. Zastepuje ikone uzytkownika; rozmiar 26 i otwieranie ustawien pozostaja bez zmian.
- Wszystkie ikony dolnego paska maja rozmiar 26 i sa wycentrowane w przyciskach o wysokosci 48. Bez dodatkowego pionowego paddingu; zachowujemy systemowy SafeArea dla paska gestow. Usuwamy wszystkie podpisy oraz miejsce po nich. Nazwy pozostaja dostepne w podpowiedziach i dla czytnikow ekranu.
- Nacisniecie inicjalow otwiera dotychczasowe ustawienia konta. Powrot przywraca poprzednio otwarta sekcje.
- Statystyka jest osobna pozycja w ustawieniach i otwiera dotychczasowy ekran wynikow i kalendarza.
- Pozostale cztery pozycje dolnego paska pozostaja bez zmian.
- Ekran ustawien przewija sie, gdy zawartosc przekracza wysokosc ekranu. Nie ograniczamy kolumny ustawien do stalej wysokosci; przy krotkiej zawartosci Wyloguj pozostaje na dole.

Ten plik zapisuje aktualne decyzje produktowe i techniczne, które doprecyzowują pozostałe dokumenty w folderze docs.

## Nadrzędność dokumentacji
Pliki `.md` w folderze `/docs` są podstawą tworzenia obecnej aplikacji Flutter.
Każda implementacja powinna być zgodna z dokumentacją, a nie tylko z istniejącą aplikacją webową.
Jeżeli istniejący projekt `/Users/kacstelmach/crm` ma inne nazwy, statusy, procesy albo uproszczenia niż dokumenty w `/docs`, to decyzje z dokumentacji mają pierwszeństwo.
Rozbieżności zapisujemy w `QUESTIONS.md`, `I_DONT_KNOW.md`, `LATER.md` albo w osobnym pliku audytu, zamiast bezrefleksyjnie przenosić je do Fluttera.

## Istniejąca aplikacja
Na stronie doorka.pl działa już aplikacja Doorka.
Projekt Supabase istnieje i nazywa się "CRM - agent sprzedazowy".
Przed tworzeniem nowych migracji trzeba najpierw zrobić audyt istniejącej aplikacji, obecnego schematu Supabase, tabel, danych i RLS.
Nie tworzymy lokalnych migracji w ciemno, jeśli można pracować bezpośrednio na istniejącym projekcie.
Lokalny folder istniejącej aplikacji webowej znajduje się w `/Users/kacstelmach/crm`.
Projekt `/crm` traktujemy jako źródło technicznego kontekstu, ale dokumentacja w `/docs` jest nadrzędna produktowo.
Nie przepisujemy webowej aplikacji 1:1 do Fluttera.
Przenosimy tylko sprawdzone elementy: assety marki, logikę Supabase, istniejące tabele jako punkt audytu, auth, storage oraz procesy zgodne z aktualną dokumentacją.
Flutter ma od początku korzystać z tej samej produkcyjnej bazy Supabase co doorka.pl.
Baza doorka.pl ma zostać docelowo dostosowana do statusów, danych i procesów zapisanych w `/docs`.
Zmiany struktury i czyszczenie danych wymagają ostrożności, ponieważ część danych w bazie jest do zachowania.
Konta agentów innych niż konto właściciela oraz większość danych testowych są prawdopodobnie do usunięcia, ale przed usunięciem trzeba przygotować listę i potwierdzić zakres.

## Porządkowanie tabel Supabase
Na etap 1 upraszczamy bazę Supabase.
W schemacie `public` zostają tylko tabele `profiles`, `contacts` i `clients`.
Nie tworzymy teraz osobnych tabel dla produktów, dokumentów, statusów ani historii statusów.
Stare tabele z webowego CRM traktujemy jako do audytu albo zastąpienia, ale ich usunięcie wymaga osobnej decyzji i osobnego skryptu destrukcyjnego.
Nowe zmiany SQL do ręcznego uruchomienia w Supabase SQL Editor zapisujemy jako osobne migracje w `docs/sql/migrations/`.
`docs/SQL.md` opisuje model danych i historyczny kontekst, ale nie powinien być miejscem dopisywania kolejnych dużych resetów.
Skrypty czyszczące dane trzymamy tylko w `docs/sql/destructive/` i uruchamiamy po osobnej zgodzie.

## Zakres użytkowników
Obecnie aplikacja jest projektowana dla pojedynczych agentów sprzedaży bezpośredniej.
Panel firmowy albo widok wielu agentów nie jest aktualnym zakresem prac.

## Wejście do aplikacji — 2026-11-09
Po poprawnym zalogowaniu agent przechodzi bezpośrednio do dashboardu.
Nie pokazujemy wprowadzenia, kreatora pierwszego uruchomienia ani podglądu takiego procesu w Ustawieniach.
Ustawienia agent uzupełnia samodzielnie w odpowiednich sekcjach aplikacji.

## Rejestracja
Agent może samodzielnie utworzyć konto w aplikacji.
Na teraz do rejestracji konta wymagane są tylko e-mail i hasło.
Nie wymagamy imienia, nazwiska, telefonu ani innych danych profilu na etapie rejestracji.
Po rejestracji agent musi potwierdzić adres e-mail przed wejściem do aplikacji.
Agent pozostaje zalogowany, dopóki sam się nie wyloguje.
Na ekranie logowania ma być opcja Nie pamiętasz hasła?.
Reset hasła dotyczy kont zakładanych przez e-mail i hasło. Agent wpisuje swój e-mail, a system wysyła wiadomość z resetem hasła.

## Ożywienie i życie kontaktu
Dodanie kontaktu do aplikacji jest jego ożywieniem i początkiem życia w systemie.
Celem dodania jest rozpoczęcie prowadzenia szansy sprzedaży w kierunku podpisania umowy.
Próby kontaktu, rozmowy i ustalenia rozwijają życie kontaktu rozpoczęte przy dodaniu.
Nie uzależniamy ożywienia od pierwszej rozmowy ani innej późniejszej aktywności.
Przejście do Umówionych spotkań następuje dopiero po umówieniu spotkania.
Procent postępu za dodanie kontaktu nie został ustalony.

## Sekcje aplikacji
Nowym rdzeniem aplikacji jest dzienniczek cyklu zycia kontaktu.
Pierwsze trzy sekcje aplikacji to:
- Kontakty / Zebrane leady
- Umowione spotkania
- W realizacji

Dashboard przestaje byc glownym pierwszym ekranem pracy agenta.
Najwazniejszy przeplyw to przechodzenie rekordu przez trzy etapy:
`Kontakty` -> `Umowione spotkania` -> `W realizacji`.

Zamknięte decyzje dotyczące głównych sekcji znajdują się w folderze `docs/sections/`:
- Kontakty: `docs/sections/Contacts.md`
- W realizacji: `docs/sections/In_process.md`
- Statystyka: `docs/sections/Statistics.md`
- Dashboard: `docs/sections/Dashboard.md`
- Ustawienia: `docs/sections/Settings.md`

## Supabase
Nazwy statusów, etapy realizacji i ewentualne zmiany struktury danych w Supabase mogą zostać nadpisane dopiero po wyraźnej zgodzie użytkownika.
Na etapie projektowania i zmian UI nie wykonujemy automatycznie migracji ani nadpisywania danych w Supabase.

## Aktywność
Widoczna warstwa statusów roboczych kontaktu nie jest aktualnym kierunkiem produktu.
Aplikacja trzyma w tle trzy etapy systemowe: Kontakt, Umówione i W realizacji.
Etapy decydują o sekcji, akcjach i statystykach, ale nie są edytowalnym polem w UI.

Typ kontaktu jest widoczną etykietą/tagiem, niezależną od ukrytego etapu systemowego.
Typ kontaktu jest wybierany z listy tworzonej w Ustawieniach i zapisuje się automatycznie po wyborze.

Rekordy usunięte z aktywnej pracy powinny trafić do Archiwum w Ustawieniach.
Archiwum jest miejscem porządkowym, a nie główną sekcją pracy agenta.

Agent organizuje dni pracy przez kalendarz w sekcji Statystyka.
Nie ma aktualnie sekcji ustawień `System pracy` ani mechanizmu liczby cykli.

## Regulamin i polityka prywatności
Na teraz rejestracja nie wymaga osobnego checkboxa regulaminu ani polityki prywatności.
Dokumenty regulaminu i polityki prywatności będą opracowywane w osobnych wątkach.

## Usunięcie konta
Agent może sam usunąć konto, ale wymaga to potwierdzenia przez e-mail.
Z perspektywy aplikacji konto znika od razu po usunięciu.
Technicznie w bazie danych konto może mieć 30 dni karencji, ale agent nie powinien widzieć tej informacji w aplikacji.

## Raport kontaktu OZE — ustalenia do wdrożenia
Raport oznacza osobną część szczegółowych informacji kontaktu, dostępną dla każdego kontaktu OZE bez wymogu przypisania produktu PV.
Dostęp ma prowadzić przez osobny tekstowy przycisk `Raport` pod `Produktem` w szczegółach kontaktu.
Informacje raportu będą widoczne wyłącznie po otwarciu jego osobnego okna.
Pierwszym produktem objętym raportem jest PV; pozostałe produkty będą dodawane później.
Dane wprowadza agent: moc w `kWp`, data montażu, produkcja dla wybranego roku `2020–2026` w `kWh`, całkowita produkcja w `kWh` oraz wybór `wschód/zachód`, `południe`, `grunt`.
Jednostki są stałe. Nie wymagamy wszystkich lat, nie obsługujemy niepełnych lat ani rozbudowy instalacji.
Procent produkcji liczymy jako `produkcja w wybranym roku / (moc w kWp × 1000) × 100%`.
Dla `10 kWp` produkcja `10 000 kWh` oznacza `100%`, a `12 000 kWh` — `120%`.
Pełny opis znajduje się w `docs/sections/Contacts.md`.
Najbliższy planowany etap interfejsu to sam przycisk. Formularz, zapis i akcja `Dodaj raport` w przyszłym menu kafelka pozostają na później.
Bieżąca zmiana obejmuje tylko dokumentację i nie wdraża przycisku, formularza, menu ani zmian bazy.

## Widoki list
Decyzje dotyczące mechaniki list kontaktów i W realizacji znajdują się w `docs/sections/Contacts.md` oraz `docs/sections/In_process.md`.
Decyzje dotyczące wyglądu list i kafelków znajdują się w `docs/appereance/UX_UI.md` oraz `docs/appereance/design.md`.

## Usuwanie danych
Kafelki zwykłych kontaktów nie obsługują przesuwania ani zaznaczania długim przytrzymaniem.
Kliknięcie kafelka otwiera szczegóły, gdzie dostępna jest edycja danych kontaktu.
Istniejący mechanizm ukrywania kontaktów zachowuje rekord w bazie.
Zbiorcza historia całej aplikacji oraz cofanie akcji pozostają na później.

## Mapy
Przy adresie ma być przycisk otwarcia zewnętrznej mapy, żeby agent mógł szybko uruchomić nawigację do klienta bez ręcznego wpisywania adresu.

## Online
Głównym źródłem danych aplikacji jest Supabase.
Na teraz aplikacja zakłada pracę online.

## Model płatności
Model płatności, wersji bezpłatnej i wersji Premium nie jest jeszcze ustalony.
Na ten moment aplikacja ma być projektowana jako jedna całość funkcjonalna, bez rozdzielania funkcji na darmowe i płatne.

## Platformy
Aktualnym priorytetem jest Flutter na iOS i Android.
Panel webowy app.doorka.pl może zostać rozważony później.
UX/UI projektujemy pod telefon i tablet.
Duże ekrany desktopowe nie są aktualnym zakresem aplikacji; Chrome/macOS służą tylko jako techniczny podgląd podczas pracy.

## Sekcje ekranu głównego
Sekcje dashboardu nie mają nagłówków ani przycisków +/−. Są zawsze rozwinięte, niezależnie od wcześniej zapisanego stanu zwinięcia. Każda sekcja nadal musi mieć możliwość włączenia lub wyłączenia w Ustawienia → Ekran główny i korzystać ze wspólnego mechanizmu układu dashboardu. Zasada obejmuje również sekcję Wyszukaj.

## Położenie profilu użytkownika
Panel profilu przeniesiono z głównego ekranu ustawień do sekcji Teren: pod wyszukiwarkę i nad mapę. Zachowuje dotychczasowe dane, podsumowanie i otwieranie danych konta. Ustawienia nie wyświetlają drugiej kopii panelu.

## Grubości czcionki
Rodzina czcionki: systemowa typografia Fluttera — SF Pro na iOS i Roboto na Androidzie, także w motywie ciemnym. Inter nie jest już wymuszany. Dotychczasowe rozmiary i grubości pozostają zachowane.

W aplikacji stosujemy trzy grubości Inter: 400 dla zwykłego tekstu i opisów, 600 dla części etykiet i przycisków, 700 dla nazw i nagłówków. Istniejące 500 zastąpiono 400, a 800 i 900 zastąpiono 700. Rozmiary tekstu pozostają bez zmian. FontWeight.normal oznacza 400.

## Scalenie odcieni interfejsu
Gradient firmowy: wspólny token appBrandGradient w app_design.dart, kolory zielony/żółty/zielony/żółty, stałe punkty 0 / 0.32 / 0.68 / 1. Rozkład jest niezmienny i nie losuje się przy klikaniu. Obramowanie firmowe ma grubość appBrandLineWidth = 1 px. Styl zastosowany do linii oddzielających pozycje menu ustawień i obramowania dolnego menu. Linia pod górnym paskiem aplikacji pozostaje zwykłym separatorem.

W motywie jasnym tła paneli appSurface i appSurfaceSoft ujednolicono z białym appBackground (#FFFFFF), zastępując #FFFBEE i #F8F0DC. Obramowania, kolorowe zaznaczenia oraz paleta ciemna pozostają bez zmian.

Ujednolicono istniejące odcienie bez przebudowy palety: zieleń #4F7D34 (wcześniej także #5D8D3D i #416A2A), tekst pomocniczy #6F695C (wcześniej także #777060 i #817968), czerwień #B64B3C (wcześniej także #C75B4A i #D64545), żółty #F2CC4D (wcześniej także #D2A33A i #E6C65C), tekst główny #2D2D27. Zieleń i szarość wybrano z uwzględnieniem istniejących testów kontrastu. Logo, cienie, paleta ciemna i pozostałe rodziny kolorów bez zmian. Czysta czerń używana do cieni i mieszania barw pozostaje czarna, nie jest kolorem tekstu.

## Logo
Aktualizacja: wspólny widget _DoorkaLogo wyświetla zatwierdzony wariant 3D z pliku assets/images/logo/doorka-3d.png (przezroczyste tło, cień strzałki w grafice). W górnym pasku kontener logo ma 70% standardowej wysokości paska; na ekranie logowania pozostaje 72 px. Starsze pliki wektorowe zachowano jako źródła.

Logo w aplikacji zachowuje przezroczyste tło. Domek ma kolor #8DBB58, kółko w drzwiach #4DB6AC, a strzałka #F2CC4D. Wspólny widget _DoorkaLogo składa warstwy doorka-house.svg i doorka-arrow.svg; subtelny cień jest rysowany wyłącznie pod strzałką, nie pod całym domkiem. Rozmiary logo pozostają bez zmian.

## Język
Na ten moment aplikacja jest projektowana wyłącznie po polsku.
Rynek zagraniczny i inne języki mogą zostać rozważone później.
