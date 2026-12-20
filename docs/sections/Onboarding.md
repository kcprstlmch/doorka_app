# Preferencje formularza kontaktu

Rejestracja jest osobnym procesem: wymaga e-maila, hasla oraz potwierdzenia adresu linkiem aktywacyjnym. Szczegoly: [Utworzenie i aktywacja konta](Registration.md). Ponizsze preferencje nie sa wymagane do samego utworzenia konta.

Ustalenia z 2026-11-11. Pytania do przyszlego onboardingu; nie przywracamy teraz samego procesu onboardingu.

1. W jakiej branzy przede wszystkim pracujesz (sprzedajesz)? Wybor istniejacej kategorii, np. OZE.
2. Jaki produkt sprzedajesz przede wszystkim? Wybor produktu z wybranej kategorii, np. Fotowoltaika.
3. O ktorej godzinie domyslnie umawiasz spotkania? Domyslnie 18:00, mozliwosc wybrania innej godziny.
4. W jakie dni pracujesz sprzedazowo? Korzystamy z kalendarza agenta; formularz proponuje kolejny dzien sprzedazowy, nie sztywna date.

Preferencje maja byc przypisane do konkretnego konta. Kontrakt danych w metadanych uzytkownika Supabase:

- `doorka_primary_category`: identyfikator istniejacej kategorii, np. `contact_type_oze`.
- `doorka_primary_product`: identyfikator produktu nalezacego do tej kategorii, np. `product_photovoltaics`.
- `doorka_default_meeting_time`: godzina w formacie `HH:mm`, np. `18:00`.
- Dni sprzedazowe: istniejacy kalendarz agenta, bez drugiej niezaleznej listy dni.

Formularz odczytuje te preferencje, ale ich zapis w onboardingu pozostaje do przyszlego wdrozenia. Gdy ich brak, stosuje OZE, Fotowoltaike i 18:00. Nieprawidlowy produkt z innej kategorii jest zastepowany pierwszym produktem wybranej kategorii. Agent moze zmienic kategorie, produkt i termin dla pojedynczego kontaktu bez nadpisywania preferencji konta.

Kategoria i produkt sa oddzielnymi przyciskami. Produkt zapisujemy w istniejacym `contacts.contact_type`; kategoria wynika z katalogu produktow. Nie dodajemy zduplikowanej kolumny kategorii. To wybor produktu dotyczacego kontaktu, nie automatyczne potwierdzenie posiadanej instalacji na adresie.

Data i godzina spotkania sa jednym polem formularza: wybor daty, nastepnie godziny. Anulowanie wyboru nie nadpisuje terminu. Zaplanowany kontakt pozostaje tylko z data.

Kazdy nowy kontakt z formularza jest liczony automatycznie, bez recznego przelacznika. Zapis offline zachowuje te zasade po synchronizacji. Nie przeliczamy wstecz starych rekordow i nie zmieniamy reguly importu ani automatycznych korekt spotkan. Konto bedzie resetowane osobno, dopiero na wyrazne polecenie uzytkownika.

Klikniecie pola tekstowego aktywuje pisanie i klawiature (numer telefonu korzysta z klawiatury telefonicznej). X w aktywnym polu usuwa fokus i zamyka klawiature bez kasowania tresci. W polu adresu zamyka tez podpowiedzi; przycisk lokalizacji pozostaje dostepny.
