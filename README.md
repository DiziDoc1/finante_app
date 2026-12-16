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
La pornire se deschide **panoul central (Acasă)** cu modulele **Finanțe** și
**Alimentație**, fiecare cu un rezumat. Butonul din colțul stânga-sus sau gestul Înapoi
(de pe prima filă) duce înapoi la Acasă.

**Animații** (`lib/ui/motion.dart`, după principiile iOS): modulul se deschide cu zoom din
carte, filele se schimbă cu estompare, luna/ziua alunecă în sensul schimbării (și se poate
schimba cu un gest orizontal pe Panou și pe Azi), subcategoriile se desfac lin, graficele
cresc la deschidere, sumele și caloriile „se derulează”, cartele se micșorează ușor la
apăsare, cu vibrație scurtă pe telefon. Dacă în Android e pornit „Elimină animațiile”,
aplicația nu animă nimic.

### Alimentație
- **Profil:** sex, anul nașterii, înălțime, greutate actuală și dorită, activitate, ritm
  (0,25–0,75 kg/săpt.). Ținta zilnică: metabolism Mifflin–St Jeor × activitate minus
  deficitul ritmului (0,5 kg/săpt. ≈ 550 kcal), niciodată sub 1500 kcal (bărbați) /
  1200 kcal (femei); fără deficit dacă IMC < 18,5. Proteine 1,6 g/kg, grăsimi 27%.
- **Azi:** inelul de calorii, bare pentru macronutrienți, cele 4 mese. „+” deschide
  căutarea (fără diacritice; cele folosite des apar primele), cantitate în grame sau
  bucăți/porții. Ce nu există în catalog se adaugă ca „Aliment nou” (valori la 100 g).
- Catalogul inclus (`assets/foods_ro.json`, ~290 alimente din Moldova/România) are
  valori **aproximative**. Fiecare linie din jurnal păstrează valorile din momentul notării.
- **Istoric** (7/30 zile față de țintă), **Greutate** (media pe 7 zile, data estimată
  pentru țintă), **Sfaturi** (reguli locale: peste/sub țintă, proteine, dulciuri,
  alcool, gustări, legume, stagnare) și, opțional, un **plan de mese de la Claude**
  (aceeași cheie API; se trimit doar agregate, afișate înainte de trimitere).
- Jurnalul, greutățile, profilul și alimentele proprii se sincronizează ca Finanțele.
  Sfaturile sunt orientative, nu sfat medical.

### Finanțe
- Importă extrase **maib PDF** (mai multe luni deodată, fără dubluri).
- Citește notificările de plată pe Android (Google Wallet și aplicația maib: „Achitare cu
  succes în sumă de…”, „Transferul în sumă de…”). La importul extrasului, plățile și
  transferurile din notificări sunt înlocuite cu rândurile din extras (aceeași sumă și
  același semn, același card). O notificare venită după ce extrasul e importat nu mai
  adaugă nimic, iar aceeași plată anunțată de Google Wallet și de maib apare o singură dată.
- **Analiză după import:** după fiecare extras (și pe PC, după fiecare sincronizare)
  aplicația scoate dublurile rămase și recunoaște transferurile între cardurile tale.
  Butonul *Setări → Date → Verifică și corectează datele* face același lucru pe tot
  istoricul.
  Necesită **Acces la notificări** (Setări → Notificări bancare → Permite). Dacă Android
  arată „Setare restricționată”: Setări → Aplicații → Finanțe → ⋮ → „Permite setările
  restricționate”, apoi din nou Permite. După ce dai accesul, aplicația preia și
  notificările maib deja afișate.
  **Ce se salvează:** doar notificările aplicațiilor urmărite (Google Wallet, maib), nu
  toate. Codurile de unică folosință (OTP, 3-D Secure, parole) nu se salvează deloc. Din
  notificările care nu sunt plăți rămâne în jurnal doar o amprentă (pentru dubluri), fără
  text. Jurnalul stă doar pe telefon: cele nerecunoscute se șterg după 7 zile, restul după
  90.
- Pe **Panou**, plăcile Cheltuieli / Venituri / Transferuri se pot apăsa: deschid lista
  tranzacțiilor de acel tip pentru luna aleasă. Pe telefon, gestul Înapoi duce la Panou.
