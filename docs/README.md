# Bezpieczeństwo danych
Kontakty / Moi klienci są przypisane BEZPOŚREDNIO DO AGENTA. Żaden inny agent nie ma prawa widzieć czyichś kontaktów / statystyk i innych informacji.

Zabezpieczone jest to za pomocą RLS w Supabase

## Źródło prawdy projektu
Pliki Markdown w folderze `/docs` są głównym źródłem prawdy dla aplikacji tworzonej w tym projekcie.
Obecna aplikacja Flutter ma być budowana na podstawie decyzji, procesów i założeń zapisanych w tych plikach.
Istniejący lokalny projekt `/Users/kacstelmach/crm` oraz działająca aplikacja na doorka.pl są traktowane jako techniczna referencja i źródło istniejącej logiki, ale nie nadpisują aktualnych decyzji zapisanych w `/docs`.
Jeśli kod z `/crm` różni się od dokumentacji, pierwszeństwo ma dokumentacja, a różnica powinna zostać zapisana jako pytanie, ryzyko albo decyzja do potwierdzenia.

## Domena / hosting / kod i pliki / bazy danych aplikacji
https://doorka.pl - obecnie działa tam aplikacja Doorka.
Ten fakt zmienia kolejność prac: przed tworzeniem nowych migracji lub struktur trzeba najpierw sprawdzić istniejącą aplikację, istniejący projekt Supabase oraz obecne dane.

app.doorka.pl - subdomena aplikacji CRM

Aplikacja na dzień dzisiejszy (15.06) działa w wersji web app na doorka.pl, natomiast aktualny zakres Fluttera zakłada aplikację działającą online.

Baza danych aplikacji jest podpięta pod Supabase.com, domena w lh.pl, hosting w vercel.com, a pliki i kod dostępna w https://github.com/kcprstlmch/doorka
Supabase jest głównym źródłem danych dla klientów, kontaktów, statusów i statystyk agentów.
Nowa aplikacja Flutter ma od początku łączyć się z tą samą bazą Supabase, z której korzysta doorka.pl.
Docelowo baza doorka.pl ma zostać uporządkowana i zaktualizowana do statusów oraz danych opisanych w dokumentacji `/docs`.
W bazie istnieją już dane, których nie wolno usuwać bez świadomej decyzji.
Większość danych testowych oraz kont agentów innych niż konto właściciela prawdopodobnie będzie do usunięcia, ale wymaga to osobnego przeglądu przed czyszczeniem.

## Użytkownik - agent
Aplikacja jest dla agenta sprzedaży bezpośredniej. Pracuje w terenie, sam buduje bazę kontaktów poprzez leadowanie, czyli dzień, w którym pozyskuje kontakty (umawianie spotkań)
Dwa tryby dnia agenta: leadowy i sprzedażowy
W dzień leadowy agent zdobywa kontakty i umawia spotkania, a w dzień sprzedażowy rozlicza spotkania oraz przenosi sprzedane sprawy do realizacji.

Domyślna rola agenta to agent.
Obecnie aplikacja jest projektowana dla pojedynczych agentów.
Pomysly odlozone na przyszlosc sa trzymane w `docs/for_the_future/`.
Agent może samodzielnie utworzyć konto w aplikacji.

## Kontakt
Kontakt może zostać dodany przez agenta w terenie albo zaimportowany z istniejącej bazy.

Każdy kontakt ma podstawowe dane: imię i nazwisko, numer telefonu oraz adres. Dodatkowo ma trzy rodzaje informacji:

- **Kategoria** - określa branżę lub produkt, np. OZE albo ubezpieczenia. Kategorie są wybierane podczas konfiguracji agenta. Ich lista jest zarządzana przez administratora.
- **Tagi** - krótkie, własne oznaczenia agenta. Agent dodaje i usuwa je bezpośrednio przy kontakcie. Kontakt może nie mieć żadnego tagu.
- **Status** - etap kontaktu wynikający z procesu, np. kontakt, umówione spotkanie, odbyte spotkanie, niesprzedane, nieodbyte albo spisana umowa. Statusy nie są zarządzane w ustawieniach przez agenta.

Źródło kontaktu jest zapisywane automatycznie i może mieć wartość `Teren`, `Baza` albo `Zimny lead`. Agent nie zmienia źródła ręcznie.

Kontakt może zostać przeniesiony do umówionych spotkań albo do realizacji. Historia zdarzeń zapisuje najważniejsze zmiany. Po dodaniu kontaktu do sekcji Moi Klienci kontakt automatycznie znika z listy kontaktów.

## Statusy, filtry i sortowanie kontaktów

Status kontaktu pokazuje aktualny etap relacji z klientem. Przykładowe statusy to: pierwszy kontakt, klient nie odebrał, umówiony przegląd, umówione spotkanie i odbyte spotkanie. Status wynika z przebiegu kontaktu i nie jest listą kategorii do dowolnego zarządzania przez agenta.

W sekcji kontaktów agent może używać dwóch osobnych mechanizmów:

- **Filtr** - ogranicza listę do wybranych kontaktów, np. pokazuje tylko kontakty ze statusem `Umówiony przegląd`.
- **Sortowanie** - zmienia kolejność kontaktów, np. według daty dodania, jakości kontaktu albo szansy sprzedaży.

Filtr określa, które kontakty są widoczne. Sortowanie określa ich kolejność.

## Import i eksport kontaktów

Import i eksport znajdują się w `Ustawienia -> Kontakty`.

Import obsługuje CSV i XLSX. Aplikacja rozpoznaje podstawowe kolumny: imię i nazwisko, telefon oraz adres. Pozostałe kolumny pokazuje jako dodatkowe informacje, które agent może zaznaczyć albo odznaczyć przed importem.

Aplikacja nie sprawdza duplikatów, nie poprawia danych agenta i nie wykonuje geokodowania. Importuje dane przygotowane przez agenta. Import nie tworzy zmian w statystykach ani historii kontaktów.

Każdy kontakt jest indywidualnie przypisany do danego agenta.
Agent nie może widzieć czyichś kontaktów ani statystyk i nic innego, poza swoimi danymi
## Moi Klienci
To są kontakty, którym został zmieniony status na spisana umowa i zostali przeniesieni do zakładki Moi Klienci.
Moi Klienci to osobna sekcja aplikacji i osobna tabela w bazie danych, a nie tylko inny widok tej samej listy kontaktów.

## Statystyka w sprzedaży bezpośredniej
Praca w sprzedaży bezpośredniej w głównej mierze opiera się na statystyce. Standardową statystyką panującą w sprzedaży bezpośredniej w branży OZE jest 9/4/1. 9 umówionych, 4 odbyte i 1 spisana umowa. 

Dlatego tak ważny elementem w aplikacji jest sekcja Statystyka, ponieważ ona określa wartość agenta, jego skuteczność oraz efektywność w pracy. Czym większy procent przy liczbie tym większa skuteczność klienta. Czym większa skuteczność, tym większa prowizja wypłacona przez firmę, w której agent pracuje.
