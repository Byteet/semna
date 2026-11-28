<h1 align="center">
  <a href="https://semna.md"><img src="docs/assets/icon.png" alt="Semna" width="64" valign="middle" /></a> Semna
</h1>

<p align="center">
  <a href="https://github.com/Byteet/semna/releases/latest"><img src="https://img.shields.io/github/v/release/Byteet/semna?style=flat&label=versiune&color=23287A" alt="Ultima versiune" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/licen%C8%9B%C4%83-MIT-23287A?style=flat" alt="Licență: MIT" /></a>
  <img src="https://img.shields.io/badge/macOS%20%C2%B7%20Apple%20Silicon-23287A?style=flat&logo=apple&logoColor=white" alt="Platformă: macOS pe Apple Silicon" />
  <img src="https://img.shields.io/badge/Windows%20%C2%B7%20Linux-%C3%AEn%20cur%C3%A2nd-D84329?style=flat" alt="Windows și Linux: în curând" />
  <img src="https://img.shields.io/badge/limbi-RO%20%C2%B7%20RU%20%C2%B7%20EN-23287A?style=flat" alt="Limbi: română, rusă, engleză" />
  <img src="https://img.shields.io/badge/telemetrie-niciuna-D84329?style=flat" alt="Fără telemetrie" />
</p>

<p align="center">
  <sub><a href="README.md">English</a> · <b>Română</b> · <a href="README.ru.md">Русский</a></sub>
</p>

<h2 align="center">Semnătura electronică cu token USB, nativ pe Mac.</h2>

<p align="center">
  Semna semnează cu tokenurile USB emise de STISC (SafeNet eToken, ePass2003, bit4id), nativ pe Mac-urile cu Apple Silicon. Semnați și verificați PDF-uri și alte fișiere și semnați pe msign.gov.md: Semna răspunde la aceeași adresă locală ca MoldSign Server, deci site-ul o găsește acolo unde se așteaptă. Gratuit și open source. Fără Java, fără Rosetta, fără cont, iar nimic nu pleacă de pe Mac decât dacă semnătura are nevoie de o marcă temporală sau de verificarea unui certificat.
</p>

<p align="center"><sub>Funcționează cu tokenurile USB emise de STISC. Cartea electronică de identitate (eID) nu este acceptată.</sub></p>

<h3 align="center"><a href="https://github.com/Byteet/semna/releases/latest"><ins>Descărcați pentru macOS</ins></a> &nbsp;·&nbsp; <a href="https://semna.md"><ins>semna.md</ins></a> &nbsp;·&nbsp; <a href="https://semna.md/ghiduri"><ins>Ghid →</ins></a></h3>

<p align="center">
  <img src="docs/assets/readme-hero.png" alt="Semna pe macOS: tokenul conectat cu certificatul său și un PDF gata de semnat" width="960" />
</p>

## Funcții

<table>
<tr>
<td width="50%" valign="middle">

### Semnați PDF-uri

Semnături PAdES care se deschid în orice cititor PDF, cu marcă temporală de încredere și date de validare pe termen lung, la alegere. Trageți ștampila vizibilă unde doriți și adăugați câte semnături are nevoie documentul.

