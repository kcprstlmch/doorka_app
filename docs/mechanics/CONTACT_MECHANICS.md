# Contact mechanics 1.3

Ten plik jest aktualnym zrodlem prawdy dla mechaniki kontaktow, spotkan i realizacji.
Nadpisuje poprzednia uproszczona mechanike 1.2.

## Glowna idea

Aplikacja ma byc dzienniczkiem i systemem prowadzenia handlowca przez zycie kontaktu.
Dodanie kontaktu do aplikacji oznacza jego ożywienie i rozpoczyna życie kontaktu w systemie.
Kolejne działania rozwijają ten kontakt w kierunku podpisania umowy; ożywienie nie wymaga wcześniejszej rozmowy.
Nie określamy jeszcze procentowego postępu za samo dodanie kontaktu.
Najwiekszy problem agenta to chaos w kontaktach, umowionych spotkaniach i realizacjach.
Aplikacja ma zarzadzac tym chaosem za agenta przez trzy ukryte etapy systemowe, sekcje i pytania.

Agent ma robic minimum:
- dodac kontakt albo spotkanie,
- odpowiadac na krotkie pytania aplikacji,
- przenosic rekord miedzy etapami wtedy, gdy faktycznie zmienia sie sytuacja.

Celem aplikacji jest zwiekszenie dochodu agenta przez lepsze pilnowanie leadow, spotkan i umow.

## Trzy ukryte statusy systemowe kontaktu

Kazdy lead/kontakt ma jeden z trzech glownych statusow systemowych:

1. `Kontakt`
2. `Umowione`
3. `W realizacji`

To jest rdzen calej aplikacji.
Te statusy nie sa widoczne dla uzytkownika jako pole, ikonka, pill ani lista wyboru.
Agent nie ma ich edytowac w Ustawieniach.

Status systemowy jest kierunkowskazem dla aplikacji:
- decyduje, w ktorej sekcji rekord jest widoczny,
- decyduje, jakie akcje aplikacja pokazuje agentowi,
- decyduje, jak rekord jest liczony w statystykach.

Widoczne sekcje aplikacji sa odbiciem tych trzech statusow:
- `Kontakt` -> sekcja Kontakty,
- `Umowione` -> sekcja Umowione spotkania,
- `W realizacji` -> sekcja W realizacji.

## Sekcje aplikacji

### 1. Kontakty / Zebrane leady

To pierwszy etap zycia kontaktu.
Trafiaja tu osoby, ktore agent pozyskal, ale nie sa jeszcze umowionym spotkaniem.

Przykladowy status techniczny:
- `contact`

Kontakt z tej sekcji moze przejsc tylko do:
- `Umowione spotkania`

Kontakt nie moze przejsc bezposrednio do `W realizacji`.
Najpierw musi stac sie umowionym spotkaniem.

### 2. Umowione spotkania

To drugi etap zycia kontaktu.
Kontakt trafia tu wtedy, gdy agent umowil spotkanie albo chce poprowadzic go jako spotkanie.

Przykladowy status techniczny:
- `scheduled_meeting`

Umowione spotkanie moze przejsc do:
- `Kontakty / Zebrane leady`
- `W realizacji`

Powrot do kontaktow jest potrzebny np. gdy klient odklada temat, nie jest gotowy albo trzeba wrocic do niego pozniej bez aktywnej realizacji.

### 3. W realizacji

To trzeci etap zycia kontaktu.
Kontakt trafia tu wtedy, gdy spotkanie zakonczylo sie realna szansa realizacji, podpisaniem umowy, sprawdzeniem zdolnosci kredytowej albo innym procesem, ktory trzeba doprowadzic dalej.

Przykladowa tabela obecna:
- `clients`

W realizacji moze przejsc do:
- `Umowione spotkania`

Nie przechodzimy bezposrednio z `W realizacji` do `Kontakty / Zebrane leady`.
Jesli realizacja z jakiegos powodu odpada albo trzeba wrocic do klienta za dlugi czas, rekord wraca najpierw do `Umowione spotkania`.

Przyklad:
Klient podpisal umowe, ale zachorowal i instalacja moze ruszyc dopiero za pol roku.
Wtedy agent moze cofnac rekord z `W realizacji` do `Umowione spotkania`, zeby kontakt nie zniknal z procesu.

## Dozwolone przejscia

