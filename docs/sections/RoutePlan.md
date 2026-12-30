# Zaplanuj trasę

- Sekcja dashboardu domyslnie pomiedzy wyszukiwaniem a panelem pracy w terenie.
- Komunikat: Kliknij sekcje, aby zaplanowac trase.
- Ikona identyczna z aktualna ikona Teren w dolnym menu, 22 px.
- Komunikat 12 px / w300, tekst i ikona textSecondary.
- Wysokosc 48 px, padding boczny 12 px, zewnetrzny 20 px.
- Odstep miedzy sekcjami 14 px.
- Kafelek otwiera mapę terenu. Przycisk z ikoną trasy otwiera planer.
- Widocznosc i kolejnosc w ustawieniach ekranu glownego.

## Mapa i planowanie wizyt

Mapę wyświetla flutter_map na kafelkach OpenStreetMap. Źródło kafelków określa urlTemplate w lib/features/field/field.dart i lib/features/field/planner.dart. Zmiana dostawcy mapy wymaga też sprawdzenia informacji o autorach.

Planer proponuje dzisiejsze spotkania z pinezką. Można dodać kontakty, przesunąć je na liście i wybrać start z dostępnej lokalizacji. Obliczenie obejmuje od 2 do 25 punktów ze startem. Bez lokalizacji startem jest pierwszy przystanek.

„Oblicz trasę” zachowuje kolejność. „Optymalizuj kolejność” zachowuje start i może zmienić ostatni cel. Algorytm pomija godziny spotkań i bieżące korki. Dotknięcie kontaktu otwiera wybór Google Maps lub Apple Maps dla tego celu. Zewnętrzna aplikacja samodzielnie oblicza dojazd.
