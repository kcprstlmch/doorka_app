# Contacts

Ten plik jest zrodlem prawdy dla sekcji Kontakty.

## Etykieta kontaktu

W szczegółach karty kontaktu można zaznaczyć i odznaczyć jedyną dostępną
etykietę: `klient kilkuetapowy`. Domyślnie kontakt nie ma etykiety.
Wybór zapisuje się od razu w `custom_data.contact_labels`, jest widoczny
na karcie listy kontaktów i pozostaje dostępny po umówieniu spotkania.
Dodanie i usunięcie etykiety zapisuje się w historii kontaktu.

## Spisana umowa
Wynik `Spisana umowa` zapisuje się na istniejącym kontakcie i w statystykach.
Kontakt kończy aktywny cykl; aplikacja nie przenosi go do osobnej sekcji ani
nie tworzy rekordu realizacji.

Na glownej liscie umowionych spotkan odstepy zewnetrzne wynosza 8: miedzy kafelkami, po bokach i nad lista. Panel historii zachowuje brak zewnetrznych odstepow; sekcja Kontakty pozostaje bez zmian.

Wewnetrzny padding kafelkow spotkan w panelu historii i na glownej liscie: gora i dol po 8, boki po 10.

Wylacznie w panelu historii kafelki spotkan uzywaja flatHistoryStyle: bez obrysu, zaokraglen i zewnetrznego dolnego odstepu. Rozwinieta grupa nie ma paddingu po bokach ani pod naglowkiem. Miedzy kolejnymi spotkaniami w dniu jest czarna linia 1 px, bez dodatkowego odstepu. Wewnetrzny padding i kolory spotkan pozostaja bez zmian. Kafelki na glownej liscie zachowuja poprzedni wyglad.

Panel historii spotkan ma proste narozniki (promien 0), bez zewnetrznego obramowania. Zaokraglenia kafelkow pozostaja bez zmian.

Panel historii spotkan zajmuje 100% dostepnej szerokosci ekranu, bez marginesow bocznych i bez limitu 390. Pozostale odstepy oraz uklad zawartosci pozostaja bez zmian.

Okno rozwijanych dni i spotkan nie ma zewnetrznego obramowania. Zaokraglenie okna i obrysy kafelkow pozostaja bez zmian.

Testowy wariant naglowkow dni w oknie historii: grafit #3D4248, bialy tekst, strzalka i licznik. Tlo rozwinietej grupy pozostaje appSurfaceSoft, kolory kafelkow bez zmian. Poprzedni wariant do ewentualnego przywrocenia: naglowek appSurfaceSoft, najblizszy dzien sprzedazowy appBrandSoft, domyslny ciemny tekst i strzalka, zwykly licznik.

W oknie otwieranym ikona historii dni rozwijaja sie w miejscu: klikniecie dnia pokazuje jego kafelki spotkan ponizej, ponowne zwija. Nie zmienia to dnia na glownej liscie i nie zamyka okna. Okno przewija dni i spotkania; dni od najstarszego, w dniu spotkania wedlug godziny. Dotkniecie poza oknem zamyka je. Zmiany rekordu aktualizuja lokalna liste i liczniki oraz liste glowna.

Wspolny standard ikon aplikacji wynosi 26 logicznych pikseli (motyw globalny oraz jawne rozmiary). Male ikony przy danych kontaktow pozostaja 14. Zasada zastepuje wczesniejsze rozmiary 18/20/24 i dotyczy tez historii oraz akcji naglowkow.

W topbarze sekcji Spotkania ikona Icons.history (26) otwiera dotychczasowa rozwijana liste dni i licznikow spotkan, zakotwiczona pod ikona. Pasek nad lista jest ukryty i nie zajmuje miejsca. Wybor dnia, liczniki i wyroznienie najblizszego dnia sprzedazowego zachowuja dotychczasowa logike. Wybor lub dotkniecie poza menu zamyka liste. Nie dodajemy nowego widoku historii ani kropki.


W trzykolumnowym kafelku spotkania nazwa jest wycentrowana pionowo wzgledem pozostalych kolumn. Klikniecie telefonu uruchamia polaczenie, a adresu mape (Apple Maps na iOS). Puste wartosci nie maja tych akcji; klikniecie danych nie otwiera szczegolow kafelka.