- **Venituri:** Salariu, Transferuri primite (P2P, MIA) și alte venituri (cashback).
  Mutările între conturile tale (A2A) nu sunt nici venit, nici cheltuială; banii trimiși
  altor persoane apar separat.
  **Cardurile și conturile tale** (Setări) se învață din extrase și se pot corecta: un
  transfer pe/de pe unul dintre ele (de ex. „către cardul ***6895” sau o ieșire de pe un
  card și o intrare de aceeași sumă pe altul, la cel mult 2 zile) e trecut la „Transfer
  între conturile tale”, nu la venituri. Un transfer returnat pe același card nu e atins;
  o categorie aleasă manual nu se schimbă.
  **Alte carduri** (de ex. un card Revolut adăugat în Google Wallet): plățile lor nu se
  socotesc. Cardurile anunțate de aplicația maib intră singure în listă. Cardurile ignorate
  apar în Setări, unde „E al meu” le trece la cardurile tale și readuce plățile lor. Panoul arată „Din venituri” (cât s-a cheltuit, cât s-a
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
1. **PC:** pornește aplicația. Instalatorul a pus deja regula de firewall (doar rețele private).
   Dacă totuși Windows Firewall întreabă, bifează doar **Rețele private**.
2. **PC → Setări → Importă extras maib (PDF)**. Extrasul îl descarci din aplicația maib.
3. **Telefon → Setări → Sincronizare → Scanează codul QR** afișat pe PC (Setări → Arată codul QR).
4. **Telefon → Setări → Notificări → Acordă acces**. Fă o plată de test și verifică în
   „Ultimele notificări” că a fost recunoscută. Dacă un format nu e recunoscut, pornește
   „Mod diagnostic” (se oprește singur după 30 de minute) și trimite-mi textul notificării.
5. Opțional: **Setări → Sfaturi AI → Adaugă cheie** (cheie API de pe console.anthropic.com).

Baza de date: `%APPDATA%\Finante\Finante\finante.sqlite` (calea exactă apare în Setări).

## Securitate
- **Sincronizarea telefon ↔ PC e criptată (HTTPS), iar dispozitivele se verifică reciproc la
  fiecare sincronizare.** La prima pornire PC-ul își face un certificat propriu, iar codul
  QR conține amprenta lui: telefonul vorbește doar cu PC-ul care are acel certificat. La
  asocierea manuală (adresă + cod), PC-ul dovedește că știe codul înainte ca telefonul să
  trimită ceva. Telefonul își face la asociere o cheie proprie; înainte de fiecare
  sincronizare PC-ul îi dă o provocare nouă, iar telefonul o semnează. Doar atunci primește
  acces la date, pentru 10 minute.
- **Un telefon nou se poate asocia doar cât timp codul QR e afișat pe PC** (cel mult 10
  minute). În Setări pe PC apare lista „Telefoane asociate”, de unde poți elimina un
  telefon. **Cod nou** deconectează toate telefoanele.
- Telefonul notează modificările în ora PC-ului, deci un ceas greșit nu decide ce
  modificare rămâne.
- Serverul de pe PC răspunde doar adreselor din rețeaua locală. Instalatorul adaugă o
  regulă în Windows Firewall: portul 8787 e deschis doar în rețelele private, pentru
  rețeaua locală, și blocat în rețelele publice (Windows cere o singură dată acordul de
  administrator; actualizările nu îl mai cer).
- **După actualizarea de la o versiune mai veche de 1.3.0:** pe telefon scanează din nou
  codul QR de pe PC (sincronizarea veche, necriptată, nu mai e acceptată).
- Actualizarea din aplicație instalează doar un fișier semnat de același autor ca aplicația
  instalată (Android: același pachet și aceeași cheie; Windows: același certificat).
- Acțiunile din CI sunt fixate pe commit-uri exacte; `ci.yml` verifică fiecare ramură și PR
  cu chei de unică folosință, fără să publice nimic.

## Structură (pe funcții, ușor de extins)
```
lib/core/db/            drift: tabele, migrări, sincronizare LWW
lib/core/sync/          server (PC, port 8787) și client (telefon)
lib/features/import/    parser extras maib PDF, parser notificări, import
lib/features/categories reguli, categorizator, ecrane
lib/features/stats/     panou, statistici
lib/features/insights/  motor de sfaturi, consilier AI
lib/features/home/      panoul central (Acasă)
lib/features/nutrition/ alimentație: catalog, calcule, reguli, ecrane
lib/features/settings/  setări
lib/l10n/               traduceri: app_ro.arb (șablon), app_ru.arb, app_en.arb
android/.../BankNotificationListener.kt   ascultătorul de notificări
```
O funcție nouă = un folder nou în `lib/features/`, plus un tab în `lib/app.dart`
(`FinanceShell` / `NutritionShell`); un modul nou = o carte în `hub_screen.dart` și un
shell în `app.dart`.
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
