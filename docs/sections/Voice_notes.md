# Glosowki na Dashboardzie

Ustalenia z 2026-11-11:

- Obowiazkowa sekcja Glosowki, domyslnie pierwsza na Dashboardzie.
- Maksymalnie 5 nagran na agenta, kazde do 10 sekund rzeczywistego dzwieku.
- Mikrofon rozpoczyna nagrywanie po zgodzie systemowej. Pasek pokazuje rzeczywista amplitude glosu. Pauza pozwala wznowic; czerwony kwadrat STOP konczy i zapisuje.
- Limit czasu jest liczony z odebranych probek PCM. W czasie pauzy nie zbieramy probek. Po osiagnieciu limitu nagranie automatycznie sie zapisuje.
- Najnowsza glosowka jest pierwsza. Po prawej pokazujemy mala date i godzine utworzenia; nie wyswietlamy dlugosci nagrania.
- Odtwarzanie, pauza i przewijanie po fali dzwieku. Jednoczesnie odtwarzamy jedna glosowke; nagrywanie zatrzymuje odtwarzanie.
- Przesuniecie w lewo pokazuje czerwone usuwanie; przed usunieciem jest potwierdzenie. Usuwamy zarowno plik, jak i rekord nagrania.
- Wyjscie z aplikacji do tla albo opuszczenie Dashboardu konczy i zapisuje nagranie. Nagrywanie nie dziala w tle.
- Normalne zdarzenie przejscia w tlo nie jest gwarancja obslugi wymuszonego zabicia procesu przez system. Nie obiecujemy odzyskania dzwieku po awarii procesu w trakcie nagrywania.

## Dane i bezpieczenstwo

Pliki WAV trafiaja do prywatnego bucketa `dashboard-voice-notes`. Metadane, czas utworzenia i probki fali sa w `public.dashboard_voice_notes`. RLS izoluje dane wedlug `agent_id = auth.uid()`. Dostep odtwarzacza do zdalnego pliku odbywa sie przez krotkotrwaly podpisany URL, nie publiczny link.

Limit 5 rekordow jest sprawdzany w triggerze PostgreSQL z blokada per agent; obejmuje rowniez rekordy oczekujace na plik i rownoczesne zapisy z kilku urzadzen. Baza ogranicza `duration_ms` do 10000; aplikacja ogranicza rzeczywisty plik do 160000 probek mono 16 kHz. Bucket przyjmuje tylko WAV i maksymalnie 330000 bajtow. Zmiana wlasciciela rekordu jest zabroniona.

Przed wysylka plik i metadane sa zapisywane w trwalym katalogu aplikacji i preferencjach konkretnego agenta. To kopia do ponowienia wysylki, a nie docelowy lokalny tryb przechowywania. Bledna wysylka nie usuwa kopii. Powrot do aplikacji lub Ponow ponawia wysylke. Po potwierdzonym zapisie w Supabase kopia lokalna jest usuwana. Konto innego agenta nie moze wyslac ani odtworzyc tych plikow.

Ukrycie sekcji nie usuwa danych; aktualnie Glosowki i Umowione spotkania sa obowiazkowe, wiec nie maja przelacznika w Ustawienia -> Ekran glowny. Lista obowiazkowych sekcji jest centralnie zdefiniowana jako `_requiredDashboardSections`. Starsze zapisane ustawienia nie moga ich ukryc.

## Uruchomienie

1. Wykonac w SQL Editorze projektu Supabase `docs/sql/migrations/20261111_dashboard_voice_notes.sql`. Migracja dodaje nowa tabele, trigger, prywatny bucket i polityki; nie zmienia kontaktow ani spotkan.
2. Zbudowac i uruchomic aplikacje ponownie. Nowe natywne pakiety `record` i `just_audio` oraz zgoda na mikrofon nie sa instalowane samym hot reload.
3. Sprawdzic na fizycznym telefonie zgode i odmowe mikrofonu, pauze/wznowienie, STOP, automatyczny zapis po 10 s, tlo, odtwarzanie, przewijanie i usuwanie. Sprawdzic izolacje na dwoch kontach i limit przy dwoch urzadzeniach.

Brak migracji jest prezentowany jako blad wczytania sekcji, a nagrywanie pozostaje wtedy niedostepne. Migracja nie jest wykonywana automatycznie przez aplikacje.

Natywne nagrywanie: https://pub.dev/packages/record

Odtwarzanie: https://pub.dev/packages/just_audio

Kodowanie WAV: https://pub.dev/packages/wav