Dozwolone:
- `Kontakty` -> `Umowione spotkania`
- `Umowione spotkania` -> `Kontakty`
- `Umowione spotkania` -> `W realizacji`
- `W realizacji` -> `Umowione spotkania`

Niedozwolone:
- `Kontakty` -> `W realizacji`
- `W realizacji` -> `Kontakty`

Powod:
Cykl zycia musi byc zachowany.
Lead najpierw musi stac sie spotkaniem, dopiero potem realizacja.
Realizacja wraca najpierw do spotkania, bo nadal dotyczy klienta, z ktorym trzeba ustalic dalszy proces.

## Rola aplikacji

Aplikacja nie ma byc tylko lista kontaktow.
Ma prowadzic agenta i podpowiadac, co zrobic z kontaktem na danym etapie.

Najwazniejsza funkcja aplikacji:
- zarzadzanie kontaktami zamiast agenta,
- prowadzenie przez trzy etapy systemowe,
- zadawanie prostych pytan,
- porzadkowanie cyklu zycia kontaktu,
- zmniejszenie liczby zgubionych leadow i spotkan.

## Typy uzytkownikow

Aplikacja docelowo powinna rozpoznawac typ uzytkownika i dostosowywac poziom prowadzenia.

Robocze typy:
- `Kozak` - doswiadczony agent, chce glownie szybkiego porzadkowania kontaktow.
- `Laik` - poczatkujacy agent, potrzebuje prowadzenia za reke i wielu podpowiedzi.
- `Menadzer` - osoba z duza liczba kontaktow, klientow, agentow i danych.
- `Agent terenowy` - praktyk, ktory chce prostego dzienniczka bez przeszkadzania w pracy.
- `Outsider` - osoba spoza OZE, ktora chce dopasowac aplikacje do swojego procesu.


## Statusy widoczne dla uzytkownika

Na tym etapie usuwamy z aplikacji widoczna warstwe statusow kontaktu.
Nie powinno byc dla agenta pola `Status`, ikon statusu, pilli statusu ani zarzadzania statusami w Ustawieniach.

W aplikacji zostaje tylko ukryty status systemowy opisany wyzej:
- `Kontakt`,
- `Umowione`,
- `W realizacji`.

Jesli w bazie istnieja stare pola typu `contacts.contact_status` albo stare opcje statusow, traktujemy je jako kompatybilnosc/historyczne dane, a nie jako aktualny UX.
Nie budujemy na nich widocznego interfejsu.

## Dashboard i szybkie akcje
Dashboard nie uruchamia juz osobnej sesji leadowania.
Nie ma aktywnego panelu, przycisku Start, pauzy ani licznika czasu pracy.

Pierwszym elementem Dashboardu jest kafelek szybkich akcji:
- Umow spotkanie,
- Dodaj kontakt,
- Dodaj wlasne.

Akcje sa dostepne od razu po wejsciu na Dashboard.
Mechanika ma wspierac szybkie dodanie inputu przez agenta bez wymagania rozpoczecia dnia albo pamietania o stoperze.

Typy kontaktu sa osobna warstwa od statusu i dzialaja jak tagi/karteczki.
Jeden kontakt moze miec dokladnie jeden aktywny typ, np. `PRO-NETWORK`, `VOTUM` albo `swiadczenia zdrowotne`.
Typy kontaktu nie maja kolorow.
Sa zwyklymi tekstowymi etykietami, np. `Panele z magazynem energii`, `Dofinansowanie`, `Swiadczenia zdrowotne`.
Typy kontaktu nie maja osobnej wagi liczbowej.
Ich priorytetem jest kolejnosc recznie ustawiona przez agenta w Ustawieniach.
Agent moze przeciagac kafelki typow kontaktu, a typ ustawiony najwyzej pojawia sie najwyzej na listach wyboru.
W kafelku kontaktu w lewym gornym rogu pokazywana jest nazwa typu kontaktu.
Typy kontaktu zajmuja lewa, szersza czesc gornego wiersza kafelka.
W kafelkach kontaktow nie pokazujemy ikon statusu.
Pelna nazwa typu jest tez widoczna po wejsciu w szczegoly kontaktu.
Typy kontaktu nie sa pokazywane w sekcji Umowione spotkania.

Formularz `Dodaj kontakt` nie zawiera wyboru typu kontaktu.
Najpierw agent dodaje kontakt jak najszybciej, a dopiero potem moze przypisac typ z kafelka albo szczegolow kontaktu.

