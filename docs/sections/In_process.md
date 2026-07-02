# In Process

Ten plik jest źródłem prawdy dla sekcji W realizacji.
Opisuje mechanizmy, funkcje i zachowania spraw po podpisaniu umowy.
Wygląd kolejki i kafelków W realizacji opisują dodatkowo `docs/appereance/UX_UI.md` oraz `docs/appereance/design.md`.

## Nazwa sekcji
Robocza i zaakceptowana nazwa sekcji: W realizacji.
Sekcja W realizacji zastępuje wcześniejszą nazwę W realizacji.

## Rola sekcji
W realizacji nie jest klasyczną listą wszystkich klientów ani zwykłym CRM klientów.
Jest to kolejka aktywnych spraw po podpisaniu umowy:
- przed montażem
- w trakcie procesu
- w trakcie montażu
- na innym aktywnym etapie realizacji

Aplikacja ma służyć głównie do zarządzania procesami, a nie tylko do przechowywania listy klientów.

## Kiedy kontakt trafia do W realizacji
Kontakt trafia do W realizacji dopiero po decyzji agenta.
Nie dzieje się to automatycznie po samej zmianie statusu.

Po przeniesieniu kontaktu do W realizacji aplikacja tworzy albo aktualizuje rekord sprawy realizacyjnej w osobnej tabeli.
Kontakt znika z aktywnej listy Kontakty.

Minimalne dane wymagane przy dodaniu do W realizacji:
- dane kontaktu
- adres
- numer telefonu

Wyjątek: kontrolowany import historycznych albo zewnętrznych danych może dodać sprawę bez telefonu albo pełnego adresu, jeśli agent ma uzupełnić te dane później w aplikacji.

## Pojęcia używane zamiennie
W kontekście W realizacji pojęcia mogą być używane zamiennie, jeśli odnoszą się do rekordu po podpisaniu umowy:
- klient
- sprawa realizacyjna
- kontakt ze spisaną umową
- klient w trakcie realizacji

## Dane sprawy W realizacji
Sprawa W realizacji powinna zawierać co najmniej:
- dane klienta
- adres zamieszkania
- numer telefonu
- produkt
- kwota realizacji
- data podpisania umowy
- status / etap realizacji
- typ klienta / forma płatności

Typ klienta / forma płatności:
- gotówkowy
- na raty

Agent może zmienić typ klienta / formę płatności w szczegółach sprawy W realizacji.
Szczegółowy widok realizacji pokazuje lekkie dane sprawy w trybie podglądu.
Na obecnym etapie nie pokazujemy w szczegółach realizacji ciężkich danych umowy, takich jak numer umowy, dokładne kwoty, prowizja, dokumenty albo rozbudowany opis procesu.
Edycja podstawowych danych sprawy jest dostępna dopiero po kliknięciu ikony ołówka w prawym górnym rogu.

Przy przenoszeniu spotkania do W realizacji aplikacja pokazuje krótki popup z pytaniami:
- Gotówka czy Finansowanie,
- jaka kwota,
- czy adres spotkania jest adresem montażu,
- jeśli nie, agent wpisuje adres montażu,
- jaki produkt,
- agent może wybrać produkt z listy albo wpisać własny,
- jaki etap startowy realizacji.

Popup ma strzałkę w lewym górnym rogu, która wraca do poprzedniego pytania.

## Umowa
Na obecnym etapie nie budujemy pełnej zakładki umowy w szczegółach realizacji.
Agent po sprzedaży ma jedynie szybko przenieść spotkanie do W realizacji i odpowiedzieć na kilka pytań w popupie.

Pola takie jak:
- numer umowy
- prowizja agenta
- dokładna rozpiska netto / brutto
- dokumenty umowy
- rozbudowany opis procesu

są odłożone na później i nie powinny obciążać bieżącego widoku W realizacji.

## Płatność i sposób realizacji
Pole "Sposób realizacji" może mieć wartości:
- Gotówka
- Finansowanie

W popupie przenoszenia do W realizacji agent wybiera tylko jedną z tych opcji i podaje kwotę.
Nie dodajemy teraz rozpiski płatności 50/50, etapów płatności ani dokumentów finansowania.

## Dokumenty i zdjęcia
Dokumenty i zdjęcia w W realizacji są odłożone na później.
Aktualna wersja nie wymaga od agenta dodawania plików po sprzedaży.

W szczegółach realizacji widoczne są lekkie sekcje:
- Dane realizacji
- Adresy
- Etap realizacji
- Historia zdarzeń realizacji

## Etapy realizacji
Każdy produkt / sprawa w W realizacji ma etapy realizacji.
Po przeniesieniu kontaktu do W realizacji system automatycznie przypisuje etap 1: Spisana umowa.

