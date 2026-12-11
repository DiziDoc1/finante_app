# Finanțe — analiza cheltuielilor (Windows + Android)

Aplicație Flutter. **PC-ul (Windows) ține baza de date principală** și rulează un server
de sincronizare. **Telefonul (Android)** citește notificările de plată (Google Wallet, maib)
și le trimite pe PC prin Wi-Fi-ul de acasă.

## Descărcare (fără instalare de Flutter)
- **Telefon:** https://github.com/DiziDoc1/finante_app/releases/latest/download/Finante.apk
  (Play Protect blochează instalarea din browser: vezi
  [Android: „Aplicație blocată…”](#android-aplicație-blocată-pentru-protecția-dispozitivului))
- **PC (Windows):** https://github.com/DiziDoc1/finante_app/releases/latest/download/Finante-Setup.exe
  (instalează aplicația și pune iconița „Finanțe” pe Desktop)

Ambele sunt semnate digital. Le construiește automat GitHub Actions la fiecare
modificare (`.github/workflows/release.yml`). Cât timp depozitul e privat, linkurile merg
doar dacă ești autentificat pe GitHub cu un cont care are acces la el (și pe telefon, în
browser). Pe PC-urile cu Smart App Control vezi secțiunea
[Windows: Smart App Control și SmartScreen](#windows-smart-app-control-și-smartscreen).

## Ce face
- Importă extrase **maib PDF** (mai multe luni deodată, fără dubluri). La fiecare import
  verifică sumele citite cu „Total ieșiri/intrări” din extras și avertizează dacă nu se
  potrivesc. Plățile încă „în procesare” intră provizoriu (iconița clepsidră) și sunt
  înlocuite de rândul definitiv din extrasul următor. Comisionul e afișat separat, dar nu
  se mai scade de două ori (în extras e deja inclus în suma operațiunii).
- Citește notificările de plată pe Android. La importul extrasului, plățile din notificări
  sunt potrivite automat cu rândurile din extras.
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
   „Mod diagnostic” și trimite-mi textul notificării.
5. Opțional: **Setări → Sfaturi AI → Adaugă cheie** (cheie API de pe console.anthropic.com).

Baza de date: `%APPDATA%\Finante\Finante\finante.sqlite` (calea exactă apare în Setări → Despre).

## Securitate
- **Sincronizarea telefon ↔ PC e criptată (HTTPS), iar dispozitivele se verifică reciproc la
  fiecare sincronizare.** La prima pornire PC-ul își face un certificat propriu, iar codul
  QR conține amprenta lui: telefonul vorbește doar cu PC-ul care are acel certificat. La
  asocierea manuală (adresă + cod), PC-ul dovedește că știe codul înainte ca telefonul să
  trimită ceva. La rândul lui, telefonul își face la asociere o cheie proprie, pe care PC-ul
  o reține. Înainte de fiecare sincronizare PC-ul îi dă o provocare nouă, iar telefonul o
  semnează cu cheia lui; doar atunci primește acces la date, pentru 10 minute. Cine a aflat
  doar codul de asociere nu ajunge la date.
- **Un telefon nou se poate asocia doar cât timp codul QR e afișat pe PC** (cel mult 10
  minute). În Setări pe PC apare lista „Telefoane asociate”, de unde poți elimina un
  telefon. **Cod nou** deconectează toate telefoanele.
- **Ceasul dispozitivelor nu mai contează pentru date.** Telefonul notează modificările în
  ora PC-ului (diferența o măsoară la fiecare sincronizare), iar o modificare făcută peste
  o versiune o înlocuiește întotdeauna, oricât de greșit ar fi ceasul.
- Serverul de pe PC răspunde doar adreselor din rețeaua locală. Instalatorul adaugă o
  regulă în Windows Firewall: portul 8787 e deschis doar în rețelele private, pentru
  rețeaua locală, și închis în rețelele publice. Windows cere o singură dată acordul de
  administrator pentru asta.
- **După actualizarea de la o versiune mai veche:** codul de asociere a circulat până acum
  necriptat prin Wi-Fi. Pe PC apasă **Setări → Cod nou**, apoi pe telefon scanează din nou
  codul QR.
- **Modul diagnostic** (notificări de la orice aplicație) se oprește singur după 30 de
  minute. Notificările nerecunoscute se șterg din jurnal după 7 zile, restul după 90.

## Actualizări
Când pe GitHub apare o versiune nouă, sus în aplicație apare bara **Versiune nouă … →
Actualizează** (verificare la pornire și apoi la 6 ore; și din Setări → Actualizări →
Verifică acum).
- **Telefon:** descarcă `Finante.apk` și deschide instalarea Android. Prima dată Android
  cere permisiunea „Instalarea aplicațiilor necunoscute” pentru Finanțe.
- **PC:** descarcă `Finante-Setup.exe`, închide aplicația, instalează și o pornește din nou.
- Se instalează doar un fișier semnat de același autor ca aplicația instalată (Android:
  aceeași cheie; Windows: același certificat). Versiunea din Microsoft Store se
  actualizează prin Store.
- **Cât timp depozitul e privat**, GitHub nu arată versiunile fără autentificare. Pe fiecare
  dispozitiv: Setări → Actualizări → Token GitHub. Tokenul îl faci pe GitHub: Settings →
  Developer settings → Fine-grained tokens → acces doar la depozitul `finante_app`,
  permisiunea **Contents: Read-only**. Se păstrează criptat pe dispozitiv. Dacă depozitul
  devine public, tokenul nu mai e necesar.
- Build-urile locale (`flutter run`) nu caută actualizări.

## Mărimea APK-ului
Recunoașterea textului (bonuri) și scanarea codului QR (asociere) vin din **Google Play
Services**, nu sunt incluse în APK: telefonul le descarcă o dată, imediat după instalare (e
nevoie de internet și de Google Play Services). APK-ul conține doar arhitecturile ARM ale
telefoanelor (fără x86_64, folosit de emulatoare).

## Android: „Aplicație blocată pentru protecția dispozitivului”
Google Play Protect („protecție îmbunătățită împotriva fraudei”) blochează instalarea din
**browser, mesagerie sau manager de fișiere** a aplicațiilor care cer acces la notificări,
SMS sau accesibilitate. Finanțe citește notificările băncii, deci APK-ul descărcat din
browser e blocat, iar butonul OK nu are opțiunea „Instalează oricum”. Semnătura sau alte
setări ale APK-ului nu schimbă asta. Variante:

1. **De pe PC, prin cablu USB (merge acum):** pe telefon pornește *Opțiuni dezvoltator →
   Depanare USB*, conectează-l la PC și rulează `Instaleaza-telefon.bat` (folosește `adb`;
   dacă lipsește, îl descarcă de la Google). Instalarea prin adb nu trece prin această
   verificare. Actualizările ulterioare le instalează aplicația însăși (butonul
   Actualizează), nu browserul; dacă Play Protect le blochează și pe acestea, repetă pasul 1.
2. **Google Play, test intern (soluția de durată):** cont Google Play Console (taxă unică),
   aplicația pe pista „Internal testing”, până la 100 de testeri invitați prin e-mail.
   Instalarea din Play nu e blocată, iar din 2027 Google cere oricum dezvoltator verificat
   pentru aplicațiile instalate pe telefoanele certificate.
3. Oprirea Play Protect pe telefon nu e recomandată: lasă telefonul fără protecție.

## Windows: Smart App Control și SmartScreen
Instalatorul e semnat cu un certificat autosemnat. Pe un PC cu **Smart App Control**
pornit, Windows îl blochează fără opțiunea „Rulează oricum”, iar SmartScreen avertizează
la prima rulare. Smart App Control acceptă doar semnături de la o autoritate din programul
Microsoft Trusted Root; un certificat autosemnat nu ajunge, nici dacă e instalat ca de
încredere pe PC. Variante:

1. **Microsoft Store (gratuit, recomandat).** Contul de dezvoltator individual în Partner
   Center e gratuit. Magazinul semnează pachetul cu certificatul Microsoft, deci aplicația
   pornește fără blocări, și o actualizează singur. Pași:
   1. Înregistrează-te pe https://storedeveloper.microsoft.com (cont individual).
   2. În Partner Center creează aplicația și rezervă numele „Finanțe”.
   3. Din **Product identity** copiază în GitHub → Settings → Secrets and variables →
      Actions → **Variables**: `MSIX_IDENTITY_NAME` (Package/Identity/Name),
      `MSIX_PUBLISHER` (Package/Identity/Publisher, începe cu `CN=`) și
      `MSIX_PUBLISHER_DISPLAY_NAME`.
   4. La următoarea modificare pe `main`, GitHub Actions face și pachetul
      `store-msix` (în pagina rulării, la Artifacts). Îl încarci în Partner Center la
      „Packages”.
   5. La „Visibility” poți alege ca aplicația să nu apară în căutare (doar cu link direct)
      sau „Private audience” (doar conturile Microsoft alese). Magazinul cere și o
      pagină cu politica de confidențialitate, pentru că aplicația lucrează cu date
      financiare.
   6. După certificare instalezi „Finanțe” din Microsoft Store. Înainte, fă o copie a
      bazei de date (calea e în Setări): versiunea din Store își ține datele în folderul
      ei, iar trecerea datelor din versiunea instalată cu `Finante-Setup.exe` nu a fost
      verificată.
2. **Certificat de semnare cumpărat** (OV, de la o autoritate publică, cu plată anuală;
   din martie 2026 valabil cel mult 460 de zile). Din 2023 cheia unui astfel de certificat
   stă obligatoriu pe un token hardware sau într-un serviciu cloud al emitentului, deci
   de obicei nu se poate exporta ca fișier PFX. Semnarea în CI trebuie atunci făcută prin
   unealta cloud a emitentului; secretele `WINDOWS_PFX_B64` / `WINDOWS_PFX_PASSWORD` merg
   doar pentru un certificat care se poate exporta.
3. **Azure Artifact Signing** (fost Trusted Signing) e ieftin, dar pentru persoane
   fizice e disponibil doar în SUA și Canada.
4. Oprirea Smart App Control nu e recomandată: scade protecția PC-ului pentru toate
   aplicațiile. (În versiunile Windows 11 actualizate se poate porni din nou din Windows
   Security.)

## Verificări automate
- `.github/workflows/release.yml` rulează doar pe `main`: semnează, verifică și publică.
- `.github/workflows/ci.yml` rulează pe orice altă ramură și pe pull request-uri, fără
  cheile reale și fără să publice: analiză, teste, APK semnat cu o cheie de unică
  folosință, instalatorul Windows și pachetul MSIX instalate și pornite pe mașina de test
  (inclusiv sincronizarea prin HTTPS și regulile de firewall).

## Structură (pe funcții, ușor de extins)
```
lib/core/db/            drift: tabele, migrări, sincronizare LWW
lib/core/sync/          server HTTPS (PC, port 8787), client (telefon), certificat și verificări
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