Jakosc kontaktu jest osobna od typu i jest oznaczana gwiazdkami:
- 3 gwiazdki - TOP kontakt,
- 2 gwiazdki - mocny kontakt,
- 1 gwiazdka - sredni kontakt,
- 0 gwiazdek - slaby kontakt.

Gwiazki sa widoczne obok nazwy kontaktu.
W kafelku kontaktu pokazujemy tylko wypelnione gwiazdki.
Jesli kontakt ma 0 gwiazdek, nie pokazujemy pustych ikon.
Klikniecie gwiazdki w szczegolach kontaktu automatycznie zapisuje jakosc.

Stare statusy pomocnicze typu:
- `quick_contact`,
- `visit_required`

nie sa aktualnym rdzeniem mechaniki.
Moga byc mapowane do `contact`, jesli pojawiaja sie w starych danych.

Nie tworzymy osobnego statusu `Ustalic termin`.
Jesli trzeba ustalic termin, kontakt wraca do etapu `Kontakt`.

## SMS do klienta

Mechanika SMS ma byc narzedziem szybkiej komunikacji, a nie automatycznym systemem zgadywania sytuacji agenta.
Agent nie bedzie klikal `Rozpocznij spotkanie`, wiec aplikacja nie powinna opierac SMS-ow na tym, ze wie, kiedy spotkanie faktycznie trwa.

Zasady:
- aplikacja nie wysyla SMS-a automatycznie,
- aplikacja nie pokazuje automatycznego popupu przed kolejnym spotkaniem,
- agent sam wybiera akcje `Wyslij SMS`,
- aplikacja otwiera systemowa aplikacje SMS z gotowa trescia,
- agent sam klika systemowe `Wyslij`,
- tresc mozna ewentualnie edytowac juz w systemowej aplikacji SMS.

W szczegolach umowionego spotkania ma byc akcja `Wyslij SMS`.
Po kliknieciu aplikacja pokazuje liste szablonow SMS.
Po wyborze szablonu aplikacja otwiera systemowa aplikacje SMS do numeru klienta.

Szablony SMS:
- sa konfigurowane w Ustawieniach,
- należą do sekcji `Kontakty`,
- dzialaja podobnie jak typy i statusy kontaktow,
- agent moze dodac, edytowac i usunac szablon,
- szablon ma nazwe, np. `Spoznie sie`, `Nie przyjade`, `Oddzwonie`,
- szablon ma tresc wiadomosci.

Zmienne w szablonach, np. `{imie}`, `{godzina}`, `{agent}`, zostaja odlozone na pozniej.

Podpis agenta:
- w Ustawieniach ma byc globalny przelacznik `Dopisuj podpis do SMS`,
- nie kazdy agent musi chciec podpis,
- sam tekst podpisu zostaje do doprecyzowania pozniej.

Powiadomienia:
- widoczny dzwonek powiadomien usuwamy z aplikacji,
- aplikacja nie ma atakowac agenta popupami ani lista powiadomien,
- niedomkniete spotkania zostaja jako porzadkowa sekcja w Ustawieniach / Historii.

## Wynik umowionego spotkania

W szczegolach umowionego spotkania agent nie wybiera juz wyniku z dlugiej listy.
Zamiast tego widzi cztery kwadraty akcji obok siebie:

1. Sprzedane - zielony kwadrat z ptaszkiem.
2. Nie sprzedane - zolty kwadrat z trojkatem ostrzegawczym.
3. Przelozone - niebieski kwadrat ze strzalka w bok.
4. Nieodbyte - spotkanie sie nie odbylo, np. klient nie odebral telefonu albo nie bylo go na miejscu.

