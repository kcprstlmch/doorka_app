# Zakończenie każdego zadania

1. W katalogu aplikacji uruchom pełne `flutter analyze` i `flutter test`. Sprawdź wyniki obu poleceń.
2. Przejrzyj zmiany przeznaczone do publikacji i sprawdź je pod kątem danych poufnych, w tym sekretów, tokenów, kluczy, danych klientów i lokalnych plików konfiguracji. Użyj także skanera sekretów. Raportuj wykrycia bez ujawniania ich wartości.
3. Po pomyślnej weryfikacji wykonaj `git commit` ze zmianami zadania, a następnie zwykły `git push` na aktualną gałąź roboczą. Przed wysłaniem sprawdź nazwę gałęzi lokalnej i docelowej.
4. Nigdy nie wysyłaj zmian na `main` ani przez force push. Jeśli któraś kontrola zakończy się błędem, wykryjesz dane poufne lub nie ma bezpiecznej gałęzi docelowej, wstrzymaj push i poinformuj użytkownika o przyczynie.
