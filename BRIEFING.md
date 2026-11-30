# Flutter – ena koda, dve platformi

Pri PORA smo delali nativni Android razvoj v Kotlinu. Jaz sem za primerjavo izbral Flutter, ker me je zanimalo, kako lahko iz **ene Dart kode** dobim aplikacijo za **Android** in **iOS**, kaj je pri tem skupno in kaj še vedno ostane vezano na posamezno platformo.

[Tehnična dokumentacija](README.md)

---

## 1. Življenjski cikel Flutterja

Flutter loči življenjski cikel aplikacije in objekta `State`.

### Flutter AppLifecycle

![Flutter AppLifecycle](docs/briefing/app-lifecycle-official.png)

*Vir: [uradna Flutter dokumentacija – AppLifecycleListener](https://api.flutter.dev/flutter/widgets/AppLifecycleListener-class.html).*

Ko odprem aplikacijo, je `resumed`. Ko pritisnem Home, običajno preide skozi `inactive` in `hidden` v `paused`. Ko se vrnem, gre v obratno smer. `detached` pomeni, da Engine nima priključenega pogleda.

Puščice prikazujejo callbacke razreda `AppLifecycleListener`. Oznaka `onStart` na uradni sliki ni callback trenutnega konstruktorja; za spremljanje vseh sprememb v aplikaciji uporabljam `onStateChange`.

### Flutter State lifecycle

![State lifecycle](docs/briefing/state-lifecycle-reference.png)

*Dodatna razlaga: [Mastering Flutter Lifecycles – João Pimenta](https://dev.to/joaopimentag/mastering-flutter-lifecycles-from-application-to-render-objects-3gfd).*

- `initState()` se izvede enkrat za posamezen objekt State.
- `build()` sestavi UI. Ko povečam števec z `setState()`, se State označi kot `dirty` (potreben je nov build). Po izrisu ni več označen za ponovno gradnjo (`clear`).
- `didUpdateWidget()` se pokliče, ko se spremeni konfiguracija widgeta; `dispose()` pa ob dokončni odstranitvi State.

Diagram je poenostavljen: ne prikazuje `deactivate()` in morebitnega `activate()`. Pritisk Home sam po sebi ne uniči State objekta, zato se števec ob vrnitvi praviloma ohrani.

---

## 2. Kako ustvarim Flutter projekt?

V Android Studiu lahko Flutter projekt ustvarim prek GUI-ja:

**File → New → New Flutter Project**

ali pa v terminalu:

```bash
flutter create --platforms=android,ios flutter_platform_demo
```

Ko projekt nastane, dobim skupno Flutter kodo in dva ločena nativna dela.

```text
flutter_platform_demo/
├── lib/main.dart                        # skupna Dart koda in UI
├── pubspec.yaml                         # paketi in assets
├── android/                             # Gradle, Kotlin, AndroidManifest.xml
├── ios/                                 # Xcode, Swift, Info.plist
└── test/                                # testi
```

Glavna ideja je: **UI in logika sta večinoma skupna, Android in iOS konfiguracija pa ostaneta ločeni.**

### Vstopna točka aplikacije

Vstopna točka skupne kode je `main()` v datoteki `lib/main.dart`. Z `runApp()` zaženemo korenski widget aplikacije:

```dart
void main() => runApp(const FlutterPlatformDemo());
```

`FlutterPlatformDemo` je `StatelessWidget`, ki vrne `MaterialApp`, ta pa kot začetni zaslon odpre `DemoScreen`.

### Ista aplikacija na Androidu in iOS

| Android | iOS |
| :---: | :---: |
| <img src="docs/images/android-screenshot.png" width="230" alt="Demo aplikacija na Androidu"> | <img src="docs/images/ios-screenshot.png" width="230" alt="Demo aplikacija na iOS"> |

Ista Dart koda in isti UI na obeh platformah.

### Kako v Dartu sestavim UI?

Flutter uporablja **deklarativni UI**, podobno kot Jetpack Compose. Namesto XML layouta v metodi `build()` opišem drevo widgetov.

Poenostavljen izsek števca iz `lib/main.dart` (znotraj objekta `State`):

```dart
@override
Widget build(BuildContext context) {
  return Column(
    children: [
      Text('Counter: $_counter'),
      FilledButton(
        onPressed: () => setState(() => _counter++),
        child: const Text('Increment'),
      ),
    ],
  );
}
```

Za primerjavo, enak princip v Jetpack Compose (ilustrativni primer):

```kotlin
@Composable
fun Counter() {
    var counter by remember { mutableStateOf(0) }
    Column {
        Text("Counter: $counter")
        Button(onClick = { counter++ }) { Text("Increment") }
    }
}
```

Pri Flutterju `setState()` zahteva ponovni `build()`, pri Compose pa sprememba opazovanega stanja sproži recomposition. V obeh primerih UI opisujem glede na trenutno stanje.

| Možnosti v Flutterju | Namen |
|---|---|
| `StatelessWidget` / `StatefulWidget` | Brez lastnega spremenljivega State / z lastnim State |
| Material / Cupertino / lastni widgeti | Material Design / videz iOS / poljubna zasnova |

To niso različni jeziki ali XML layouti: vsi uporabljajo isti deklarativni Flutter pristop v Dartu. Po potrebi lahko vgradim tudi nativni pogled (Platform View).

---

## 3. Od Dart kode do aplikacije

![Prevajanje Flutter kode](docs/briefing/compilation.svg)

Flutter Darta **ne** pretvori v Kotlin ali Swift. Pri mobilnih aplikacijah uporablja dva načina prevajanja:

- **JIT (Just-in-Time):** Dart VM med izvajanjem prevaja Dart v strojno kodo. To ni JVM. Omogoča tudi Hot Reload.
- **AOT (Ahead-of-Time):** Dart se že pred zagonom prevede v strojno kodo za ciljni procesor.

**Flutter Engine** je jedro Flutterja (večinoma C++). Vsebuje izvajalno okolje za Dart in skrbi za izris UI-ja, grafiko in besedilo. Priložen je tudi Release aplikaciji, saj prevedena Dart koda še vedno potrebuje te storitve. Kotlin oziroma Swift del povezuje Flutter z operacijskim sistemom.

### Build modes

| Način | Prevajanje | Hot Reload | Namen |
|---|---|---|---|
| Debug | JIT | Da | Razvoj |
| Profile | AOT | Ne | Merjenje zmogljivosti (DevTools) |
| Release | AOT | Ne | Distribucija |

**Android Studio:** izberem fizično napravo in Flutter konfiguracijo za `lib/main.dart`. V meniju Run izberem *Flutter Run main.dart in Profile Mode* (lahko tudi *Profile*, odvisno od plugina). Če možnosti ni, preverim izbrano napravo in konfiguracijo. Na emulatorju oziroma iOS simulatorju uporabljam Debug; za profiliranje uporabim fizično napravo.

```bash
flutter run --debug
flutter run --profile
flutter run --release
```

### Moje meritve

| Build mode | Android APK | Čas gradnje | iOS .app | Čas gradnje |
|---|---:|---:|---:|---:|
| Debug | 190,56 MB | 16 s | 146,17 MB | 31 s |
| Profile | 28,48 MB | 17 s | 23,00 MB | 30 s |
| Release | 15,77 MB | 31 s | 15,02 MB | 28 s |

Release je manjši tudi zaradi optimizacij in odstranjevanja neuporabljene kode (tree shaking). Časi kažejo trajanje celotne gradnje, ne hitrosti izvajanja aplikacije.

*Meritve so bile izvedene pri ponovnih gradnjah pred zadnjim manjšim popravkom. Android Debug vsebuje več arhitektur, Profile in prikazani Release sta ARM64; 31 s vključuje gradnjo treh Release APK-jev. iOS Debug je za simulator, Profile/Release sta nepodpisani gradnji za napravo. Android meri stisnjene APK-je, iOS zasedenost .app na disku. Zato številke niso neposredno primerljive.*

---

## 4. MethodChannel – kako iz Darta dostopam do native kode?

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

V moji aplikaciji iz Darta preberem stanje baterije z enim klicem:

```dart
static const _batteryChannel = MethodChannel('pora.platform/battery');
final level = await _batteryChannel.invokeMethod<int>('getBatteryLevel');
```

Na obeh platformah registriram isto ime kanala (`pora.platform/battery`) in obravnavam isto metodo (`getBatteryLevel`).

### Android – Kotlin (`MainActivity.kt`)

```kotlin
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "pora.platform/battery",
        ).setMethodCallHandler { call, result ->
            if (call.method != "getBatteryLevel") {
                result.notImplemented()
                return@setMethodCallHandler
            }

            val batteryManager = getSystemService(Context.BATTERY_SERVICE) as BatteryManager
            val level = batteryManager.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY)
            if (level >= 0) {
                result.success(level)
            } else {
                result.error("battery_unavailable", "Battery level is unavailable", null)
            }
        }
    }
}
```

`BatteryManager` vrne odstotek baterije. `result.success()` ga pošlje nazaj v Dart.

### iOS – Swift (`AppDelegate.swift`)

Izsek metode znotraj razreda `AppDelegate`:

```swift
func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
  GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  let channel = FlutterMethodChannel(
    name: "pora.platform/battery",
    binaryMessenger: engineBridge.applicationRegistrar.messenger()
  )
  channel.setMethodCallHandler { call, result in
    guard call.method == "getBatteryLevel" else {
      result(FlutterMethodNotImplemented)
      return
    }

    UIDevice.current.isBatteryMonitoringEnabled = true
    let level = UIDevice.current.batteryLevel
    guard level >= 0 else {
      result(FlutterError(
        code: "battery_unavailable",
        message: "Battery level is unavailable",
        details: nil
      ))
      return
    }
    result(Int(level * 100))
  }
}
```

`UIDevice` vrne vrednost od 0 do 1 (ali negativno vrednost, če ni na voljo), zato jo pomnožim s 100. Ob napaki obe implementaciji vrneta `battery_unavailable`.

Flutter torej omogoča isti Dart klic, čeprav je nativna implementacija različna. Izseka izpuščata uvoze in nerelevantno zagonsko kodo.

---

## 5. Manifest – ali je skupen?

**Ni skupen.** To je ena izmed glavnih stvari, ki jih želim pokazati.

| Datoteka | Namen |
|---|---|
| `pubspec.yaml` | Flutter paketi, assets, osnovni podatki projekta |
| `android/app/src/main/AndroidManifest.xml` | Android dovoljenja, komponente, intent filtri |
| `ios/Runner/Info.plist` | iOS nastavitve in opisi dostopa do zasebnih podatkov |

Za kamero moram torej še vedno posebej urediti obe platformi.

**Android:**
```xml
<uses-permission android:name="android.permission.CAMERA" />
```

**iOS:**
```xml
<key>NSCameraUsageDescription</key>
<string>Camera access is requested only to demonstrate runtime permission handling.</string>
```

---

## 6. Permission handler – kako deluje?

Za delo z dovoljenji sem uporabil plugin `permission_handler`.

Iz Darta lahko najprej preverim stanje:

```dart
final status = await Permission.camera.status;
```

in nato zahtevam dovoljenje:

```dart
final status = await Permission.camera.request();
if (status.isPermanentlyDenied) {
  await openAppSettings();
}
```

Pomembno je:

- plugin poenostavi uporabo,
- **ne** odpravi pa zahtev operacijskega sistema,
- zato moram še vedno pravilno nastaviti **AndroidManifest.xml** in **Info.plist**.

Na Androidu sem preveril zahtevo, zavrnitev, odobritev in trajno zavrnitev. Na iOS simulatorju sem preveril stanje dovoljenja, sistemskega dialoga pa v tem okolju nisem mogel zanesljivo pokazati.

| Android: zahteva | Android: zavrnitev | Android: odobritev |
|---|---|---|
| <img src="docs/images/android-permission-prompt.png" width="155" alt="Zahteva"> | <img src="docs/images/android-permission-denied.png" width="155" alt="Zavrnitev"> | <img src="docs/images/android-permission-granted.png" width="155" alt="Odobritev"> |

---

## 7. Primeri uporabe Flutterja

- Spletne trgovine in naročanje izdelkov.
- Mobilno bančništvo in osebne finance.
- Aplikacije za zdravje in šport.
- Navigacija in načrtovanje poti.
- Izobraževalne aplikacije.
- Upravljanje pametnega doma in IoT naprav.
- Poslovne aplikacije za zaposlene.
- Hitri prototipi aplikacij za Android in iOS.

---

## 8. Kaj je glavna ugotovitev?

Flutter omogoča, da velik del aplikacije napišem enkrat, vendar to **ni popolna platformna neodvisnost**.

Še vedno moram razumeti:

- kako deluje življenjski cikel,
- kako se aplikacija prevaja,
- kako delujejo manifesti,
- kako dostopam do native kode,
- in kako se obnašajo dovoljenja na posamezni platformi.

Zame je to glavni razlog, zakaj je Flutter dober primer za predmet **Platformno odvisen razvoj aplikacij**.


[Flutter build modes](https://docs.flutter.dev/testing/build-modes) · [Flutter arhitektura](https://docs.flutter.dev/resources/architectural-overview) · [AppLifecycleState](https://api.flutter.dev/flutter/dart-ui/AppLifecycleState.html)