[Ghid →](https://semna.md/ghiduri#sign-pdf)

</td>
<td width="50%"><img src="docs/assets/features/sign-pdf.png" alt="Plasarea ștampilei vizibile pe o pagină PDF" width="100%" /></td>
</tr>
<tr>
<td width="50%"><img src="docs/assets/features/sign-files.png" alt="Semnarea mai multor fișiere cu o singură semnătură XAdES" width="100%" /></td>
<td width="50%" valign="middle">

### Semnați orice fișier

XAdES-BES, XAdES-T și XAdES-C, separat, inclus în fișier sau adăugat la o semnătură existentă, plus CAdES (.p7s și .p7m). RSA cu SHA-256, SHA-384 sau SHA-512 și RSA-PSS când tokenul îl acceptă.

[Ghid →](https://semna.md/ghiduri#sign-files)

</td>
</tr>
<tr>
<td width="50%" valign="middle">

### Verificare

Verifică semnăturile PDF, XAdES și CAdES: integritatea, lista de încredere a Moldovei, mărcile temporale și, opțional, revocarea online. Exportați un raport PDF sau salvați exact versiunea care a fost semnată.

[Ghid →](https://semna.md/ghiduri#verify)

</td>
<td width="50%"><img src="docs/assets/features/verify.png" alt="O semnătură verificată, cu semnatarul, marca temporală și verificarea de încredere" width="100%" /></td>
</tr>
<tr>
<td width="50%"><img src="docs/assets/features/websites.png" alt="Aprobarea unei semnături cerute de un site" width="100%" /></td>
<td width="50%" valign="middle">

### Semnare pe site-uri

Dezactivată implicit. Odată pornită, Semna răspunde acolo unde site-urile așteaptă MoldSign Server. Pentru fiecare semnătură vedeți site-ul și documentul și introduceți PIN-ul, iar cereri pot trimite doar site-urile din lista dvs.

[Ghid →](https://semna.md/ghiduri#websites)

</td>
</tr>
<tr>
<td width="50%" valign="middle">

### Tokenul dvs.

Detectat în câteva secunde. Certificate, avertismente de expirare, detaliile tokenului, schimbarea PIN-ului sau a PUK-ului și deblocarea PIN-ului cu PUK.

[Ghid →](https://semna.md/ghiduri#token)

</td>
<td width="50%"><img src="docs/assets/features/token.png" alt="Tokenul conectat, cu certificatele și data expirării" width="100%" /></td>
</tr>
<tr>
<td width="50%"><img src="docs/assets/features/batch.png" alt="Semnarea unui lot de PDF-uri, cu rezultatul fiecărui fișier" width="100%" /></td>
<td width="50%" valign="middle">

### Semnare în lot

Semnați multe PDF-uri cu o singură introducere a PIN-ului și vedeți rezultatul pentru fiecare fișier. Fișierele existente nu sunt înlocuite niciodată.

[Ghid →](https://semna.md/ghiduri#batch)

</td>
</tr>
<tr>
<td width="50%" valign="middle">

### Criptare și ștergere sigură

Criptați cu parolă în formatul AES al MoldSign sau pentru titularul unui certificat (CMS). Suprascrieți fișierele înainte de a le șterge, cu o explicație cinstită despre ce înseamnă asta pe un SSD.

[Ghid →](https://semna.md/ghiduri#protect)

</td>
<td width="50%"><img src="docs/assets/features/protect.png" alt="Criptarea unui fișier pentru titularul unui certificat" width="100%" /></td>
</tr>
<tr>
<td width="50%"><img src="docs/assets/features/history.png" alt="Istoricul local al semnăturilor, cu căutare" width="100%" /></td>
<td width="50%" valign="middle">

### Istoric

Un jurnal local, cu căutare, al documentelor semnate, cu verificarea fișierelor modificate ulterior și export CSV. Nu păstrează conținutul documentelor și poate fi dezactivat.

[Ghid →](https://semna.md/ghiduri#history)

</td>
</tr>
</table>

În plus: deschideți fișiere din Finder sau din Dock (cele semnate merg la Verificare, celelalte la Semnare), iar interfața este în română, rusă și engleză.

## Confidențialitate

Totul se întâmplă pe Mac-ul dvs. Semna nu are telemetrie, analiză de utilizare, conturi sau verificări de actualizări. Singurele conexiuni de rețea pe care le face sunt:

- **Mărci temporale**, când cereți una, către serverul setat în Setări (implicit, serverul național).
- **Verificări OCSP și CRL** ale stării certificatelor, către adrese luate doar din certificate care duc la lista de încredere a Moldovei.
- **Legătura cu site-urile**, doar dacă o porniți. Ascultă pe acest Mac (127.0.0.1) și nu se conectează nicăieri în afară.

Istoricul semnăturilor și jurnalul activității site-urilor rămân pe Mac și nu conțin documente. PIN-ul ajunge doar la token și nu este salvat niciodată.

## Instalare

1. Descărcați `Semna-<versiune>.dmg` de pe [GitHub Releases](https://github.com/Byteet/semna/releases/latest) sau de pe [semna.md](https://semna.md). Fiecare versiune publică suma SHA-256 a fișierului DMG.
2. Deschideți-l și trageți Semna în Applications. Versiunile sunt semnate cu Developer ID și notarizate de Apple.
3. Instalați driverul tokenului (mai jos), introduceți tokenul și deschideți Semna.

Necesită macOS 26 sau mai nou, pe un Mac cu Apple Silicon.

### Driverele tokenurilor

Semna comunică cu tokenul prin driverul PKCS#11 făcut de producătorul acestuia și nu include niciun driver. Instalați driverul pentru tokenul dvs. din sursa oficială. [Ghidul driverelor de pe semna.md](https://semna.md/drivere) explică de care aveți nevoie, iar [`docs/drivers.json`](docs/drivers.json) enumeră toate bibliotecile, căile de instalare și sursele cunoscute.

| Token | Driver | Apple Silicon |
| --- | --- | --- |
| SafeNet eToken, Thales IDPrime | SafeNet Authentication Client | Da |
| bit4id | bit4id middleware | Da |
| Feitian ePass2003 | EnterSafe Castle | Da |
| ACS CryptoMate64, CryptoMate Nano | ACOS5 PKCS#11 | Nu, singurul driver macOS cunoscut este doar pentru Intel |

Semna găsește driverele singură. Caută, în această ordine, în dosarul de drivere ales în Setări (opțional), în interiorul aplicației (doar în versiunile locale de dezvoltare) și acolo unde le pun programele de instalare oficiale, inclusiv în dosarul de drivere al MoldSign. Pentru fiecare driver se folosește prima copie găsită, iar Setările arată unde a fost găsită fiecare.

Un driver rulează în Semna și vede PIN-ul, de aceea driverele găsite automat se încarcă doar din locuri pe care contul dvs. nu le poate modifica. Conturile de administrator pot modifica `/Applications`, așa că pentru ele o copie din `/Applications` (de exemplu, `native_lib` al MoldSign) apare în listă, dar nu se încarcă până nu alegeți singur dosarul ei în Setări.

## Ce înlocuiește Semna

| | MoldSign Desktop și Server | Semna |
| --- | --- | --- |
| Platformă | Java, cu propriul mediu de rulare | Swift și SwiftUI nativ, arm64 |
| Semnare PDF (PAdES) | Da | Da |
| XAdES | Da | Da |
| CAdES (.p7s, .p7m) | Nu | Da |
| Verificarea semnăturilor | Da | Da |
| Semnare pe site-uri | MoldSign Server, aplicație separată | Inclusă, oprită până o porniți |
| Criptare cu parolă | Da | Da, același format AES |
| Ștergere sigură | Da | Da |
| Reînnoirea certificatului prin STISC | Da | Nu, trimite la STISC |
| Gestionarea cardului (inițializare, resetare, import, CSR) | Da | Nu, intenționat |
| Windows | Da | Încă nu |

Semna și MoldSign Server nu pot răspunde site-urilor în același timp, pentru că ambele folosesc `localhost.cts.md:18443`. Semna poate opri pornirea automată a MoldSign Server și îl poate pune deoparte, apoi îl poate restaura.

## Semnare pe site-uri

Dezactivată implicit. O porniți din Site-uri, în bara laterală. Semna răspunde atunci pe `https://localhost.cts.md:18443`, unde site-urile așteaptă MoldSign Server, și pe `http://localhost.cts.md:18480`, folosit de unele site-uri precum business.maib.md. Măsuri de protecție, în [`BrowserBridge.swift`](Sources/SemnaCore/BrowserBridge.swift) și [`LocalIdentity.swift`](Sources/SemnaCore/LocalIdentity.swift):

- Un certificat propriu, autosemnat, valabil doar pentru `localhost.cts.md` și care nu este autoritate de certificare. Cheia este creată neexportabilă. Cheia STISC nu este folosită niciodată.
- Ascultă doar pe 127.0.0.1, cu TLS 1.2 sau mai nou pe portul securizat.
- O listă exactă de origini https, fără wildcard-uri, care pornește cu msign.gov.md și pe care o completați dvs. CORS doar pentru originea respectivă și verificarea antetului Host împotriva DNS rebinding.
- Pentru fiecare semnătură, o fereastră Semna arată site-ul și documentul. PIN-ul nu este reținut, se procesează o singură cerere odată, iar cererile expiră după 10 minute.
- Rezultatele rămân în memorie, se returnează o singură dată și doar site-ului care le-a cerut. `httpCallBackURL` este ignorat.

## Detalii de rețea

- **Mărci temporale:** se încearcă întâi https. Serverul național răspunde doar pe portul 80, așa că Semna revine la http. Un răspuns este acceptat doar dacă se potrivește cu amprenta documentului și cu un nonce aleator, este semnat corect și vine de la o autoritate de marcare temporală din lista de încredere. Cineva din rețea poate bloca o marcă temporală sau poate vedea că a fost cerută, împreună cu amprenta documentului, dar nu o poate falsifica.
- **OCSP și CRL:** adresele vin doar din certificate care duc la lista de încredere, deci un fișier semnat nu poate face Mac-ul să contacteze o adresă aleasă de el. Tot ce se descarcă prin http este semnat de emitent și verificat înainte de folosire.
- **Proxy:** se setează în Setări, altfel se folosește proxy-ul din macOS. Nu este folosit niciodată pentru legătura locală cu site-urile.

## Compilare din sursă

Necesită macOS 26 sau mai nou pe Apple Silicon și Xcode 26 sau mai nou.

```sh
./scripts/build-app.sh      # creează build/Semna.app (arm64)
open build/Semna.app
```

`build-app.sh` semnează cu prima identitate Apple Development din keychain, astfel încât macOS vede aceeași aplicație după fiecare compilare și accesul la keychain se păstrează. `SEMNA_SIGN_ID` alege altă identitate, iar `SEMNA_SIGN_ID=-` semnează ad-hoc. În aceste compilări locale hardened runtime este oprit.

Pentru dezvoltare puteți pune drivere într-un dosar opțional `Vendor/drivers`. Git îl ignoră, iar dacă există, `build-app.sh` îi copiază conținutul în `Semna.app/Contents/Frameworks`. Nu distribuiți niciodată o astfel de versiune: driverele producătorilor sunt proprietare.

`./scripts/release.sh` creează o versiune publică: fără drivere incluse, hardened runtime cu un singur entitlement, `disable-library-validation` (ca driverele semnate de producători să se poată încărca), semnătură Developer ID, DMG, notarizare și stapling. Are nevoie de un certificat Developer ID Application și de datele pentru notarizare, salvate o singură dată în keychain ca profilul `semna-notary`, fie dintr-o cheie API App Store Connect, fie dintr-un Apple ID cu parolă specifică aplicației. Antetul scriptului arată ambele comenzi.

### Structură

- `Sources/CPKCS11`: declarații C pentru PKCS#11 și verificarea cititoarelor PC/SC
- `Sources/SemnaCore`: tokenuri, găsirea driverelor, DER, CMS, mărci temporale, PDF, XAdES, criptare, ștergere sigură. Fără interfață.
- `Sources/Semna`: aplicația SwiftUI
- `Sources/MockToken`: modul PKCS#11 doar pentru teste, cu cheie software, niciodată inclus în aplicație
- `scripts/gen-trust.mjs`: regenerează lista încorporată a autorităților de certificare din Moldova

## Teste

```sh
./scripts/test.sh                # testele unitare, cu un token PKCS#11 simulat
node scripts/check-strings.mjs   # fiecare text din interfață, în engleză, română și rusă
node scripts/check-link.mjs      # dacă legătura locală cu site-urile răspunde și în ce formate
./interop/run.sh                 # opțional: verificare încrucișată cu bibliotecile MoldSign
```

Niciunul nu atinge un token real. `interop/run.sh` este opțional și are nevoie de MoldSign instalat de dvs. (citește bibliotecile Java livrate cu MoldSign din `/Applications/STISC/MoldSign/lib` sau din `MOLDSIGN_LIB`), de un JDK arm64 și de OpenSSL. Validează PDF-urile, XAdES și CAdES create de Semna cu bibliotecile iText, BouncyCastle și IAIK ale MoldSign și cu JDK. Infrastructura de test creată în `interop/work` este temporară și ignorată de git.

## Securitate

Raportați vulnerabilitățile în privat, prin [GitHub Security Advisories](https://github.com/Byteet/semna/security/advisories/new), nu în issues publice. Vedeți [SECURITY.md](SECURITY.md).

## Limitări cunoscute

- **Semnarea în browser** a fost testată doar pe msign.gov.md și nu este o integrare oficială STISC.
- **Reînnoirea certificatului** prin serviciul STISC nu este implementată. Varianta din MoldSign șterge cheile și certificatele de pe token înainte de a genera altele noi, ceea ce nu poate fi testat în siguranță. Semna avertizează înainte de expirare și trimite la STISC.
- **Operațiuni pe card neimplementate:** resetarea cardului, inițializarea, ștergerea certificatelor, ștergerea cheilor necertificate, importul certificatului, crearea CSR. Ele pot distruge ce se află pe token.
- **Omise intenționat:** păstrarea PIN-ului între semnături, semnarea SHA-1 cu excepția de mai jos, origini cu wildcard sau http, actualizarea automată și rutele de fișiere locale pe care MoldSign le oferă site-urilor.
- **Validarea pe termen lung și XAdES-C** sunt testate cu o autoritate de certificare OpenSSL locală și cu bibliotecile iText și IAIK ale MoldSign, încă nu cu serviciile OCSP și CRL reale din Moldova. Când acestea nu răspund, datele pe termen lung sunt omise și Semna spune asta. XAdES-C se oprește, la fel ca în MoldSign.
- **Fișierele cu parolă mai vechi** (3DES, DES, RC2) pot fi citite, dar nu sunt create niciodată. Aceste formate nu au verificare de integritate, așa că aproximativ 1 parolă greșită din 256 produce date fără sens în loc de o eroare.
- **SHA-1** se folosește doar când un site îl cere explicit, pentru o cerere de cel mult 4 KB care nu este PDF, cum face mpass.gov.md la autentificare. Fereastra de aprobare spune asta. PDF-urile, datele mai lungi și ecranul Semnare folosesc întotdeauna SHA-256 sau mai puternic.
- **Doar chei RSA.**
- **Cartea electronică de identitate (eID)** nu este acceptată, doar tokenurile USB emise de STISC.
- **Tokenurile ACS CryptoMate** nu pot funcționa nativ, pentru că singurul lor driver macOS cunoscut nu are versiune pentru Apple Silicon.
- **Căile de instalare** pentru Feitian și ACS nu sunt toate confirmate de surse publice. Vedeți `docs/drivers.json` și folosiți dosarul de drivere din Setări dacă al dvs. este în altă parte.
- Fișierele sunt procesate în memorie, deci fișierele foarte mari au nevoie de RAM pe măsură.
- **Versiunile pentru Windows și Linux** nu sunt încă disponibile.

## Fără afiliere

Semna este un proiect independent. Nu este afiliat, aprobat sau susținut de STISC ori de vreun producător de tokenuri. MoldSign este un nume care aparține proprietarului său, iar celelalte denumiri de produse aparțin proprietarilor lor. Sunt folosite aici doar pentru a descrie compatibilitatea. Pentru certificate, reînnoiri și PUK blocat, contactați STISC.

## Licență

[MIT](LICENSE). Driverele tokenurilor nu fac parte din acest depozit și rămân sub licențele producătorilor.

<br />

<p align="center">
  <a href="https://byteet.md">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="docs/assets/byteet_light_logo.svg" />
      <img src="docs/assets/byteet_dark_logo.svg" alt="Byteet" width="120" />
    </picture>
  </a>
  <br />
  <sub>Creat de Byteet</sub>
</p>
