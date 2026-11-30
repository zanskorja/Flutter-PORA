# Flutter – ena koda, dve platformi

Platformno odvisen razvoj aplikacij (PORA)

Flutter je odprtokodno ogrodje za razvoj aplikacij v jeziku Dart. Pri predmetu smo spoznali razvoj za Android v Kotlinu, zato sem za primerjavo izbral Flutter. Zanimalo me je predvsem, koliko kode je res skupne Androidu in iOS, kako se aplikacija prevede in kako iz Darta dostopamo do funkcij operacijskega sistema.

Za demonstracijo sem pripravil preprosto aplikacijo s števcem, prikazom baterije, zahtevo za dovoljenje kamere in prikazom življenjskega cikla. Na ta način lahko posamezne koncepte preizkusim brez razvoja velike aplikacije.

## 1. Kako ustvarimo Flutter projekt?

Za Android potrebujemo Flutter SDK in Android SDK, za iOS pa še macOS in Xcode. Dart je že del Flutter SDK-ja.

Projekt lahko ustvarimo tudi v **Android Studiu**:

1. V nastavitvah `Plugins` namestimo Flutter in Dart.
2. Izberemo `File → New → New Flutter Project`.
3. Izberemo Flutter, določimo pot do Flutter SDK-ja in kliknemo `Next`.
4. Vpišemo ime projekta, izberemo tip `Application` in ciljni platformi Android ter iOS, nato `Finish`.

Enako lahko naredimo v terminalu:

```bash
flutter create --platforms=android,ios flutter_platform_demo
cd flutter_platform_demo
flutter run
```

Z `flutter doctor` preverimo, ali imamo nameščena potrebna orodja. Pred zagonom izberemo emulator, simulator ali priključeno napravo.

## 2. Struktura projekta

```text
flutter_platform_demo/
├── lib/
│   └── main.dart                # skupna koda za Android in iOS
├── pubspec.yaml                 # paketi, viri in podatki o projektu
├── android/
│   └── app/
│       ├── build.gradle.kts
│       └── src/main/
│           ├── AndroidManifest.xml
│           └── kotlin/.../MainActivity.kt
├── ios/
│   └── Runner/
│       ├── Info.plist
│       └── AppDelegate.swift
└── test/                        # testi
```

| Skupni del | Platformno odvisni del |
|---|---|
| `lib/` – UI in logika v Dartu | `android/` – Android projekt, Kotlin in Gradle |
| `pubspec.yaml` – odvisnosti in viri | `ios/` – iOS projekt, Swift in Xcode |

**Flutter nima skupnega manifesta za vse platforme.** AndroidManifest.xml in Info.plist ostaneta ločena. `pubspec.yaml` ni manifest operacijskega sistema.

Vstopna točka skupne kode je `main()`, ki z `runApp()` zažene Flutterjev uporabniški vmesnik:

```dart
void main() => runApp(const FlutterPlatformDemo());
```

## 3. Ista aplikacija na dveh platformah

| Android emulator | iOS simulator |
|---|---|
| <img src="docs/images/android-screenshot.png" width="230" alt="Android demo"> | <img src="docs/images/ios-screenshot.png" width="230" alt="iOS demo"> |

Obe aplikaciji uporabljata isti `lib/main.dart`. Števec deluje samo z Dart kodo, pri branju baterije in dovoljenjih pa mora Flutter komunicirati z operacijskim sistemom. V nadaljevanju pokažem, kako to deluje.

## 4. Kako se aplikacija prevede?

Ko je skupna Dart koda napisana, moram aplikacijo za vsak operacijski sistem posebej prevesti.

![Proces prevajanja](docs/briefing/compilation.svg)

Flutter ne prevede Darta v Kotlin ali Swift. Pri mobilni release gradnji se Dart prevede v strojno kodo za ciljno platformo in procesor. Android in iOS imata še vedno vsak svoj postopek gradnje.

| Debug | Profile | Release |
|---|---|---|
| JIT – prevajanje med izvajanjem | AOT – prevajanje vnaprej | AOT – prevajanje vnaprej |
| Razvoj in Hot Reload | Merjenje zmogljivosti | Končna aplikacija |

```bash
flutter build apk --release   # Android
flutter build ios --release --no-codesign   # iOS (brez podpisa)
```

