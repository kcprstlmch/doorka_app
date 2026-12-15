# Natywne logowanie Apple na iOS

## Stan przygotowania

- Pakiet sign_in_with_apple; wymiana ID tokenu na sesje Supabase Auth.
- Nowe, kryptograficznie losowe nonce dla kazdej proby: SHA-256 do Apple, oryginal do Supabase. Nie wylaczamy kontroli nonce.
- Przycisk Kontynuuj przez Apple na ekranie logowania i rejestracji, tylko na iOS.
- Domyslnie APPLE_SIGN_IN_ENABLED=false. Przycisk informuje o braku aktywacji i nie uruchamia Apple SDK.
- Zapis imienia i nazwiska, jesli Apple zwroci je przy pierwszej autoryzacji; brak danych przy kolejnych logowaniach nie nadpisuje zapisanego imienia.
- Nie zmieniono aktywnych uprawnien podpisywania iOS. Plik ios/Runner/AppleSignIn.entitlements.example jest tylko szablonem, nie jest podpiety do targetu Runner.
- Logowanie Google, e-mail i dotychczasowe URL schemes pozostaja bez zmian.

## Aktywacja po uzyskaniu czlonkostwa Apple Developer Program

1. W Apple Developer wlaczyc Sign in with Apple dla App ID com.doorka.app we wlasciwym zespole.
2. W Xcode otworzyc ios/Runner.xcworkspace, wybrac Runner -> Signing & Capabilities i dodac Sign in with Apple. Xcode tworzy aktywny plik entitlements; szablon pokazuje jego wymagana zawartosc. Jezeli target ma juz inne uprawnienia, zachowac je.
3. Sprawdzic CODE_SIGN_ENTITLEMENTS w Debug, Release i Profile oraz odnowic profile podpisywania z tym uprawnieniem. Nie wystarczy samo przestawienie flagi Dart.
4. W Supabase Auth wlaczyc dostawce Apple i dodac com.doorka.app do dozwolonych Client IDs. Zachowac walidacje nonce. Stan panelu nie zostal zweryfikowany z lokalnych plikow.
5. Uruchomic: flutter run --dart-define=APPLE_SIGN_IN_ENABLED=true. Te sama flage przekazac przy docelowym buildzie.
6. Sprawdzic na urzadzeniu pierwsze i kolejne logowanie, anulowanie, ukrycie e-maila, zapis imienia i nazwiska oraz pozostale metody logowania.

Natywna wymiana tokenu na iOS nie wymaga Services ID, Client Secret, klucza .p8 ani nowego URL scheme. To nie jest konfiguracja przegladarkowego OAuth. Nie umieszczamy sekretow w aplikacji.

## Bez platnego czlonkostwa

Mozna budowac aplikacje z domyslnie wylaczona integracja, przygotowac interfejs i wykonywac testy z atrapami. Nie deklarujemy pelnego dzialania Apple Sign-In bez aktywowanego App ID i poprawnego podpisywania.

Zrodla:
- https://supabase.com/docs/guides/auth/social-sign-in/auth-apple
- https://pub.dev/packages/sign_in_with_apple
