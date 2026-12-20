# Duelingo 🦉

Własna aplikacja do nauki angielskiego, inspirowana Duolingo — z żółtą sową **Duo**
i misiem **Falstaffem**. Zrobiona w Godot 4.7.2, jeden plik `Duelingo.exe` na Windows.

## Pobieranie

Wejdź w **Releases** i pobierz `Duelingo.exe` (Windows, poziomo) albo `Duelingo.apk`
(Android, **pionowo** jak prawdziwe Duolingo) z wersji v1.0.
Jeśli SmartScreen pokaże ostrzeżenie, kliknij **Więcej informacji → Uruchom mimo to**.

## Co jest w środku

- **Onboarding jak w Duolingo**: „Cześć! Jestem Duo!”, czego chcesz się uczyć
  (angielski), dlaczego, ile już znasz i ile minut dziennie — z paskiem postępu.
- **Ścieżka lekcji po kolei**: 9 lekcji na krętej ścieżce, kolejna odblokowuje się
  po ukończeniu poprzedniej. Sowa stoi przy bieżącej lekcji.
- **3 typy lekcji**:
  1. **Normalna** — wybierz tłumaczenie i układaj zdania z klocków.
  2. **Rozmowa wideo z misiem Falstaffem** — pasek postępu, napisy po angielsku
     i po polsku, mały podgląd siebie, przycisk **NACIŚNIJ I MÓW**
     (trzymaj i mów zdanie na głos), punkty na końcu.
  3. **Słuchanie** — miś w słuchawkach przy mikrofonie, pary słów do połączenia,
     wybierz 3 usłyszane słowa oraz pytania tak/nie.
- Animowana żółta sowa (mruga, macha skrzydłem, źrenice za myszką) i animowany miś,
  płynne przejścia ekranów, serca, XP, konfetti i zapis postępu na komputerze.
- Słuchanie korzysta z angielskiego głosu systemowego Windows (TTS).
  Jak nie możesz słuchać, w lekcji jest przycisk „pokaż tekst”.

## Budowanie

GitHub Actions (`.github/workflows/build-exe.yml`) buduje `Duelingo.exe`
z Godot 4.7.2, robi self-test (`--self-test`) i publikuje w Releases v1.0.

© ToNieBanan