Android dobi APK, iOS pa `.app` (za distribucijo se lahko pripravi IPA). Oba vsebujeta tudi Flutter Engine in platformno kodo. Gradnja za iOS brez podpisa ni namenjena običajni namestitvi na iPhone.

## 5. Kaj pa manifest in dovoljenja?

Pri zahtevi za kamero se pokaže, zakaj sta mapi `android/` in `ios/` še vedno potrebni. Čeprav je klic v Dartu enak, moramo dostop do kamere nastaviti posebej za vsak sistem.

| Android | iOS |
|---|---|
| `AndroidManifest.xml` | `Info.plist` |
| Gradle | Xcode |
| `<uses-permission>` | Opis namena dostopa; po potrebi entitlements |

Za kamero sta v projektu potrebna naslednja zapisa:

```xml
<!-- AndroidManifest.xml -->
<uses-permission android:name="android.permission.CAMERA" />
```

```xml
<!-- Info.plist -->
<key>NSCameraUsageDescription</key>
<string>Camera access is requested only to demonstrate runtime permission handling.</string>
```

V Dartu uporabljam plugin `permission_handler`. Namesto ločene zahteve v Kotlinu in Swiftu uporabim skupen klic:

```dart
final status = request
    ? await Permission.camera.request()
    : await Permission.camera.status;
```

| Zahteva | Zavrnjeno | Odobreno |
|---|---|---|
| <img src="docs/images/android-permission-prompt.png" width="155" alt="Zahteva"> | <img src="docs/images/android-permission-denied.png" width="155" alt="Zavrnjeno"> | <img src="docs/images/android-permission-granted.png" width="155" alt="Odobreno"> |

Na Androidu sem preveril tudi trajno zavrnitev in odpiranje nastavitev. Na iOS simulatorju sem preveril branje stanja dovoljenja, ne pa sistemskega dialoga. V aplikaciji kamere ne uporabljam za fotografiranje.

## 6. Kako iz Darta preberem baterijo?

```mermaid
sequenceDiagram
    participant D as Dart
    participant M as MethodChannel
    participant A as Android (Kotlin)
    participant I as iOS (Swift)
    D->>M: invokeMethod("getBatteryLevel")
    alt Android
        M->>A: getBatteryLevel
        Note right of A: BatteryManager
        A-->>M: Battery level
    else iOS
        M->>I: getBatteryLevel
        Note right of I: UIDevice
        I-->>M: Battery level
    end
    M-->>D: Result (int)
```

V Dartu je klic za obe platformi enak:

```dart
static const _batteryChannel = MethodChannel('pora.platform/battery');
final level = await _batteryChannel.invokeMethod<int>('getBatteryLevel');
```

Na Androidu se izvede Kotlin koda:

```kotlin
val batteryManager = getSystemService(Context.BATTERY_SERVICE) as BatteryManager
val level = batteryManager.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY)
```

Na iOS se izvede Swift koda:

```swift
UIDevice.current.isBatteryMonitoringEnabled = true
let level = UIDevice.current.batteryLevel
```

Swift pretvori veljavno vrednost v odstotke. Android emulator je vrnil 100 %, iOS test pa dopušča tudi napako `battery_unavailable`, če simulator podatka nima.

MethodChannel torej omogoča, da napišem en Dart klic, na vsaki platformi pa uporabim njen API. Za dovoljenja uporabljam že pripravljen plugin. Če bi želel klicati funkcije iz C knjižnice, bi lahko uporabil tudi Dart FFI, ki ga v tem primeru nisem potreboval.

## 7. Življenjski cikel

Pri Androidu poznamo `onCreate()`, `onResume()`, `onPause()` in `onDestroy()` aktivnosti. V Flutterju je treba ločiti, ali se spreminja **uporabniški vmesnik** ali pa aplikacija prehaja med ospredjem in ozadjem.

### Kaj se zgodi, ko kliknem gumb?

![Življenjski cikel objekta State](docs/briefing/state-lifecycle-reference.png)