Znaczenie:
- Sprzedane prowadzi do przeniesienia do W realizacji. Aplikacja nie otwiera wtedy ciężkiego formularza umowy, tylko krótki popup z pytaniami: Gotówka / Finansowanie, kwota, adres montażu, produkt oraz etap startowy realizacji.
- Produkt można wybrać z listy albo wpisać własny. Etap startowy wybiera się z osi etapów, a nie z klasycznego inputu.
- Nie sprzedane uruchamia 2 kroki: powod jako pierwszy popup i wnioski na przyszlosc jako drugi popup. Potem agent wybiera, czy `Zapamietaj spotkanie`, czy `Wroc do kontaktow`.
- `Czeka na decyzje` nie jest osobnym przyciskiem, bo mogloby uczyc agenta, ze decyzji mozna biernie oczekiwac. Jest jednym z powodow w akcji `Nie sprzedane`.
- Jesli agent wybierze powod `Czeka na decyzje`, aplikacja wymaga terminu powrotu do klienta.
- Przelozone pyta o nowy termin. Jesli termin jest znany, zostaje Umowionym spotkaniem z nowa data. Jesli terminu nie ma, wraca do Kontaktow bez tworzenia widocznego statusu.
- Nieodbyte pyta: `Przekladamy?`.
  - Jesli tak, agent wybiera nowy termin umowionego spotkania.
  - Jesli nie, aplikacja pyta `Co robimy?` i agent wybiera: `Usun` albo `Zapamietaj spotkanie`.

Osobna sytuacja:
- Nieodbyte / klient nie odebral telefonu nie jest tym samym co Niezainteresowany.
- Niezainteresowany / brak kontaktu / zla relacja powinien byc usuwany, bo nie jest wart dalszego prowadzenia.

## Zapamietaj spotkanie

`Zapamietaj spotkanie` jest akcja zapisania historii spotkania, a nie aktywnym etapem pracy.
To lepsza nazwa niz `Archiwum spotkan`, bo agent zapisuje spotkanie po to, zeby miec z niego pamiec, powod i wnioski.

Do `Zapamietanych spotkan` trafiaja przede wszystkim:
- Nie sprzedane spotkania,
- spotkania z powodami i wnioskami na przyszlosc,
- spotkania, z ktorych agent chce sie uczyc,
- spotkania, ktore nie powinny wracac do aktywnych kontaktow.

Zapamietane spotkanie powinno przechowywac:
- dane kontaktu,
- date spotkania,
- typy kontaktu,
- wynik spotkania,
- powod braku sprzedazy,
- wnioski na przyszlosc,
- notatki agenta,
- informacje, czy spotkanie wynikalo np. z `karteczki`.

`Zapamietaj spotkanie` jest czym innym niz usuniecie kontaktu.
Usuniecie dotyczy kontaktow martwych, np. Niezainteresowany / brak kontaktu / zla energia.

## Archiwum

Archiwum w Ustawieniach przechowuje rekordy usuniete z aktywnej pracy.
Nie opiera sie juz na automatycznym domykaniu cyklu pracy.

Do archiwum trafiaja:
- umowione spotkania bez wyniku,
- kontakty bez dalszej decyzji,
- inne rekordy, ktore agent usuwa z aktywnych widokow.

Archiwum jest sekcja porzadkowa w Ustawieniach.
Nie jest glownym ekranem pracy agenta.

## Statystyki tygodniowe i organizacja pracy terenowej

To jest jedna z kluczowych zasad core aplikacji:
aplikacja musi rozrozniac date umowienia spotkania od daty samego spotkania.

Przyklad pracy:
- w poniedzialek 22 czerwca agent jest na leadach,
- umawia 7 spotkan na wtorek 23 czerwca,
- umawia 2 spotkania na czwartek 25 czerwca,
- wynik poniedzialkowego leadowania to 9 umowionych spotkan,
- mimo ze spotkania sa na wtorek i czwartek, licza sie jako umowione w poniedzialek, bo wtedy agent je pozyskal.

Jesli w srode agent znowu jest na leadach i umawia 7 spotkan na czwartek,
to wynik srodowego leadowania to 7 umowionych spotkan.
Na czwartek moze byc wtedy lacznie 11 spotkan do odbycia:
- 2 przeniesione/umowione juz w poniedzialek,
- 2 przelozone z wtorku,
- 7 nowych umowionych w srode.

Wniosek:
- wynik konkretnego dnia leadowania moze liczyc spotkania po dacie dodania/umowienia rekordu,
- kafelek tygodniowy Dashboardu `Umowione spotkania` liczy spotkania po dacie spotkania (`contact_date`), czyli ile spotkan przypada na dany tydzien,
- `Odbyte spotkania` licza sie po faktycznym wyniku spotkania,
- `Spisane umowy` licza sie po dacie podpisania umowy (`contract_signed_at`).

Tydzien statystyczny zaczyna sie zawsze w poniedzialek o 00:00.
Konczy sie przed kolejnym poniedzialkiem o 00:00.