Aktualny kafelek umowionego spotkania ma trzy kolumny: lewa nazwa, srodkowa termin (data i godzina), produkt oraz typ klienta, prawa telefon i adres z ikonami. Notatka pozostaje pod caloscia na pelna szerokosc. Brak szybkich akcji Nawiguj, Zadzwon, SMS na kafelku. Typ klienta odczytujemy z istniejacego agent_intuition (decyzyjny/relacyjny); gdy brak pasujacej wartosci, pokazujemy Brak typu klienta bez zgadywania i bez zmian danych. To zastepuje poprzednie uklady kafelka spotkania.

Aktualny uklad kafelka spotkania: nazwa po lewej, obok kolumna telefonu i adresu (jeden nad drugim), po prawej dotychczasowe ikony akcji. Dane nie sa juz osobnymi wierszami pod nazwa; styl i odstep 5 miedzy telefonem a adresem pozostaja bez zmian.

Kafelki umowionych spotkan pokazuja pod nazwa telefon oraz adres w dwoch wierszach: Inter Regular 11, czarny; ikony phone_outlined i location_on_outlined 14, appTextSecondary (#777060). Odstep od nazwy 8, telefon-adres 5, ikona-tekst 4. Puste dane zachowuja sama ikone. Dotychczasowe akcje po prawej pozostaja bez zmian.

Pineska Street View w naglowku szczegolow ma rozmiar 24, taki jak pozostale ikony obok.

Pineska pilota Street View dla Anny jest w szczegolach spotkania bezposrednio obok nazwy, nie na kafelku listy. Jej dotychczasowe dzialanie pozostaje bez zmian. To aktualna lokalizacja, zastepujaca wczesniejsze zapisy o pinesce na kafelku.

Poprawka pilota Street View: pineska jest przy spotkaniach Anny bez warunku na tresc adresu. Cel pochodzi z danego kontaktu: zapisane wspolrzedne otwieraja oficjalny link panoramy; przy samym adresie przekazujemy go bezposrednio do Google Maps z warstwa Street View (q, layer=c). Ten drugi wariant zalezy od obslugi linku przez Google i wymaga sprawdzenia na telefonie. Nie wysylamy adresu do dodatkowego serwisu geokodowania.

Pilot Street View: przy nazwie w kafelku spotkania Anna, Bialawice Wielkie 19 pokazujemy pineske. Otwiera zewnetrzne Google Maps z map_action=pano i zapisanymi wspolrzednymi. Bez wspolrzednych pokazuje komunikat, bez dodatkowego geokodowania. Nie pobieramy zdjec ani nie uzywamy platnego API Street View. Dostepnosc panoramy i widocznosc domu nie sa jeszcze sprawdzane; Google wybiera panorame w poblizu. Pilot identyfikowany nazwa i adresem, bez zmian w bazie.

W szczegolach umowionego spotkania nie ma kafelkow akcji Zadzwon, Podjedz, Wyslij SMS i Wizytowka. Sama klikalna ikona Wizytowki (badge_outlined) znajduje sie w naglowku bezposrednio na lewo od wykrzyknika; zachowuje wysylanie wizytowki i jest nieaktywna bez numeru telefonu lub podczas zapisu. Szczegoly zwyklych kontaktow pozostaja bez zmian.

Akcje kafelka spotkania: przytrzymanie ikony adresu lub telefonu pokazuje dymek nad ikona z pelna wartoscia (adres moze sie zawijac). Dymek znika po zakonczeniu przytrzymania. Klikniecie adresu na iOS otwiera Apple Maps, na innych platformach dotychczasowe mapy; telefon uruchamia polaczenie. SMS tylko otwiera wiadomosc, bez dymka przy przytrzymaniu. Przy pustych danych odpowiednia akcja jest nieaktywna.

Kafelek spotkania ma po prawej od telefonu ikone sms_outlined (Wyslij SMS), identyczna jak w szczegolach. Otwiera aplikacje SMS z numerem kontaktu; bez numeru jest nieaktywna.

Kafelki umowionych spotkan nie pokazuja gornego panelu z data, dniem, godzina i adresem/miejscowoscia ani separatora pod tym panelem. Dane spotkania pozostaja zapisane i dostepne w szczegolach; pozostale informacje i akcje kafelka pozostaja bez zmian.

Tlo kafelkow Kontaktow i umowionych spotkan ma kolor kategorii z kryciem 10%; obrys pozostaje pelny, 1 px.

W kafelkach umowionych spotkan rowniez usuwamy symbol obok nazwy kontaktu i odstep po nim. Pozostale informacje, kolory oraz akcje spotkan pozostaja bez zmian.

Przycisk Uklad przelacza liczbe kolumn bez menu: 1 -> 2 -> 3 -> 1. Kazde klikniecie od razu aktualizuje widok, zachowujac wyszukiwanie, filtr i sortowanie.

Pole wyszukiwania nie ma przycisku X. Zamykanie pola, klawiatury i czyszczenie filtra odbywa sie przez ponowne klikniecie lupy w topbarze; ta zasada zastepuje wczesniejsze ustalenia o krzyzyku.

Lupa topbara dziala jako przelacznik: ponowne klikniecie chowa wyszukiwarke i klawiature oraz czysci filtr, przywracajac liste bez ukrytego zapytania.

Wyszukiwarka jest domyslnie schowana. Lupa w topbarze przed Ukladem pokazuje pole nad lista i aktywuje klawiature. X czysci filtr, zamyka klawiature i chowa pole. Kolejnosc ikon: Szukaj, Uklad, Filtruj, Sortuj, Dodaj kontakt.

Topbar Kontaktow: Uklad (grid_view_outlined), Filtruj (filter_alt_outlined), Sortuj (swap_vert), Dodaj kontakt. Ikony bez podpisow, 24, kolor appTextSecondary, cele dotyku minimum 48. Sortowanie zachowuje dotychczasowe opcje; filtr kategorii: Wszystkie, OZE, Odszkodowania, Świadczenia zdrowotne, Bez kategorii. Aktywny filtr wyroznia ikone kolorem appBrand. Uklad wybiera 1-3 kolumny. Usuwamy dawny pasek sortowania, licznika i ukladu nad lista; wyszukiwarka pozostaje. Filtry i wyszukiwanie dzialaja lacznie, bez zmian danych.

Lupa wyszukiwarki ma stale czarny kolor, niezaleznie od fokusu pola.

Krzyzyk wyszukiwarki pojawia sie od razu po aktywowaniu pola, rowniez gdy jest puste, oraz gdy zawiera tekst. Klikniecie czysci filtr i usuwa fokus, zamykajac klawiature.

Aktywne pole wyszukiwania ma obramowanie 1 px w kolorze appBrand (#5D8D3D), z promieniem rogow 6; zmiana dotyczy tylko wyszukiwarki Kontaktow.

Podpowiedz Szukaj kontaktu ma kolor appTextSecondary z kryciem 60%; styl wpisywanego tekstu i ikony lupy pozostaje bez zmian.

Wyszukiwanie jest nad sortowaniem, wyrownane do kafelkow (marginesy 20), pole wysokosci 40. Filtruje lokalnie pobrane kontakty po nazwie, telefonie, adresie i notatce; ignoruje wielkosc liter, polskie znaki i formatowanie telefonu. Krzyzyk czysci filtr. Nie zmienia danych ani sortowania i dziala we wszystkich kolumnach oraz grupach. Pasujace zaplanowane kontakty sa rozwijane podczas wyszukiwania. Brak dopasowan pokazuje Brak wynikow. Pole pozostaje widoczne nad przewijana lista.

Wewnetrzny padding kafelkow Kontaktow wynosi: gora 10, dol 12, boki po 10. Padding kafelkow spotkan pozostaje bez zmian.

W waskich kafelkach nie ma separatora miedzy nazwa, telefonem, adresem i notatka. Pozostale widoki zachowuja dotychczasowy separator.
Odstep pod nazwa kontaktu, przed telefonem, wynosi 8 zamiast 4; oddziela naglowek od danych bez linii i dodatkowego tla.
W waskich kafelkach odstep telefon-adres i adres-notatka wynosi 5. Poziomy odstep ikon od tekstu pozostaje 4.

W waskich kafelkach ikony telefonu, adresu i notatki pozostaja widoczne przy pustych danych, bez tekstu zastepczego Brak adresu. Notatka zawsze rezerwuje wysokosc trzech linii i pokazuje maksymalnie trzy linie (Inter 12, wysokosc linii 1.4, z uwzglednieniem skalowania tekstu), rowniez gdy jest pusta lub jednoliniowa.

Telefon i adres w waskich kafelkach uzywaja Inter 11, zwyklej grubosci 400 i czarnego koloru, zgodnie z poprzednim stylem telefonu (ze zmniejszonym rozmiarem). Ikona notatki to kwadratowa kartka z zagietym rogiem (sticky_note_2_outlined), zastepujaca note_outlined.

W waskich kafelkach Kontaktow (typowo 2-3 kolumny) telefon, adres i notatka maja po lewej ikony phone_outlined, location_on_outlined i note_outlined (kartka z zagietym rogiem): rozmiar 14, kolor appTextSecondary, odstep od tekstu 4. Ikony sa wyrownane do gory tekstu. Brak telefonu lub notatki nie pokazuje ich ikon. Szerokie kafelki i spotkania pozostaja bez zmian.

Na liscie Kontaktow nie wyswietlamy ikony obok nazwy ani odstepu po niej, niezaleznie od liczby kolumn. Kolory kafelkow i ikony w szczegolach pozostaja bez zmian. Ta zmiana nie dotyczy kafelkow spotkan.

W waskich kafelkach kontaktow (szerokosc ponizej 220, typowo widok 2-3 kolumn na telefonie) telefon jest w osobnym wierszu pod nazwa, przed adresem. W szerokich kafelkach pozostaje obok nazwy. Brak numeru nie zostawia pustego wiersza.

Widok 2 i 3 kolumn sklada sie z rzedow o rownych szerokosciach kolumn i odstepie poziomym 8. Kafelki maja naturalna wysokosc tresci zamiast sztywnego childAspectRatio; kolejny rzad zaczyna sie pod najwyzszym kafelkiem poprzedniego. Nie dodajemy systemowego paddingu nad pierwszym rzedem. Podglad notatki ma maksymalnie 2 linie i wielokropek; pelna notatka pozostaje w szczegolach. Brak notatki nie rezerwuje dla niej miejsca.
Opisuje aktualną mechanikę kontaktów i spotkań.

## Rola sekcji
Dodanie kontaktu do aplikacji oznacza jego ożywienie i rozpoczyna jego życie w systemie.
Agent dodaje kontakt, aby rozpocząć prowadzenie konkretnej szansy sprzedaży w kierunku podpisania umowy.
Ożywienie następuje w momencie dodania, bez wymogu wcześniejszego telefonu, rozmowy ani innego działania.
Kolejne działania i zdarzenia stanowią dalszy ciąg życia już ożywionego kontaktu.
Umówienie spotkania przenosi rekord z sekcji Kontakty do Umówionych spotkań; jest kolejnym etapem jego życia.
Nie ustalamy na tym etapie procentu postępu za dodanie kontaktu.
Agent moze:
- dodac kontakt,
- edytowac kontakt,
- umowic spotkanie,
- rozpoczac i rozliczyc spotkanie,
- usunac kontakt,
- zapisać wynik spotkania jako `Spisana umowa`.

## Podstawowe dane kontaktu
Kontakt moze zawierac:
- dane kontaktu,
- numer telefonu,
- adres,
- uwagi / notatki.

Notatka jest tylko tekstem wpisanym przez agenta.
Aplikacja nie dopisuje do notatki automatycznie danych kontaktowych.

## Raport — szczegółowe informacje kontaktu OZE
Raport jest osobną częścią szczegółowych informacji kontaktu.
Nie zastępuje całego widoku szczegółów kontaktu.
Na obecnym etapie jest przewidziany dla każdego kontaktu z branży OZE, niezależnie od przypisanego produktu.

### Dostęp do raportu
W szczegółach kontaktu pod sekcją `Produkt` ma znajdować się osobny tekstowy przycisk `Raport`.
Kliknięcie przycisku ma otwierać osobne okno raportu.
Informacje raportu mają być wyświetlane wyłącznie w tym oknie, po naciśnięciu przycisku `Raport`.
Nie pokazujemy ich bezpośrednio na kafelku ani w pozostałej części szczegółów kontaktu.

### Ustalony zakres raportu PV
Pierwszy zakres raportu obejmuje wyłącznie instalację PV. Inne produkty będą dodawane później.
Raport PV będzie zawierać:
- moc instalacji PV — w `kWp`,
- datę zamontowania instalacji,
- produkcję dla wybranego roku — w `kWh`,
- wybór roku od `2020` do `2026`,
- procentowy wynik dla wybranego roku,
- całkowitą produkcję — w `kWh`,
- wybór: `wschód/zachód`, `południe`, `grunt`.

Jednostki `kWp` dla mocy i `kWh` dla produkcji są stałe na poziomie aplikacji.
Agent nie wybiera jednostek i nie musi dopisywać ich ręcznie.
Dane raportu będą wpisywane ręcznie przez agenta i przypisane do danego kontaktu.
Nie wymagamy uzupełniania produkcji dla wszystkich lat po kolei; wystarczy wybrany rok.
Agent odpowiada za wpisane wartości. Nie wdrażamy rozróżniania niepełnych lat ani obsługi rozbudowy instalacji.
Moc instalacji jest jedną wartością wpisywaną ręcznie przez agenta w `kWp`.

### Obliczenie wyniku produkcji
Punktem odniesienia jest `1000 kWh` rocznej produkcji na `1 kWp` mocy instalacji, co oznacza `100%`.
Wzór: `wynik [%] = produkcja w wybranym roku [kWh] / (moc instalacji [kWp] × 1000) × 100`.
Przykłady dla instalacji `10 kWp`:
- produkcja `10 000 kWh` w wybranym roku daje `100%`,
- produkcja `12 000 kWh` w wybranym roku daje `120%`.
Wynik dotyczy produkcji i roku wybranego w raporcie.

### Zakres raportu
Powyższy opis jest ustaleniem do wdrożenia, a nie potwierdzeniem istniejącej funkcji.
Najbliższy etap interfejsu obejmuje wyłącznie przycisk `Raport` dla kontaktów OZE, pod `Produktem`.
Okno z danymi, formularz i zapis danych zostaną wdrożone później.
Docelowo agent będzie mógł wybrać `Dodaj raport` z przywróconego menu trzech pionowych kropek na kafelku kontaktu.
Tego menu ani akcji dodawania raportu teraz nie przywracamy i nie wdrażamy.
Obecna zmiana dotyczy wyłącznie zapisania ustaleń w dokumentacji; nie zmienia aplikacji ani bazy danych.

## Dodaj kontakt
Ikona ma kolor appTextSecondary (#777060), bez tla i obramowania. Prawa krawedz pola ikony 24 jest odsunieta o 20 od krawedzi bezpiecznego obszaru ekranu, zgodnie z kafelkami: przycisk 48, wewnetrzny padding 12 i zewnetrzny prawy odstep 8. Obszar dotyku pozostaje 48x48.
Dodawanie kontaktu jest dostepne przez ikone uzytkownika z plusem (`person_add_alt_1_rounded`) w prawym gornym rogu paska aplikacji, widoczna tylko w sekcji Kontakty. Ikona otwiera dotychczasowy formularz; zapis odswieza liste. Dotyczy rowniez pustej listy kontaktow.

Akcja Dodaj kontakt tworzy rekord ze statusem `contact`.
Kontakt powinien miec przynajmniej jedna informacje rozpoznawcza:
- dane kontaktu,
- telefon,
- adres,
- notatke.

To jest zwykly kontakt, a nie umowione spotkanie.

## Umow spotkanie
Akcja Umow spotkanie tworzy rekord ze statusem `scheduled_meeting`.
Umowione spotkanie musi miec:
- dane kontaktu,
- adres,
- date,
- godzine.

Telefon nie jest wymagany.
Umowione spotkania sa pokazywane na Dashboardzie w sekcji Umowione spotkania.
Nie sa pokazywane jako zwykle kontakty w sekcji zebranych kontaktow.

## Obsługa kafelka kontaktu
Kliknięcie kafelka otwiera szczegóły kontaktu.
Obok nazwy kontaktu, w tym samym wierszu kafelka, wyświetlany jest numer telefonu, jeśli został wpisany.
Kafelek kontaktu nie obsługuje przesuwania w lewo ani w prawo.
Długie przytrzymanie nie uruchamia żadnej akcji; tryb zaznaczania kontaktów jest usunięty.
Podstawową akcją kafelka jest otwarcie szczegółów kontaktu.
Edycja danych jest dostępna w szczegółach kontaktu.
Zasady dotyczą zwykłych kontaktów w sekcji Kontakty i na Dashboardzie.
Obsługa kafelków umówionych spotkań pozostaje osobna.

## Etap systemowy
Kontakt ma ukryty etap systemowy, który decyduje o miejscu rekordu w aplikacji:
- `Kontakt`,
- `Umówione`.

Ten etap nie jest widoczny dla użytkownika jako status.
Nie pokazujemy agentowi pola `Status`, ikon statusu, pilli statusu ani listy statusów.
Agent pracuje na sekcjach i akcjach, a aplikacja sama zapisuje etap techniczny w tle.

Przykład:
- dodanie kontaktu tworzy rekord w etapie `Kontakt`,
- umówienie spotkania przenosi rekord do etapu `Umówione`,
- spisana umowa zapisuje wynik spotkania na istniejącym kontakcie.

## Typy kontaktu
Typy kontaktu są osobną warstwą od etapu systemowego i działają jak tagi/karteczki.
Jeden kontakt może mieć dokładnie jeden aktywny typ, np. `karteczki`, `VOTUM` albo `świadczenia zdrowotne`.

Typy kontaktu nie mają kolorów.
W kafelku kontaktu w sekcji Kontakty aplikacja pokazuje nazwy przypisanych typów jako zwykły tekst.
Nazwy typów pomagają agentowi zrozumieć temat kontaktu, ale nie określają jego jakości.
Typy kontaktu nie mają osobnej wagi liczbowej.
Ich priorytet wynika wyłącznie z kolejności ustawionej przez agenta w Ustawieniach.
Agent może przeciągać typy kontaktu między sobą, a typ ustawiony najwyżej pojawia się jako pierwszy na listach wyboru.

Pełne nazwy typów są widoczne dopiero po wejściu w szczegóły kontaktu.
W szczegółach kontaktu nazwy typów są pokazywane pod przyciskami `Nawiguj` i `Zadzwoń`.
W szczegółach kontaktu agent widzi aktywny typ oraz mały przycisk `+`, jeśli typ nie został jeszcze wybrany.
Kliknięcie `+` otwiera listę typów utworzonych w ustawieniach, np. `karteczki`, `VOTUM`, `PRO-NETWORK`, `dotacja`.
Agent może wybrać jeden typ kontaktu.
Wybranie innego typu zastępuje poprzedni.
Dłuższe przytrzymanie aktywnego typu kontaktu ponownie otwiera listę wyboru typu.
W liście wyboru typu przy każdym typie jest ołówek do szybkiej edycji nazwy.
Po kliknięciu ołówka nazwa jest edytowana w tym samym kafelku.
Ołówek zmienia się wtedy w ptaszek, a kliknięcie ptaszka zapisuje nazwę.
Ptaszek nie jest używany jako oznaczenie wybranego typu.
Zmiana nazwy typu aktualizuje tę nazwę wszędzie, gdzie typ jest używany.
Zmiana typów zapisuje się automatycznie, bez klikania `Zapisz zmiany`.

Typy kontaktu nie są pokazywane w sekcji Umówione spotkania.
Formularz `Dodaj kontakt` nie pokazuje pola typu kontaktu.
Typ przypisuje się dopiero po utworzeniu kontaktu, z kafelka albo ze szczegółów kontaktu.

## Ikona kontaktu
Kazdy kontakt zachowuje losowany lub wybrany symbol. Wyswietlany kolor symbolu i kafelka wynika z kategorii produktu: OZE #5D8D3D, Odszkodowania #344563, Świadczenia zdrowotne #168B8A. Brak rozpoznanej kategorii oznacza neutralny #777060. Kolory zapisane przy ikonach nie nadpisuja tej reguly; nie usuwamy ich z danych.
Katalog zawiera 100 gotowych ikon Material Icons z polskimi nazwami.
Paleta zawiera 12 barw, każda z 5 odcieniami.
Na liscie Kontaktow symbol obok nazwy pozostaje ukryty; jest dostepny w szczegolach.
W formularzu dodawania i w szczegółach kontaktu wybór otwiera okno z podglądem, ikonami i kolorami.
Zmiana wymaga zatwierdzenia przyciskiem `Zapisz ikonę`; anulowanie niczego nie zapisuje.
Nowy kontakt otrzymuje losowy symbol i kolor raz, podczas tworzenia.
Istniejące kontakty bez ikony otrzymują stały zestaw przy pierwszym odczycie; zapis odbywa się w tle.
Do czasu zapisu, również bez internetu, ten sam identyfikator kontaktu daje ten sam zestaw.
Wcześniej przypisane symbole i kolory są zachowane podczas przejścia na nowy system.
Wygląd jest zapisany w `contacts.custom_data.contact_icon`: `icon`, `color`, `source`.
Wybór ręczny ma źródło `manual`, losowy `random`, przeniesiony `legacy`.
Symbol i kolor nie opisują charakteru klienta i nie zmieniają etapu pracy ani statystyk.

## Do przeczekania
Kontakt może zostać oznaczony jako `Do przeczekania`.
To oznacza, że nie jest kontaktem na teraz i nie powinien mieszać się z aktywną rotacją kontaktów.

W kafelku kontaktu taki kontakt ma ikonę czasu w prawym górnym rogu, na wysokości typów kontaktu.
W sekcji Kontakty kontakty `Do przeczekania` są pokazane na samym dole w osobnej grupie.

Nie traktujemy tego jako powiadomienia.
To jest spokojny znacznik odkładania kontaktu na później.
W szczegółach kontaktu `Do przeczekania` jest małą ikoną czasu: przygaszoną, gdy nieaktywna, i ciemną, gdy aktywna.

## Spotkanie
Spotkanie zaczyna sie jako `scheduled_meeting`.
W szczegółach umówionego spotkania agent widzi cztery szybkie kwadraty akcji w jednym rzędzie:
- Spisana umowa - zielony kwadrat z ptaszkiem
- Nie sprzedane - żółty kwadrat z trójkątem ostrzegawczym
- Przełożone - niebieski kwadrat ze strzałką w bok
- Nieodbyte - spotkanie się nie odbyło

`Spisana umowa` kończy aktywny cykl kontaktu i zapisuje wynik w statystykach.
Nie sprzedane pyta najpierw o powód, a potem o wnioski na przyszłość. Po tym agent wybiera `Zapamiętaj spotkanie` albo `Wróć do kontaktów`.
`Czeka na decyzję` nie jest osobnym przyciskiem. Jest powodem w akcji `Nie sprzedane`, żeby agent nie traktował czekania jako samodzielnego wyniku spotkania.
Po wyborze powodu `Czeka na decyzję` aplikacja wymaga ustawienia terminu powrotu do klienta.
Przełożone pyta o nowy termin. Jeśli termin jest znany, spotkanie zostaje w Umówionych spotkaniach z nową datą. Jeśli termin nie jest znany, rekord wraca do Kontaktów bez tworzenia widocznego statusu.
Nieodbyte pyta `Przekładamy?`. Jeśli tak, agent wybiera nowy termin umówionego spotkania. Jeśli nie, aplikacja pyta `Co robimy?` i agent wybiera `Usuń` albo `Zapamiętaj spotkanie`.

Nieodbyte spotkanie, np. klient nie odebrał telefonu, nie jest tym samym co `Niezainteresowany`.
Niezainteresowany / brak kontaktu / zła relacja może być usuwany, bo taki kontakt nie powinien zaśmiecać pracy agenta.

## Przelozone
`postponed` oznacza przelozone spotkanie.
To nadal jest mechanika spotkania, a nie nowy typ kontaktu.
Przelozenie nie powinno dublowac wyniku leada dla tego samego kontaktu.

## Archiwum
Rekordy usuwane z aktywnej pracy powinny trafić do archiwum w Ustawieniach.
Archiwum w Ustawieniach ma pokazywać elementy zdjęte z bieżących widoków pracy:
- umówione spotkania bez wybranego wyniku,
- kontakty wymagające dalszej decyzji,
- inne rekordy, które agent usuwa z aktywnych widoków.
# Dwa widoki kontaktów

W górnym pasku dostępny jest przełącznik arkusz/karty. Domyślnym widokiem po wejściu jest arkusz. Karty wyświetlane są w dwóch równych kolumnach, również w pionie, i przewijane pionowo. Przełączenie nie zmienia filtrów ani sortowania. Karty pokazują nazwę oraz ikony i wartości telefonu, adresu, produktu, zapisanego terminu i pełnej notatki, bez powtarzania podpisów pól. Wysokość karty wynika z treści; nie ma limitu trzech linii ani rezerwowania pustego miejsca. Pełne przeniesienie edycji i pozostałych funkcji dawnego widoku szczegółowego nie jest jeszcze wdrożone; dotychczasowy kod szczegółów pozostaje zachowany.