*Vir: [Mastering Flutter Lifecycles – João Pimenta](https://dev.to/joaopimentag/mastering-flutter-lifecycles-from-application-to-render-objects-3gfd). Diagram je poenostavljen in ne prikazuje `deactivate()` in morebitnega `activate()`.*

Ko prvič odprem zaslon s števcem, Flutter ustvari objekt `State` in pokliče `initState()`. V `build()` je opisano, kako naj zaslon izgleda.

```dart
onPressed: () => setState(() => _counter++),
```

Ko kliknem gumb, se števec poveča. `setState()` sporoči Flutterju, da se je stanje spremenilo in da mora ponovno poklicati `build()`. Objekt `State` ostane isti, zato se števec ne ponastavi in `initState()` se ne izvede ponovno.

Ko Flutter stanje dokončno odstrani iz drevesa widgetov, pokliče `dispose()`, kjer lahko odstranim listenerje in sprostim druge vire.

### Kaj se zgodi, ko pritisnem Home?

![Življenjski cikel aplikacije](docs/briefing/app-lifecycle-official.png)

*Vir: [Flutter – AppLifecycleListener](https://api.flutter.dev/flutter/widgets/AppLifecycleListener-class.html). Oznaka `onStart` na sliki ni callback trenutnega konstruktorja; v aplikaciji uporabljam `onStateChange`.*

Če gremo iz aplikacije na začetni zaslon telefona, se spremeni življenjsko stanje aplikacije, ne nujno stanje števca.

| Stanje     | Primer                                                    |
| ---------- | --------------------------------------------------------- |
| `resumed`  | Aplikacijo uporabljam.                                    |
| `inactive` | Aplikacija izgubi fokus, npr. zaradi sistemskega dialoga. |
| `hidden`   | Aplikacija ni več vidna.                                  |
| `paused`   | Aplikacija je v ozadju. Flutter ne izrisuje novih sličic. |
| `detached` | Flutter Engine nima priključenega pogleda.                |

V aplikaciji uporabljam `AppLifecycleListener`, ki ob spremembi stanja posodobi prikaz. Listener ustvarim v `initState()` in ga odstranim v `dispose()`.

Če povečam števec na 1, pritisnem Home in se vrnem, bo števec še vedno 1, če sistem vmes ni ustavil procesa. Odhod v ozadje sam po sebi ne povzroči klica `dispose()`. Ob nenadni ustavitvi procesa tudi ni zagotovljeno, da bodo izvedeni vsi lifecycle callbacki.

### Hot Reload in Hot Restart

Med razvojem lahko spremenim Dart kodo brez ponovne gradnje celotne aplikacije. Preizkus s števcem je pokazal razliko:

| Hot Reload                              | Hot Restart                     |
| --------------------------------------- | ------------------------------- |
| Naloži spremembe in ponovno sestavi UI. | Ponovno zažene Dart aplikacijo. |
| Števec je ostal 1.                      | Števec se je vrnil na 0.        |

Hot Reload in Hot Restart sta razvojni funkciji, ne stanji življenjskega cikla operacijskega sistema.

## 8. Kaj sem ugotovil?

Flutter omogoča, da uporabniški vmesnik in velik del logike napišem samo enkrat. Pri prevajanju, manifestih, dovoljenjih in uporabi nativnih API-jev pa so razlike med Androidom in iOS še vedno prisotne. Zame je največja prednost Flutterja skupna koda, glavna slabost pa je, da moram pri zahtevnejših platformnih funkcijah vseeno poznati oba sistema.

---

## Več o projektu

<details>
<summary>Prednosti, slabosti, licenca in primeri uporabe</summary>

Flutter poleg Androida in iOS podpira tudi splet, Windows, macOS in Linux.

### Prednosti in slabosti

| Prednosti | Slabosti |
|---|---|
| Skupna izvorna koda za več platform | Za platformno specifične funkcionalnosti je včasih potrebna dodatna nativna koda |
| Hot Reload omogoča hitro spreminjanje uporabniškega vmesnika | Flutter Engine poveča osnovno velikost aplikacije |
| Deklarativni uporabniški vmesnik in sestavljivi widgeti | Potrebno je poznavanje Darta in Flutterjevega modela stanja |
| Prevajanje v strojno kodo v mobilnih release gradnjah | Razvoj za iOS še vedno zahteva Appleova razvojna orodja |
| Velik ekosistem paketov in vtičnikov | Kakovost in vzdrževanje zunanjih vtičnikov se razlikujeta |
| Enotna orodja za razvoj in testiranje | Vedenje dovoljenj in sistemskih funkcij ni enako na vseh platformah |

### Licenca, uporabniki in vzdrževanje

Flutter uporablja licenco [BSD-3-Clause](https://github.com/flutter/flutter/blob/master/LICENSE), ki dovoljuje uporabo, spreminjanje in distribucijo tudi v komercialnih projektih ob upoštevanju pogojev licence. Posamezne odvisnosti imajo lahko drugačne licence.

| Podatek | Vrednost oziroma ugotovitev |
|---|---|
| Glavni vzdrževalec | Google in odprtokodna skupnost |
| Mesečno aktivni razvijalci | Več kot milijon po [Googlovi objavi iz leta 2024](https://developers.googleblog.com/en/celebrating-flutters-production-era/); ne gre za aktualno štetje v letu 2026 |
| Uporabniki končnih aplikacij | Na stotine milijonov po [Flutter FAQ](https://docs.flutter.dev/resources/faq); natančno število unikatnih uporabnikov ni javno navedeno |
| Število aplikacij | Več kot milijon po [Dartovi strani o uporabi](https://dart.dev/community/who-uses-dart) |
| GitHub zvezdice | Približno 181.500 (pregled 28. 11. 2026) |
| Razvijalci tehnologije | Stotine odprtokodnih sodelavcev in Googlovi inženirji po uradnem FAQ; natančnega števila trenutno aktivnih vzdrževalcev ni bilo mogoče potrditi |
| Zadnja zaznana sprememba | 27. 11. 2026 v [zgodovini commitov](https://github.com/flutter/flutter/commits) ob pregledu 28. 11. 2026 |
| Različica v demonstraciji | Flutter 3.47.7 stable, Dart 3.13.5; revizija frameworka `abaf9c5237` (8. 10. 2026) |

Projekt se vzdržuje prek GitHuba, kjer razvijalci prijavljajo napake, predlagajo spremembe in prispevajo kodo. Število zvezdic na GitHubu kaže zanimanje za projekt, ne števila uporabnikov.

### Scenariji uporabe

1. Mobilna trgovina z enotnim uporabniškim vmesnikom za Android in iOS.
2. Aplikacija za spremljanje osebnih financ.
3. Nadzorna plošča za spremljanje strežnikov.
4. Aplikacija za načrtovanje poti in uporabo lokacijskih storitev.
5. Aplikacija za skeniranje QR-kod in evidentiranje izdelkov.
6. Izobraževalna aplikacija z interaktivnimi nalogami.
7. Aplikacija za upravljanje pametnih naprav prek Bluetootha.
8. Interna poslovna aplikacija za mobilne in namizne naprave.

</details>

<details>
<summary>Arhitektura Flutterja</summary>

Flutter lahko razdelimo na tri glavne dele:

- **Framework:** knjižnice v Dartu, ki omogočajo sestavljanje widgetov, upravljanje stanja, razporejanje elementov in obravnavo dogodkov.
- **Engine:** nativni del ogrodja, ki skrbi za izris, izvajanje Dart kode, besedilo in druge osnovne funkcionalnosti.
- **Embedder:** povezava z operacijskim sistemom, ki zagotavlja okno oziroma površino za izris, vhodne dogodke, življenjski cikel in dostop do platformnih funkcij.

![Diagram](docs/images/architecture.png)

V Flutterju z widgeti opišemo, kako naj izgleda vmesnik. Ko se stanje spremeni, Flutter posodobi potrebne dele vmesnika. Ni nujno, da ponovno izriše celoten zaslon.

</details>

<details>
<summary>Navodila za uporabo in obravnava izjem</summary>

1. S pritiskom na **Increment** povečamo števec, z **Reset** ga ponastavimo.
2. **Read battery** izvede klic nativnega API-ja in prikaže rezultat oziroma napako.
3. **Check** prebere stanje dovoljenja kamere, **Request** zahteva dovoljenje.
4. Ob trajni zavrnitvi se lahko prikaže gumb **Open settings**.
5. Pri prehodu v ozadje in vrnitvi v aplikacijo opazujemo sklop **Lifecycle**.



### Obravnava izjem in testiranje

| Primer | Obravnava oziroma rezultat |
|---|---|
| Neobstoječa nativna implementacija | `MissingPluginException`; prikaz sporočila `Native implementation missing` (widget test) |
| Napaka v platformni kodi | `PlatformException`; prikaz kode in sporočila (widget test) |
| Nedostopna raven baterije | `battery_unavailable` oziroma ustrezen prikaz napake |
| Nepodprta platforma | Prikaz `Unsupported platform`; implementirano, posebni runtime test ni izveden |
| Zavrnjeno dovoljenje | Prikaz stanja brez sesutja; preverjeno na Androidu |
| Nepričakovana napaka | Splošni `catch`; tega primera nisem posebej testiral |

`flutter analyze` je uspešno zaključil preverjanje kode. Vsi štirje widget testi so se uspešno izvedli, vključno z obema simuliranima izjemama kanala. Integracijski test na iOS simulatorju je uspešen tudi po zadnjem popravku. Android integracijski test je uspel pred zadnjo manjšo spremembo preverjanja platforme; po njej ni bil ponovljen. Testi z nadomestnimi odgovori kanala preverjajo obnašanje Dart UI, ne dejanske odpovedi fizične naprave.

</details>

<details>
<summary>Meritve, razvojno okolje in zahtevnost</summary>

### Razvojno okolje

| Orodje | Različica / okolje |
|---|---|
| Računalnik | macOS, Apple Silicon (arm64) |
| Flutter / Dart | 3.47.7 / 3.13.5 |
| Android SDK | API 37, emulator arm64 |
| Gradle / AGP | 9.3.1 / 9.1.0 |
| Kotlin Gradle plugin | 2.4.0, JVM cilj 17 |
| Xcode | 27.2 (27B52) |
| iOS simulator | iPhone 17 Pro, iOS 26.2 |
| iOS odvisnosti | Swift Package Manager; CocoaPods ni bil potreben za izbrani plugin |

### Meritve gradnje

Meritve so bile opravljene 28. 11. 2026 med razvojem, pred zadnjim manjšim popravkom platformne detekcije. Gre za čas gradnje z že delno napolnjenimi predpomnilniki (warm/incremental), ne za povprečje več ponovitev hladne gradnje. MB pomeni 1.000.000 bajtov.

| Platforma in način gradnje | Čas | Velikost |
|---|---:|---:|
| Android debug APK, več ABI | 16 s | 190,56 MB |
| Android profile APK, arm64 | 17 s | 28,48 MB |
| Android release APK, arm64 | 31 s* | 15,77 MB |
| Android release APK, ARMv7 | 31 s* | 13,06 MB |
| Android release APK, x86-64 | 31 s* | 17,20 MB |
| Android release AAB | 16 s | 45,09 MB |
| iOS debug simulator | 31 s | 146,17 MB |
| iOS profile naprava (nepodpisano) | 30 s | 23,00 MB |
| iOS release naprava (nepodpisano) | 28 s | 15,02 MB |

*31 s je skupni čas ene gradnje vseh treh ločenih release APK-jev, ne čas posameznega APK-ja.*

Android velikosti so velikosti stisnjenih paketov, iOS velikosti pa zasedenost prostora aplikacijskega paketa na disku. AAB ni velikost nameščene aplikacije. Debug paket Android vsebuje več arhitektur, release APK-ji pa posamezno arhitekturo. Pri iOS se razlikujeta tudi cilja gradnje (simulator in naprava). Zato iz številk ni mogoče neposredno sklepati, da je ena platforma hitrejša ali da je razlika v velikosti samo posledica AOT optimizacije. Za neposredno primerjavo bi potreboval ponovljene meritve pod enakimi pogoji.

Prva Android gradnja ni uspela, ker je plugin zahteval `compileSdk 37`. Po prilagoditvi konfiguracije so gradnje uspele. Poskus iOS release gradnje za simulator je Flutter zavrnil kot nepodprt; prevedena datoteka ni nastala. Profile gradnja za simulator ni bila poskušena. Nepodpisani iOS gradnji za fizično napravo sta bili analizirani, vendar ne nameščeni na fizični iPhone.

### Časovna in prostorska zahtevnost

Flutter sam po sebi nima ene časovne zahtevnosti. Ta je odvisna od tega, kaj aplikacija počne in koliko elementov obdeluje. Za to aplikacijo lahko ocenimo naslednje operacije:

| Operacija | Časovna zahtevnost | Dodatni prostor |
|---|---|---|
| Povečanje / ponastavitev števca | O(1) za spremembo vrednosti | O(1) |
| Klic kanala z enim celoštevilskim rezultatom | O(1) glede na velikost fiksnega sporočila; čas sistemskega klica ni določen | O(1) glede na velikost sporočila |
| Beleženje dogodka življenjskega cikla | O(1) v tej aplikaciji, ker seznam hrani največ 4 dogodke | O(1) |
| Obdelava seznama n elementov pri morebitni razširitvi | O(n) pri prehodu skozi vse elemente | O(n) pri hrambi vseh elementov |

Ocene za števec ne vključujejo celotnega dela frameworka ob ponovni gradnji oziroma izrisu widgetov. Asinhrono čakanje na uporabnikov odgovor pri dovoljenju ni enako algoritmični zahtevnosti. Velikost APK oziroma `.app` prav tako ni enaka porabi RAM med izvajanjem. Porabe RAM-a, FPS in časa izvajanja algoritmov v tej nalogi nisem meril.

</details>

<details>
<summary>Navodila za zagon in ponovitev eksperimentov</summary>

Potrebujemo Flutter SDK z Dartom, Android SDK in za iOS macOS z Xcode. Preverimo okolje, sprejmemo Android licence, zaženemo emulator oziroma simulator in izberemo napravo.

```bash
flutter doctor -v
flutter pub get
flutter devices
flutter run -d <device-id>
flutter analyze
flutter test
flutter test integration_test/platform_demo_test.dart -d <device-id>
```

V interaktivnem `flutter run` uporabimo `r` za Hot Reload in `R` za Hot Restart.

### Android gradnje

```bash
flutter build apk --debug
flutter build apk --profile --target-platform android-arm64
flutter build apk --release --split-per-abi --target-platform android-arm,android-arm64,android-x64
flutter build appbundle --release
```

APK-je najdemo v `build/app/outputs/flutter-apk/`.

### iOS gradnje

```bash
flutter build ios --debug --simulator --no-codesign
flutter build ios --profile --no-codesign
flutter build ios --release --no-codesign
```

Nepodpisana gradnja omogoča analizo prevedenih datotek, ne običajne namestitve na fizični iPhone. Za slednjo je potrebno podpis aplikacije in nastavitev naprave. Pri ponavljanju eksperimentov je treba zabeležiti različico SDK, arhitekturo procesorja, način gradnje in stanje predpomnilnikov.

</details>

## Uporaba v lastnem projektu

Flutter bi lahko uporabil pri razširitvi aplikacije za spremljanje strežnikov, ki sem jo izdelal pri vajah PORA. Tako bi lahko isti uporabniški vmesnik uporabljal tudi na iOS, za branje QR-kod pa uporabil plugin za kamero. Te povezave v okviru demonstracije nisem implementiral.

## Viri

- [Ustvarjanje Flutter projekta v Android Studiu](https://docs.flutter.dev/reference/create-new-app)
- [AppLifecycleState](https://api.flutter.dev/flutter/dart-ui/AppLifecycleState.html)
- [State lifecycle](https://api.flutter.dev/flutter/widgets/State-class.html)
- [Flutter – uradna dokumentacija](https://docs.flutter.dev/)
- [Flutter architectural overview](https://docs.flutter.dev/resources/architectural-overview)
- [Flutter FAQ](https://docs.flutter.dev/resources/faq)
- [Flutter – GitHub repozitorij](https://github.com/flutter/flutter)
- [Flutter – zgodovina sprememb](https://github.com/flutter/flutter/commits)
- [Flutter native interop](https://docs.flutter.dev/interop)
- [Platform channels – dokumentacija projekta](https://github.com/flutter/website/blob/main/sites/docs/src/content/platform-integration/platform-channels.md)
- [Google Developers Blog – Celebrating Flutter’s Production Era](https://developers.googleblog.com/en/celebrating-flutters-production-era/)
- [Who uses Dart](https://dart.dev/community/who-uses-dart)
