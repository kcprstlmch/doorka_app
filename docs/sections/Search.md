# Wyszukaj

Sekcja pod lupą dolnego menu służy do wyszukiwania danych bieżącego agenta.

- Pole Wyszukaj na górze; klawiatura otwiera się po wejściu.
- Wyniki aktualizują się podczas pisania po 200 ms przerwy.
- Grupy: Kontakty i Spotkania, z liczbami wyników.
- Wyniki pokazują kontakty i spotkania jedną kartą pod drugą.
- Wyszukiwanie obejmuje nazwy, telefony, adresy, produkty, terminy spotkań
  oraz notatki przypisane do kontaktów.
- Pasująca notatka pokazuje się na karcie właściciela, nie jako osobny wynik.
- Pasujące fragmenty widocznych danych karty mają żółte tło (kolor firmowy,
  krycie 65%). Podświetlenie ignoruje wielkość liter i polskie znaki oraz
  uwzględnia formatowanie numeru telefonu. Poza wyszukiwarką karty nie są
  podświetlane. Odstęp pionowy nagłówków grup wynosi 6 px z każdej strony.
- Polskie znaki i wielkość liter nie ograniczają wyszukiwania; numery telefonów
  są porównywane również bez spacji i separatorów.
- Uwzględniane są zapisane rekordy archiwalne i usunięte miękko, oznaczone
  jako Archiwum / usunięte. Fizycznie skasowanych rekordów nie można odczytać.

## Historia

Historia to ostatnie 20 klikniętych elementów, nie wpisanych zapytań.
Ponowne kliknięcie przenosi element na początek, bez duplikatu. Można usunąć
pojedynczą pozycję lub wyczyścić historię; nie usuwa to danych klientów.

Zapis lokalny SharedPreferences: global_search_history_v1_<agent_id>.
Przechowuje tylko identyfikatory rekordów. Nie synchronizuje się między
urządzeniami. Dane do wyświetlenia pobierane są z aktualnie dostępnych rekordów.

## Odczyt i obsługa błędów

Odczyt tabeli contacts ma filtr agent_id i podlega regułom dostępu
Supabase. Pobieranie odbywa się stronami po 500 rekordów, również dla archiwum.
Filtrowanie działa lokalnie po załadowaniu danych, nie wysyła każdego znaku
do serwera. Błąd odczytu pokazuje przycisk ponowienia. Zmiana konta usuwa
z pamięci wyniki poprzedniego użytkownika. Sama wyszukiwarka nie zmienia danych.
