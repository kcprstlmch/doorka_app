# Offline Sync

Ten plik przechowuje temat trybu offline odlozony na pozniejszy etap.

Docelowa zasada:
jezeli agent korzysta z aplikacji bez internetu, dane zapisane w tym czasie powinny zostac zachowane lokalnie.
Po ponownym polaczeniu z internetem aplikacja powinna zsynchronizowac zmiany zdalnie.

Na teraz aplikacja zaklada prace online.
Szczegoly techniczne trybu offline nie sa aktywnym zakresem wdrozenia.

## Ustalenia 2026-11-08 - plan, bez wdrozenia

- Offline przechowujemy kontakty wraz ze szczegolami, terminami i historia dzialan jako jeden zakres danych kontaktu.
- Dane przechowujemy w lokalnej bazie, ale wczytujemy tylko potrzebna czesc listy, mapy lub historii. Nie wczytujemy wszystkich kontaktow jednoczesnie do pamieci operacyjnej.
- Przy duzych bazach, np. 100 000 kontaktow, trzeba zmierzyc zajete miejsce i wydajnosc; nie zakladamy z gory, ze kazdy telefon sobie poradzi.
- Nowe kontakty i zmiany bez internetu zapisujemy trwale lokalnie. Nie umieszczamy niewyslanych zmian w pamieci podrecznej.
- Synchronizacja odbywa sie automatycznie po odzyskaniu internetu.
- Dodatkowy przycisk Synchronizuj teraz znajduje sie wylacznie w Ustawienia -> Synchronizacja i dane.
- Ta sekcja pokazuje stan synchronizacji, czas ostatniej synchronizacji i liczbe zmian oczekujacych na wyslanie.
- Ustawienia widoku i filtry zapisujemy w pamieci podrecznej; po jej wyczyszczeniu wracaja ustawienia domyslne.
- Pomysl oferty do pozniejszego opracowania: do 500 kontaktow bezplatnie, wiekszy limit odblokowywany platnie. Nie jest to zamiennik optymalizacji wydajnosci.
- Te ustalenia dotycza dokumentacji. Nie oznaczaja wdrozenia synchronizacji, limitow ani platnosci w aplikacji.
