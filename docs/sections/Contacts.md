# Contacts

Ten plik jest zrodlem prawdy dla sekcji Kontakty.
Opisuje aktualna, uproszczona mechanike kontaktow przed przeniesieniem do W realizacji.

## Rola sekcji
Kontakt jest prostym obiektem pracy agenta.
Agent moze:
- dodac kontakt,
- edytowac kontakt,
- umowic spotkanie,
- rozpoczac i rozliczyc spotkanie,
- usunac kontakt,
- przeniesc podpisana umowe do W realizacji.

## Podstawowe dane kontaktu
Kontakt moze zawierac:
- dane kontaktu,
- numer telefonu,
- adres,
- uwagi / notatki.

Notatka jest tylko tekstem wpisanym przez agenta.
Aplikacja nie dopisuje do notatki automatycznie danych kontaktowych.

## Dodaj kontakt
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

## Usun kontakt
Kontakt mozna usunac z listy.
Na Dashboardzie usuwanie kontaktu odbywa sie przez przesuniecie kafelka w lewo.

## Etap systemowy
Kontakt ma ukryty etap systemowy, który decyduje o miejscu rekordu w aplikacji:
- `Kontakt`,
- `Umówione`,
- `W realizacji`.

Ten etap nie jest widoczny dla użytkownika jako status.
Nie pokazujemy agentowi pola `Status`, ikon statusu, pilli statusu ani listy statusów.
Agent pracuje na sekcjach i akcjach, a aplikacja sama zapisuje etap techniczny w tle.

Przykład:
- dodanie kontaktu tworzy rekord w etapie `Kontakt`,
- umówienie spotkania przenosi rekord do etapu `Umówione`,
- sprzedane spotkanie przenosi rekord do etapu `W realizacji`.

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

## Jakość kontaktu
Jakość kontaktu jest oznaczana gwiazdkami obok nazwy kontaktu.
Nie jest inputem ani dropdownem.
W kafelku kontaktu aplikacja pokazuje tylko wypełnione gwiazdki.
Jeśli kontakt ma 0 gwiazdek, nie pokazujemy pustych gwiazdek.
W szczegółach kontaktu gwiazdki są klikalne i pozwalają ustawić jakość.

Skala:
- 3 gwiazdki - TOP kontakt,
- 2 gwiazdki - mocny kontakt,
- 1 gwiazdka - średni kontakt,
- 0 gwiazdek - słaby kontakt.

Zmiana liczby gwiazdek zapisuje się automatycznie.
Lista kontaktów sortuje kontakty najpierw po liczbie gwiazdek.
Kontakty z 3 gwiazdkami są najwyżej, potem 2, potem 1, potem 0.
W ramach tej samej liczby gwiazdek nowsze kontakty są wyżej.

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
- Sprzedane - zielony kwadrat z ptaszkiem
- Nie sprzedane - żółty kwadrat z trójkątem ostrzegawczym
- Przełożone - niebieski kwadrat ze strzałką w bok
- Nieodbyte - spotkanie się nie odbyło

Sprzedane może przenieść kontakt do W realizacji.
Nie sprzedane pyta najpierw o powód, a potem o wnioski na przyszłość. Po tym agent wybiera `Zapamiętaj spotkanie` albo `Wróć do kontaktów`.
`Czeka na decyzję` nie jest osobnym przyciskiem. Jest powodem w akcji `Nie sprzedane`, żeby agent nie traktował czekania jako samodzielnego wyniku spotkania.
Po wyborze powodu `Czeka na decyzję` aplikacja wymaga ustawienia terminu powrotu do klienta.
Przełożone pyta o nowy termin. Jeśli termin jest znany, spotkanie zostaje w Umówionych spotkaniach z nową datą. Jeśli termin nie jest znany, rekord wraca do Kontaktów z przypomnieniem/follow-upem, bez tworzenia widocznego statusu.
Nieodbyte pyta `Przekładamy?`. Jeśli tak, agent wybiera nowy termin umówionego spotkania. Jeśli nie, aplikacja pyta `Co robimy?` i agent wybiera `Usuń` albo `Zapamiętaj spotkanie`.

Nieodbyte spotkanie, np. klient nie odebrał telefonu, nie jest tym samym co `Niezainteresowany`.
Niezainteresowany / beton / zła relacja może być usuwany, bo taki kontakt nie powinien zaśmiecać pracy agenta.

## Przelozone
`postponed` oznacza przelozone spotkanie.
To nadal jest mechanika spotkania, a nie nowy typ kontaktu.
Przelozenie nie powinno dublowac wyniku leada dla tego samego kontaktu.

## Archiwum cyklu
Po zakończeniu cyklu pracy, np. kolejnego dnia, rekordy bez oznaczonego wyniku powinny trafić do archiwum w Ustawieniach.
Archiwum w Ustawieniach ma pokazywać elementy, które nie zostały domknięte w cyklu:
- umówione spotkania bez wybranego wyniku,
- kontakty wymagające dalszej decyzji,
- inne rekordy, których agent nie oznaczył w trakcie cyklu.
