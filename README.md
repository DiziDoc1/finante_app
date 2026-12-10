# Finanțe — analiza cheltuielilor (Windows + Android)

Aplicație Flutter. **PC-ul (Windows) ține baza de date principală** și rulează un server
de sincronizare. **Telefonul (Android)** citește notificările de plată (Google Wallet, maib)
și le trimite pe PC prin Wi-Fi-ul de acasă.

## Descărcare (fără instalare de Flutter)
- **Telefon:** https://github.com/DiziDoc1/finante_app/releases/latest/download/Finante.apk
- **PC (Windows):** https://github.com/DiziDoc1/finante_app/releases/latest/download/Finante-Setup.exe
  (instalează aplicația și pune iconița „Finanțe” pe Desktop)

Ambele sunt semnate digital. Le construiește automat GitHub Actions la fiecare
modificare (`.github/workflows/release.yml`).

**Prima instalare pe telefon:** Google Play Protect blochează instalarea din browser
a aplicațiilor care citesc notificările (protecția anti-fraudă). Instalează o dată
prin cablu USB, de pe PC (pe telefon: Setări → Opțiuni dezvoltator → Depanare USB):
```
adb install -r Finante.apk
```

**Actualizări:** aplicația verifică singură, la pornire, dacă pe GitHub există o
versiune nouă (și manual din Setări → Actualizări). Pe telefon descarcă APK-ul și
deschide instalarea Android (prima dată cere „Instalare aplicații necunoscute”
pentru Finanțe); pe PC rulează installerul silențios și repornește aplicația.
Codul: `lib/features/update/`, `UpdateInstaller.kt`.

## Ce face
- Importă extrase **maib PDF** (mai multe luni deodată, fără dubluri).
- Citește notificările de plată pe Android (Google Wallet și aplicația maib: „Achitare cu
  succes în sumă de…”, „Transferul în sumă de…”). La importul extrasului, plățile din
  notificări sunt potrivite automat cu rândurile din extras.
  Necesită **Acces la notificări** (Setări → Notificări bancare → Permite). Dacă Android
  arată „Setare restricționată”: Setări → Aplicații → Finanțe → ⋮ → „Permite setările
  restricționate”, apoi din nou Permite. După ce dai accesul, aplicația preia și
  notificările maib deja afișate.
- **Venituri:** Salariu, Transferuri primite (P2P, MIA) și alte venituri (cashback).
  Mutările între conturile tale (A2A) nu sunt nici venit, nici cheltuială; banii trimiși
  altor persoane apar separat. Panoul arată „Din venituri” (cât s-a cheltuit, cât s-a
  trimis, cât a rămas și pe ce categorii s-au dus banii), iar Statistici graficul
  „Venituri și cheltuieli” pe luni.
- Categorii: Sport, Automobil (Combustibil, Piese/Accesorii, Service), Produse,
  Divertisment, Facturi, Altele. Le poți edita, iar regulile învață din corecturile tale
  („Ține minte pentru acest comerciant”).
- Ecrane: panou (grafic plăcintă, top comercianți), statistici pe luni, bugete.
- Sfaturi de economisire (reguli locale) și, opțional, un plan făcut de Claude AI
  (se trimit doar totaluri, nu tranzacții sau IBAN).
- **Bon fiscal (telefon):** Tranzacții → Adaugă → Fotografiază bonul. Textul se citește pe
  telefon (ML Kit, fără internet). Magazinul, suma, data și produsele se completează în
  editor: le verifici și apeși Salvează. Merge și cu o poză din galerie. Pe PC plățile cash
  se adaugă manual.
- **Limbi:** română, rusă, engleză (Setări → Limbă). Alegerea se salvează în baza de date.
- Ecranele arată câte o lună. Dacă luna curentă nu are încă tranzacții, aplicația
  deschide ultima lună cu date. După import trece direct pe luna extrasului.

## Pornire din cod sursă (pentru dezvoltare)
Cerințe: Flutter 3.50+, Visual Studio 2022 cu „Desktop development with C++” (pentru Windows),
Android SDK (pentru telefon).

```
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run -d windows
```

Pe telefon (conectat prin USB, cu „Depanare USB” activă):
```
flutter run --release
```
sau `flutter build apk --release` și instalezi `build/app/outputs/flutter-apk/app-release.apk`.

## Primii pași
1. **PC:** pornește aplicația. La prima pornire Windows Firewall întreabă: bifează **Rețele private**.
2. **PC → Setări → Importă extras maib (PDF)**. Extrasul îl descarci din aplicația maib.
3. **Telefon → Setări → Sincronizare → Scanează codul QR** afișat pe PC (Setări → Arată codul QR).
4. **Telefon → Setări → Notificări → Acordă acces**. Fă o plată de test și verifică în
   „Ultimele notificări” că a fost recunoscută. Dacă un format nu e recunoscut, pornește
   „Mod diagnostic” și trimite-mi textul notificării.
5. Opțional: **Setări → Sfaturi AI → Adaugă cheie** (cheie API de pe console.anthropic.com).

Baza de date: `%APPDATA%\md.finante\finante_app\finante.sqlite` (calea exactă apare în Setări).

## Structură (pe funcții, ușor de extins)
```
lib/core/db/            drift: tabele, migrări, sincronizare LWW
lib/core/sync/          server (PC, port 8787) și client (telefon)
lib/features/import/    parser extras maib PDF, parser notificări, import
lib/features/categories reguli, categorizator, ecrane
lib/features/stats/     panou, statistici
lib/features/insights/  motor de sfaturi, consilier AI
lib/features/settings/  setări
lib/l10n/               traduceri: app_ro.arb (șablon), app_ru.arb, app_en.arb
android/.../BankNotificationListener.kt   ascultătorul de notificări
```
O funcție nouă = un folder nou în `lib/features/`, plus un tab în `lib/app.dart`.
Tabelele noi se adaugă în `tables.dart` (cu `SyncColumns`), cu `schemaVersion` mărit
și o migrare în `database.dart`.

## Iconița aplicației
Sursa e `assets/icon/app_icon.png` (plus `app_icon_foreground.png` pentru iconița adaptivă
Android). După ce schimbi imaginea, rulezi:
```
dart run flutter_launcher_icons
```
Comanda regenerează `android/app/src/main/res/mipmap-*` și `windows/runner/resources/app_icon.ico`.
Pe PC, iconița de pe Desktop se actualizează după ce rulezi din nou `Instaleaza.bat`.

## Traduceri
Textele interfeței sunt în `lib/l10n/app_*.arb`. Un text nou se adaugă în toate cele trei
fișiere (cu aceeași cheie), apoi `flutter gen-l10n` (rulează și automat la `flutter run`).
În cod se folosește `tr.cheie` (din `lib/l10n/l10n.dart`), care merge și în afara widget-urilor.
Categoriile implicite se traduc după id. Cele create sau redenumite de utilizator rămân
cum au fost scrise. Parserele pentru extrasul maib și notificări citesc textul băncii
(în română) și nu depind de limba aleasă.

## Teste
```
flutter test
```
Testele folosesc un extras PDF **sintetic** (`test/helpers/fake_maib_pdf.dart`), fără date reale.
