# Statistics

Ten plik jest źródłem prawdy dla sekcji Statystyka.
Opisuje mechanizmy, funkcje i zachowania statystyk agenta.
Wygląd kafelków i przełączników statystyk opisują dodatkowo `docs/appereance/UX_UI.md` oraz `docs/appereance/design.md`.

## Rola sekcji
Statystyka jest jedną z najważniejszych sekcji aplikacji.
Praca w sprzedaży bezpośredniej opiera się na mierzeniu aktywności, skuteczności i konwersji.

Agent nie wpisuje statystyk ręcznie.
Statystyki mają być wyliczane automatycznie z danych źródłowych.

## Źródła danych
Statystyki korzystają z danych z:
- Kontaktów
- W realizacji
- Umówionych spotkań
- dziennika zdarzeń kontaktu
- raportów / podsumowań

Głównym źródłem danych jest Supabase.
W Supabase trzymane są dane klientów, kontaktów, statusów, raportów i statystyk przypisanych do poszczególnych agentów.

## Najważniejsze metryki na start
Najważniejsze statystyki na start:
- umówione spotkania
- odbyte spotkania
- spisane umowy
- sprawy dodane do W realizacji
- spady

Klasyczna statystyka sprzedaży bezpośredniej w OZE to 9/4/1:
- 9 umówionych spotkań
- 4 odbyte spotkania
- 1 spisana umowa

## Miesięczny kalendarz celu
W sekcji Statystyka powinien istnieć widok kalendarza miesiąca.
Nie jest to osobna sekcja planowania w dolnej nawigacji.
Kalendarz jest częścią Statystyki, bo jego główną rolą jest przeliczenie celu miesięcznego i porównanie planu z wykonaniem.

Agent może w kalendarzu miesiąca zaznaczyć:
- dni umawiania spotkań,
- dni sprzedażowe, czyli dni odbywania spotkań i spisywania umów,
- dni mieszane, gdzie agent tego samego dnia umawia spotkania i odbywa spotkania,
- dni wolne.

Kalendarz jest źródłem prawdy dla organizacji pracy agenta.
Nie ma osobnej sekcji ustawień `System pracy` ani ustawienia liczby cykli.
Agent klika dni w kalendarzu i sam oznacza typ pracy.

Kolory w kalendarzu:
- zielony: dzień umawiania spotkań,
- niebieski: dzień sprzedażowy,
- czarny: dzień mieszany,
- złoty znacznik/liczba: spisana umowa.

Na podstawie zaznaczonych dni aplikacja liczy miesięczny plan:
- plan umówionych spotkań,
- plan odbytych spotkań,
- plan spisanych umów.

Przykład:
- agent zaznacza w miesiącu 9 dni leadowych,
- domyślny cel dnia leadowego to 9 umówionych spotkań,
- plan miesiąca wynosi 81 umówionych spotkań,
- z przelicznika 9/4/1 wynika 36 odbytych spotkań,
- z przelicznika wynika 9 spisanych umów.

Jeżeli agent ręcznie zmieni miesięczny cel spisanych umów, aplikacja przelicza wstecz wymagane odbyte i umówione spotkania według tej samej proporcji.
Przykład:
- cel ręczny: 8 spisanych umów,
- wymagane odbyte spotkania: 32,
- wymagane umówione spotkania: 72.

Jeżeli agent ręcznie zmieni miesięczny cel umówionych spotkań albo odbytych spotkań, aplikacja również przelicza pozostałe wartości według proporcji 9/4/1.
Kalendarz ma więc działać jak prosty kalkulator celu, a nie jak ręczna tabela bez logiki.

## Plan a wykonanie
Kalendarz celu pokazuje plan.
Statystyki wykonania są nadal liczone automatycznie z danych źródłowych, czyli z kontaktów, umówionych spotkań i spraw w realizacji.

## Nienadpisywanie statystyk
Statystyki sa traktowane jako zapis faktow z danego dnia i okresu.

Operacje porzadkujace nie moga nadpisywac ani cofac statystyk.
Dotyczy to szczegolnie akcji:
- przenoszenie kontaktu miedzy sekcjami,
- kopiowanie kontaktu albo spotkania do innego widoku,
- wysylanie SMS albo wizytowki,
- usuwanie kontaktu z aktywnego widoku,
- ukrywanie kontaktu w archiwum,
- przenoszenie nierozliczonych spotkan do sekcji Umowione spotkania,
- scalanie duplikatow w widoku.

Jesli rekord zostal raz dodany do aplikacji i zasilil statystyke, pozniejsze porzadkowanie UX nie powinno zmieniac wyniku historycznego.

Statystyka moze zostac zmieniona tylko przez:
- dopisanie nowego faktycznego zdarzenia,
- jawna korekte historyczna wykonana jako osobna decyzja produktowa,
- migracje danych przygotowana specjalnie do naprawy statystyk.

Domyslna zasada: mechaniki aplikacji obsluguja prace agenta, ale nie przepisuja historii liczb.

Docelowo widok miesiąca powinien pokazywać obok siebie:
- plan,
- wykonanie,
- różnicę.

Przykład:
- plan: 81 umówionych spotkań,
- wykonanie: 64 umówione spotkania,
- różnica: -17.

## Spisana umowa
Spisana umowa liczy się w statystykach dopiero po dodaniu sprawy do W realizacji.
Spisana umowa nie jest statusem kontaktu.
Jest statusem realizacji po dodaniu do W realizacji.

## Spad
Spad liczymy jako konwersję:
`(spisana umowa -> W realizacji) / status Spad`

Wynik pokazujemy procentowo.
Spad oznacza klienta, który po podpisaniu umowy i dodaniu do W realizacji rezygnuje.

## Zakresy danych
Nad kafelkami statystyk znajduje się filtr zakresu danych:
- Łącznie
- Rok
- Miesiąc
- Tydzień
- Dzień

Tydzień w statystykach zaczyna się w poniedziałek.

## Kafelki statystyk
Ekran Statystyka jest oparty o przestawialne kafelki.
Kliknięcie kafelka otwiera szczegóły danej statystyki.

Na obecnym etapie kafelki pokazują:
- dodane kontakty
- umówione spotkania
- odbyte spotkania
- spisane umowy
- W realizacji

## Porównania okresów
Statystyki powinny umożliwiać porównanie aktualnego okresu z poprzednim.
Dashboard pokazuje skrót takiego porównania w kafelku "W tym tygodniu".

Raporty i podsumowania mogą pokazywać:
- poprzedni tydzień vs aktualny tydzień
- poprzedni miesiąc vs aktualny miesiąc

## Raporty
Raport zawiera:
- liczbę dodanych kontaktów
- liczbę umówionych spotkań
- liczbę podpisanych umów
- liczbę klientów dodanych do W realizacji
- liczbę spadów
- konwersję
- porównanie z poprzednim okresem

Automatyczne raporty e-mailowe zostają w zakresie funkcjonalnym aplikacji.
Szczegółowa organizacja ustawień raportów znajduje się w `docs/sections/Settings.md`.

## Późniejsze metryki
Na późniejszym etapie można dodać:
- średni czas spotkania sprzedażowego
- średni czas spotkania, gdzie klient jest zainteresowany
- statystyki jakościowe
- inne metryki skuteczności agenta

## Zasada
Na obecnym etapie ważniejszy jest sposób prezentacji statystyk niż finalna lista metryk.
