# SachiFace 幸

Tarcza dla **Garmin Venu 4 45 mm** (ekran 454 x 454). Języki: polski, angielski,
niemiecki, francuski, hiszpański (wybierany według języka zegarka).

## Obsługa

| Co | Jak |
|---|---|
| Ustawienia na zegarku | menu tarcz zegarka, przy Sachi wybierz opcję dostosowania / ustawień |
| Ustawienia w telefonie | Garmin Connect / Connect IQ. **Tylko dla wersji zainstalowanej ze sklepu**, nie dla pliku `.prg` wgranego kablem |
| Ekran poziomów | przytrzymaj palec na czerwonym przycisku (prawy górny róg); znika po wygaszeniu ekranu |

## Poziomy

Poziomy 0-4 dla kroków, minut intensywnej aktywności i snu. Osiągnięty cel
wypełnia jedną z 3 części pierścienia; pełny pierścień to nowy poziom. Słaby dzień
(kroki poniżej połowy celu, minuty poniżej celu, wynik snu poniżej 60) zabiera
jedną część. Dwa słabe dni z rzędu (`BAD_DAYS` w `source/Levels.mc`) zabierają
cały poziom. Dni bez zegarka liczą się jako słabe dla kroków i minut.

## Ustawienia

| Ustawienie | Opcje |
|---|---|
| Lewe / prawe pole | nic, pogoda, kroki, tętno, kalorie, aktywne kcal, dystans, piętra, minuty (tydzień), energia (Body Battery), stres, powiadomienia, bateria |
| Styl zegara | klasyczny, lekki, mocny, pieczęć, czerwone godziny |
| Format godziny | 24h, 12h, jak w zegarku |
| Bateria | ikona i %, pasek z lewej, wyłączona |
| Motyw, noc od / do | auto, zawsze dzień, zawsze noc; godziny 18-23 i 5-9 |
| Temperatura | °C, °F, jak w zegarku |
| Data | pokaż / ukryj |
| Poziomy | wł. / wył. Po wyłączeniu znika przycisk i ekran poziomów, a postęp nie rośnie ani nie spada. Poziomy ustawione ręcznie nadal dają ozdoby i złoto |
| Poziom: kroki / minuty / sen | Auto (zdobywany; przy wyłączonych poziomach = 0) albo na stałe 0-4, także przy wyłączonych poziomach |
| Ozdoby | gałąź, góry, lampiony |
| Złoty znak | wł. / wył. (złote części znaku na poziomie 4) |
| Błysk Mistrza | wł. / wył. (połysk znaku, gdy wszystkie trzy kategorie mają 4) |
| Cel kroków | z poziomów albo z Garmina (przy wyłączonych poziomach zawsze Garmin) |
| Cel aktywnych kcal | 200-1000 |
| Cel kalorii | 1500-3500; ustaw taki jak w aplikacji Garmin (tarcza nie może go odczytać) |
| Ruchome ikony | wł. / wył. |
| Animacje | malowanie co godzinę, animacje celów (osobno) |
| Wyzeruj postęp | kasuje poziomy (z potwierdzeniem) |

Łuk po prawej pokazuje postęp **prawego pola**, jeśli ma ono cel (kroki, aktywne
kcal, piętra, minuty) lub skalę (energia, bateria).

Poziom ustawiony na stałe zmienia wygląd i cele. Zdobyty postęp zostaje i wraca
po wybraniu „Auto”.

## Pliki

| Plik | Co tam zmienisz |
|---|---|
| `source/Settings.mc` | lista ustawień i ich znaczenie |
| `source/SettingsMenu.mc` | menu na zegarku |
| `resources/settings/properties.xml` | wartości startowe |
| `resources/settings/settings.xml` | ustawienia w telefonie |
| `resources*/strings/language.xml` | wszystkie napisy, jeden plik na język |
| `source/Data.mc` | dane w polach bocznych |
| `source/Icons.mc` | ikonki pól bocznych i ich animacje |
| `source/Clock.mc` | style zegara |
| `source/Levels.mc` | progi: `STEPS`, `MINUTES`, `SLEEP`; kolory kategorii: `tint` |
| `source/Events.mc` | animacje osiągnięć |
| `source/SachiView.mc` | układ tarczy |
| `source/Garden.mc` | ozdoby, złoto, błysk |
| `tools/make_fonts.py` | czcionki i kontrola długości napisów |

Czerwony to `0xC41E1E`, jasne tło `0xF7F2E8`.

## Nowy język (przykład: włoski, `ita`)

1. Skopiuj folder `resources-deu` jako `resources-ita`.
2. Przetłumacz teksty w `resources-ita/strings/language.xml` (nie zmieniaj `id`).
3. W `manifest.xml` dopisz `<iq:language>ita</iq:language>`.
4. W folderze projektu uruchom `pip install pillow`, potem `python tools/make_fonts.py`.
   Skrypt dorysuje litery i wypisze za długie napisy.
5. Zbuduj i sprawdź w symulatorze.

Kody języków muszą być zgodne z Connect IQ. Czcionka (Crimson Text) obsługuje
alfabet łaciński. Chiński, japoński czy arabski wymagają innej czcionki i więcej pracy.

## Testowanie w symulatorze

- Animacje: w `source/Events.mc` ustaw `TEST` na `"L"`, `"K"`, `"F"`, `"C"`, `"W"`,
  `"T"` lub `"M"`. **Przed wgraniem na zegarek przywróć `""`.**
- Ustawienia: menu symulatora do wywołania ustawień na urządzeniu albo edycja
  właściwości aplikacji.

## Publikacja dla innych

- Układ jest przygotowany tylko dla `venu445mm`. Inne zegarki wymagają
  przeliczenia pozycji i grafik.
- Sprawdź wersję beta ze sklepu Connect IQ, zanim udostępnisz publicznie:
  tylko tak przetestujesz ustawienia z telefonu.
- Czcionki mają licencje otwarte (Crimson Text: `tools/fonts/OFL.txt`; Poppins,
  Anton, Noto: SIL OFL).
- Postęp poziomów jest zapisany na zegarku i znika po odinstalowaniu tarczy.