Etapy:
1. Spisana umowa
2. Po finansowaniu albo Wpłacona zaliczka
3. Po telefonie powitalnym
4. W trakcie umawiania montażu
5. W trakcie montażu
6. Zamontowany albo Po montażu
7. Zgłoszony do ZEI
8. Przyznana dotacja

Etap 2 zależy od typu klienta:
- klient na raty: Finansowanie / Po finansowaniu
- klient gotówkowy: Wpłacona zaliczka

## Historia etapów
Agent ma widzieć, na jakim etapie jest sprawa oraz jaki etap był wcześniej.
W szczegółach sprawy W realizacji agent ma widzieć historię zmian etapów/statusów z dokładną datą i godziną zmiany.
W szczegółach sprawy W realizacji wybór etapu ma być widoczny od razu, bez wchodzenia w tryb pełnej edycji danych klienta.
Etap nie jest wybierany zwykłym inputem.
Etap jest wybierany z osi procesu z kółkami po lewej stronie, podobnie jak w kafelku realizacji na liście.
Kliknięcie danego kółka / wiersza etapu zapisuje etap realizacji.
Kafelek etapów jest przewijany w środku góra-dół.
Aktualny etap ma największą kropkę i najmocniejszą typografię.
Etap poprzedni jest mniejszy, a pod aktualnym etapem widoczne są następne kroki procesu.
W szczegółach realizacji nie ma przycisku `Wróć do spotkań`.
W prawym górnym rogu szczegółów realizacji jest przycisk ołówka do edycji danych oraz przycisk `X`, który zamyka popup w dół.
Na dole szczegółów realizacji jest `Historia zdarzeń realizacji`, analogicznie do historii zdarzeń kontaktu.

## Status Spad
Status Spad oznacza klienta, który po podpisaniu umowy i dodaniu do W realizacji rezygnuje.
Taki klient nadal liczy się jako dodany klient, ale dodatkowo zasila statystykę spadów.
Przy statusie Spad można dodać uwagę / notatkę do klienta.

Klient ze statusem Spad zostaje obsługiwany w ramach W realizacji albo późniejszego osobnego przepływu zamykania spraw.

## Zakończone realizacje
Po zakończeniu procesu, na przykład po montażu i domknięciu zgłoszeń, klient nie powinien dominować głównej listy W realizacji.
Zakończone realizacje powinny być dostępne niżej albo w osobnym, mniej eksponowanym miejscu aplikacji.
W sekcji ostatnich/zakończonych realizacji ma być dostępny napis `Przywróć`.
Kliknięcie `Przywróć` przenosi sprawę z powrotem do aktywnej kolejki realizacji.
W Ustawieniach w sekcji `Historia` ma istnieć `Historia realizacji`.
Pokazuje ona zakończone albo ukryte kontakty/sprawy, które były w W realizacji.
Z tego miejsca agent może przywrócić realizację bez tworzenia nowego umówionego spotkania, żeby nie zawyżać statystyk.
Po przywróceniu realizacja znika z `Historii realizacji` i wraca do aktywnej kolejki `W realizacji`.

## Notatki
Uwagi / notatki nie są wspólnym polem kontaktu i realizacji.
Na ten moment uwagi / notatki występują przy kontaktach, a nie w W realizacji.
Wyjątkiem może być obsługa statusu Spad, gdzie agent może dopisać uwagę / notatkę.

## Relacja z Kontaktami
W zakładce W realizacji nie ma akcji powrotu sprawy do Kontaktów.
Jeżeli agent pomylił się przy przeniesieniu, klient powinien zostać usunięty i ewentualnie dodany ponownie jako nowy kontakt.

Jeżeli agent uzupełnia albo zmienia numer telefonu, aplikacja powinna sprawdzać duplikaty tylko w danych tego samego agenta / użytkownika.
Gdy numer już istnieje, aplikacja powinna pokazać powiadomienie i zapytać, co zrobić z konfliktem:
- zostawić duplikat,
- zamienić dane,
- usunąć bieżący wpis i zostawić istniejący.

## Relacja ze Statystyką
Dodanie do W realizacji zasila statystykę spraw dodanych po spisanej umowie.
Spisana umowa nie jest statusem kontaktu.
Spisana umowa jest statusem realizacji po dodaniu do W realizacji.

Spad liczymy jako konwersję:
`(spisana umowa -> W realizacji) / status Spad`

Wynik pokazujemy procentowo.

## Supabase
Na etapie projektowania i zmian UI nie wykonujemy automatycznie migracji ani nadpisywania danych w Supabase.
Zmiany nazw, statusów i struktury bazy danych wymagają osobnej zgody użytkownika.
