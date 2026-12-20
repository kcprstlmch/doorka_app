# Szybkie akcje dolnego menu

Aktualizacja 2026-11-13: srodkowy przycisk szybkich akcji zostal usuniety.
Obecny uklad to Dashboard, Kontakty, Szukaj, Mapa, Ustawienia.
Lupa jest na srodku, a trzy kreski po prawej otwieraja ustawienia.
Przycisk ustawien usunieto z gornego paska. Przytrzymanie nie uruchamia akcji.
Ponizszy opis dokumentuje poprzednie rozwiazanie, obecnie nieaktywne.

Wygląd: same białe ikony 32 px, bez widocznych podpisów. Każda akcja ma
ciemnozielone tło #183D27 z gradientem od 25% krycia na dole po lewej
do 90% u góry po prawej (45 stopni). Wybrana akcja zwiększa krycie do
55–100% i otrzymuje delikatne białe obramowanie. Nazwy pozostają dostępne
dla czytników ekranu. Obszary gestu i działanie wyboru pozostają bez zmian.

Przytrzymanie wyłącznie środkowego zielonego plusa otwiera wachlarz czterech
akcji nad przyciskiem. Przesunięcie trzymanego palca na akcję podświetla ją;
puszczenie uruchamia wybraną akcję. Puszczenie poza akcjami lub anulowanie
gestu zamyka wachlarz bez działania. Dotknięcie poza otwartym menu je zamyka.

Zwykłe kliknięcie plusa zachowuje dodawanie kontaktu. Zwykłe kliknięcia ikon
pozostałych sekcji przełączają widoki. Usunięto przeciąganie ikon dolnego menu;
wcześniej zapisany układ pozostaje zachowany.

## Akcje

- Dodaj kontakt: formularz kontaktu bez domyślnego umawiania spotkania.
- Kontakt i spotkanie: ten sam formularz z włączonym umawianiem spotkania.
- Nagraj głosówkę: obecny moduł głosówek w wysuwanym oknie, rozpoczyna
  nagrywanie po załadowaniu danych i uzyskaniu uprawnienia mikrofonu.
  Zachowuje istniejący limit, zapis i obsługę błędów modułu.
- Dodaj przypomnienie: wybór istniejącego kontaktu, następnie obecny kalendarz
  planowania ponownego kontaktu. Zapis korzysta z contact_notification.
  Jest to przypomnienie w aplikacji; nie dodano powiadomień systemowych ani
  niezależnych zadań niezwiązanych z kontaktem.
