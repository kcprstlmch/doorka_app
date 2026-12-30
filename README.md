# Doorka

Doorka to aplikacja dla agentów sprzedaży bezpośredniej. Pomaga prowadzić kontakty, planować spotkania, zapisywać ich wyniki i śledzić statystyki.

## Główne obszary

- Dashboard z bieżącymi zadaniami i statystykami.
- Kontakty z widokiem listy, mapą i szczegółami kontaktu.
- Spotkania z datą, godziną i historią zdarzeń.
- Teren z mapą pracy agenta.
- Statystyka kontaktów, spotkań i spisanych umów.
- Spisane umowy są zapisywane przy kontakcie i uwzględniane w statystykach.
- Centrum wiedzy dla agenta.

## Model kontaktu

Każdy kontakt ma:

- dane podstawowe: imię i nazwisko, telefon oraz adres,
- kategorię, np. OZE lub Ubezpieczenia,
- tagi tworzone przez agenta,
- status wynikający z przebiegu kontaktu,
- źródło ustawiane automatycznie: `Teren`, `Baza` albo `Zimny lead`,
- historię zdarzeń.

Kategorie są wybierane podczas konfiguracji agenta. Tagi agent dodaje bezpośrednio przy kontakcie. Źródło kontaktu wynika ze sposobu dodania kontaktu i nie jest ręcznie zmieniane przez agenta.

## Statusy, filtry i sortowanie kontaktów

Kontakt ma status pokazujący, co aktualnie dzieje się w relacji z klientem. Status może oznaczać między innymi pierwszy kontakt, brak odebrania telefonu, umówiony przegląd, umówione spotkanie albo odbyte spotkanie.

W sekcji kontaktów agent może:

- filtrować kontakty, np. pokazać tylko kontakty ze statusem `Umówiony przegląd`,
- sortować kontakty według wybranej cechy, np. daty dodania, jakości kontaktu albo szansy sprzedaży.

Filtr odpowiada na pytanie, **które kontakty pokazać**. Sortowanie odpowiada na pytanie, **w jakiej kolejności je pokazać**.

## Import i eksport

Import i eksport kontaktów znajduje się w `Ustawienia -> Kontakty`.

Import obsługuje pliki CSV i XLSX. Podstawowe dane kontaktu to imię i nazwisko, telefon oraz adres. Dodatkowe kolumny są pokazywane agentowi do wyboru przed importem.

Import kontaktów nie zmienia statystyk ani historii istniejących kontaktów.

## Statystyki

Statystyki są liczone automatycznie zgodnie z działaniami agenta. Każdy nowy kontakt dodany przez formularz jest uwzględniany w statystykach, również po zapisie offline i synchronizacji. Umówienie spotkania zasila licznik umówionych spotkań; samo zaplanowanie kontaktu nie jest umówieniem spotkania. Nie ma ręcznej opcji wyłączania liczenia. „Spisana umowa” zapisuje wynik przy kontakcie i jest liczona raz.

## Dane i bezpieczeństwo

Kod aplikacji znajduje się w tym repozytorium. Dane aplikacji są przechowywane w Supabase. Kontakty, statystyki i historia są przypisane bezpośrednio do agenta. Dostęp innych agentów do tych danych jest zablokowany przez RLS.

Szczegółowe decyzje projektowe znajdują się w folderze `docs`.

## Mapy i Simple Routing

Mapy terenu i planera wyświetla flutter_map z kafelkami OpenStreetMap. Przejazdy oblicza Simple Routing (OSRM na danych OpenStreetMap) przez funkcję Supabase plan-route. Google Maps i Apple Maps służą do zewnętrznej nawigacji. [Konfiguracja map i działanie planera](docs/sections/RoutePlan.md).

## Ikony

[Tabler Outline](tool/icons/README.md) jest wspólnym katalogiem aplikacji i CRM. Podgląd otworzysz w [index.html](tool/icons/index.html).
