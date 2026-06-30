# Planowanie pracy

Ten plik opisuje planowanie miesiaca, tygodnia i dnia.
Planowanie miesiaca nie jest osobna sekcja w dolnej nawigacji.
Miesieczny kalendarz celu ma byc czescia sekcji Statystyka, bo sluzy do przeliczania celu i porownania planu z wykonaniem.
Szczegoly kalendarza celu sa opisane w `docs/sections/Statistics.md`.

## Rola sekcji

Planowanie pracy ma pomagac agentowi zaplanowac wynik przed rozpoczeciem pracy.
Nie chodzi tylko o zwykly kalendarz.
Chodzi o narzedzie, w ktorym agent moze rozpisac plan:

- ile spotkan chce umowic
- ile spotkan chce odbyc
- jak wyglada plan dnia
- jak wyglada plan tygodnia
- jak wyglada plan miesiaca

Sekcja moze byc uzywana takze w relacji agent-manager.
Przyklad: menadzer prosi agenta, zeby zaplanowal miesiac, a agent uklada plan w aplikacji i wysyla zrzut ekranu.

## Status

Nie projektujemy osobnej sekcji Planowanie.
Miesieczny kalendarz celu trafia do Statystyki.
Ustawienia przechowuja domyslny cel dnia leadowego i przelicznik 9/4/1.
Dashboard nadal odpowiada za biezaca realizacje dnia.

## Widoki

Docelowo sekcja moze miec trzy poziomy:

- miesiac
- tydzien
- dzien

## Widok miesiaca

Widok miesiaca powinien pokazywac dni w formie kalendarza.
Agent zaznacza w nim dni leadowe i dni sprzedazowe.

Kalendarz liczy:

- planowana liczbe umowionych spotkan
- planowana liczbe odbytych spotkan
- planowana liczbe umow do podpisania

Podstawowy przelicznik to 9/4/1:
- 9 umowionych spotkan
- 4 odbyte spotkania
- 1 spisana umowa

Przyklad:
- 9 dni leadowych w miesiacu
- 9 umowionych spotkan na dzien leadowy
- 81 umowionych spotkan w planie miesiaca
- 36 odbytych spotkan
- 9 spisanych umow

Agent moze recznie zmienic wynikowy cel miesieczny, np. wpisac 8 spisanych umow.
Aplikacja przelicza wtedy wstecz wymagane odbyte i umowione spotkania:
- 8 spisanych umow
- 32 odbyte spotkania
- 72 umowione spotkania

Widok miesiaca moze sluzyc do wyslania menadzerowi jako zrzut ekranu.
Dlatego powinien byc czytelny, estetyczny i latwy do pokazania poza aplikacja.

## Widok tygodnia

Widok tygodnia powinien pokazac plan na poszczegolne dni tygodnia.
Moze byc bardziej szczegolowy niz miesiac.

Przykladowe dane:

- ile spotkan agent chce umowic danego dnia
- ile spotkan agent chce odbyc danego dnia
- ktore dni sa leadowaniem
- ktore dni sa sprzedaza
- ktore dni sa organizacyjne albo wolne

## Widok dnia

Widok dnia powinien pomagac agentowi zaplanowac konkretna prace.
Moze pokazywac:

- cel dnia
- planowana liczbe spotkan
- planowana liczbe kontaktow
- czas w terenie
- notatke planistyczna

## Dane planowane a dane wykonane

Docelowo aplikacja powinna moc porownac plan z wykonaniem.

Przyklad:

- plan: 9 umowionych spotkan
- wykonanie: 7 umowionych spotkan
- roznica: -2

To moze byc pozniej powiazane z Dashboardem i Statystyka.

## Relacja z Dashboardem

Dashboard pokazuje aktualny wynik i biezaca prace.
Planowanie pokazuje zalozenia przed praca.

Te sekcje powinny sie uzupelniac:

- Planowanie: co agent zaklada
- Dashboard: co dzieje sie dzisiaj i w tym tygodniu
- Statystyka: co faktycznie zostalo wykonane

## Relacja z ustawieniami

W ustawieniach znajduja sie domyslne parametry kalkulatora:

- cel umowionych spotkan na dzien leadowy
- przelicznik umowione -> odbyte
- przelicznik odbyte -> spisane umowy

Konkretne dni miesiaca agent zaznacza w Statystyce, nie w Ustawieniach.

## Pytania do doprecyzowania

- Czy agent ma wpisywac tylko liczby, czy takze notatki?
- Czy plan miesiaca ma miec przycisk eksportu / udostepnienia, czy wystarczy zrzut ekranu telefonu?
- Czy manager docelowo ma widziec plan agenta w aplikacji, czy na razie tylko przez screen?
- Czy planowanie dotyczy tylko spotkan, czy tez czasu w terenie i liczby kontaktow?