Typ dnia pracy agent ustawia w kalendarzu w sekcji Statystyka.
Kalendarz, a nie Ustawienia, decyduje czy dany dzien jest dniem umawiania spotkan, dniem sprzedazowym, dniem mieszanym albo wolnym.

Dashboard tygodniowy ma pokazywac automatycznie:
- spisane umowy,
- odbyte spotkania,
- umowione spotkania.

Te liczby nie moga byc reczne.
Maja wynikac z danych zapisanych w aplikacji.
Nawet jesli na poczatku przeliczenie bedzie niedoskonale, kierunek musi byc taki, ze aplikacja sama liczy prace agenta z dat, etapow systemowych i zdarzen.

## Dziennik zdarzen kontaktu

Dziennik zdarzen kontaktu jest trwalym zapisem tego, co dzialo sie z kontaktem.
To jest fundament statystyk historycznych.

Aktualny etap systemowy kontaktu moze sie zmieniac wiele razy.
Kontakt moze zniknac z aktywnego widoku.
Moze wrocic do kontaktow, przejsc do umowionych spotkan, trafic do realizacji albo zostac ukryty.

Dlatego statystyki docelowo nie powinny opierac sie tylko na aktualnym stanie rekordu.
Prawda historyczna ma wynikac z tabeli `contact_events`.

Operacje porzadkujace kontakt nie moga nadpisywac statystyk.
Jesli aplikacja przenosi, kopiuje, wysyla, ukrywa, usuwa z aktywnego widoku albo scala kontakt w UX, to jest to operacja organizacyjna, a nie korekta historycznego wyniku.

Statystyki maja pozostac takie, jakie wynikaly z faktu dodania/umowienia/odbycia/spisania w danym czasie.
Pozniejsze przeniesienie zaleglych spotkan do sekcji `Umowione spotkania`, ukrycie w archiwum albo usuniecie z aktywnej pracy nie moze samo z siebie zmieniac liczby umowionych, odbytych ani spisanych.

Dziennik zapisuje zdarzenia takie jak:
- utworzono kontakt,
- zmieniono typ kontaktu,
- zmieniono etap systemowy,
- umowiono spotkanie,
- przelozono spotkanie,
- spotkanie niesprzedane,
- spotkanie nieodbyte,
- spisano umowe,
- kontakt usunieto z aktywnego widoku.

Zasada usuwania:
agent nie kasuje kontaktu permanentnie.
Istniejące ukrywanie kontaktu oznacza wyłączenie go z aktywnej pracy.
Kafelki kontaktów nie mają gestów przesuwania ani trybu zaznaczania.
Rekord zostaje w bazie, dostaje `archived_at`, a dziennik zapisuje zdarzenie `contact_hidden`.

Permanentne kasowanie danych moze wykonywac tylko admin na poziomie bazy albo osobnego panelu administracyjnego.

W szczegolach kontaktu na dole widoczna jest sekcja `Historia zdarzen kontaktu`.
Zbiorcza historia zdarzeń całej aplikacji w Ustawieniach i przywracanie akcji są planem na później; nie są częścią obecnego zakresu.

## Zasada projektowa

Nie projektujemy aplikacji jako zbioru przypadkowych statusow.
Projektujemy ja jako cykl zycia kontaktu, ktory ma pomagac agentowi zarabiac wiecej przez mniej zgubionych spraw.

## Opis kontaktu i historia zdarzen

Pole `contacts.note` jest jednym polem opisu:
- dla zwyklego kontaktu wyswietla sie jako `Opis kontaktu`,
- dla umowionego spotkania wyswietla sie jako `Opis spotkania`.

Opis pozostaje przy kontakcie, gdy spotkanie wraca do zwyklej rotacji kontaktow.
Historia zdarzen pokazuje tylko informacje operacyjne wazne dla agenta: umowienie,
przelozenie, nieodbyte spotkanie, wynik spotkania, przywrocenie i przejscie do realizacji.
Zwykle zmiany danych kontaktu, takie jak imie, telefon, adres albo automatyczny zapis,
nie powinny zasmiecac historii.

Kazde wazne zdarzenie moze miec osobna krotka notatke wyswietlana pod komunikatem
mniejsza czcionka. Wpis historii pokazuje date zdarzenia i czynność w jednym wierszu,
bez godziny. Notatka zdarzenia nie nadpisuje `Opis kontaktu` ani `Opis spotkania`.
