# Rozdzielenie kontaktu i spotkan

## Gotowe: model i zgodnosc ze starymi ekranami
- Termin i wynik sa wydzielone w MeetingDetails. Dotychczasowy Contact zachowuje nazwy pol i zgodnosc z obecnymi rekordami.
- Meeting ma wlasny identyfikator, powiazanie z kontaktem i osobne dane spotkania. Nie kopiuje telefonu ani adresu klienta.
- ContactMeetings pozwala przechowac wiele spotkan jednego kontaktu. Zmiana lub usuniecie jednego spotkania nie zmienia pozostalych ani danych kontaktu.
- Ocena jakosci, waznosc i notatka kontaktu pozostaja przy kontakcie. Nie przypisujemy historycznej wspolnej notatki arbitralnie do spotkania.
- Testy obejmuja wiele spotkan, zmiane danych kontaktu, przelozenie, usuniecie spotkania i zgodnosc starych pol.

## Gotowe: osobna warstwa zapisu i odczytu
- MeetingRepository zapisuje, odczytuje, edytuje i usuwa pojedyncze spotkania z projektowanej tabeli contact_meetings.
- Operacje sa ograniczone identyfikatorem agenta i kontaktu; aktualizacja i usuniecie dodatkowo identyfikatorem spotkania.
- Zapis nie modyfikuje tabeli contacts. Identyfikator spotkania nie zmienia sie przy ponowieniu, dzieki czemu nie powstaje druga kopia tego samego wpisu.
- Pusta godzina pozostaje pusta. Niepoprawne dane i bledy odczytu nie sa ukrywane jako pusta historia.
- Testy na symulowanym API obejmuja dwa spotkania jednego kontaktu, ponowny odczyt, edycje, usuniecie, inne konto, obcy kontakt i powtorzenie zapisu.
- Projekt SQL: docs/sql/migrations/20261111_contact_meetings_draft.sql. Zawiera klucz obcy, RLS, indeks i ochrone tozsamosci spotkania. Nie usuwa ani nie przenosi starych rekordow.

## Produkcja pozostaje bez zmian
Ekrany produkcyjne nadal korzystaja z dotychczasowego zapisu jednego terminu w kontakcie.
Nie wykonano migracji produkcji ani nie wdrozono tam nowej historii spotkan.

## Stan prac
Osobna aplikacja testowa, konfiguracja i skrypty zostaly usuniete na prosbe uzytkownika. Zachowano wczesniejszy model i repozytorium spotkan, niepodlaczone do produkcyjnych formularzy. Produkcyjnej bazy nie zmieniano. Zdalny projekt testowy nie zostal usuniety.
