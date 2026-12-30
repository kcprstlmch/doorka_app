# Ikony Doorki

[Podgląd i pobieranie SVG](index.html) działa lokalnie w przeglądarce. Wyszukiwanie obsługuje nazwy Tabler, polskie opisy, nazwy komponentów i identyfikatory produktów.

Wspólnym źródłem aplikacji i CRM jest [catalog.json](catalog.json). Każdy klucz to nazwa ikony Tabler Outline 3.64.0. Pole flutter zawiera nazwy stałych DoorkaIcons, react zawiera nazwy komponentów, products zawiera identyfikatory produktów w obu aplikacjach. Pole label służy wyłącznie do opisu w katalogu. Zachowuj trwałe identyfikatory kontaktów w lib/data/contact_icons.dart. Zapisany identyfikator wskazuje ten sam symbol w obu produktach.

## Aktualizacja

Dodaj wpis w katalogu lub zmień przypisanie. Uruchom poniższe polecenia z katalogu app przy zainstalowanych Flutterze, Pythonie 3 i npm. Katalog crm musi być obok app.

```sh
deps=$(mktemp -d)
npm install --prefix "$deps" --ignore-scripts --no-audit --no-fund @tabler/icons@3.64.0 @tabler/icons-webfont@3.64.0
python3 tool/icons/generate.py "$deps/node_modules"
flutter analyze
flutter test
(cd ../crm && npm test && npm run build)
```

Generator zapisuje lokalne SVG, podgląd, ograniczony font i stałe Fluttera, komponenty React oraz tekst licencji. Po usunięciu wpisu usuń także odpowiadający mu stary SVG. Przy zmianie fontu przebuduj aplikację. Oba produkty działają bez pobierania ikon z internetu. Zmiany zapisuj w obu repozytoriach.

[Tabler Icons](https://tabler.io/icons) © Paweł Kuna, [licencja MIT](../../assets/tabler/LICENSE.txt). Logotypy, grafiki marki, wykresy i elementy systemowe pozostają oddzielne.
