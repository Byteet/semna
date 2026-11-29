import type { Section } from "@/content/types";

/** Romanian: the default language, served at the root. Every other dictionary has this exact shape. */
export const ro = {
  meta: {
    siteName: "Semna",
    homeTitle: "Semnătură electronică cu token USB pe Mac",
    homeDescription:
      "Semna lucrează cu tokenurile USB STISC pe Mac cu macOS 15 sau mai nou, Apple Silicon sau Intel. Semnezi PDF, XAdES și CAdES, verifici semnături și semnezi pe msign.gov.md.",
    ogAlt: "Semna, semnătură electronică pe Mac cu tokenul tău",
    appCategory: "Semnătură electronică",
  },
  nav: {
    guides: "Ghiduri",
    troubleshooting: "Probleme",
    devices: "Tokenuri",
    moldsign: "De la MoldSign",
    signature: "Semnătura calificată",
    opensource: "Cod deschis",
    drivers: "Drivere",
    faq: "Întrebări",
    security: "Securitate",
    github: "GitHub",
    menu: "Meniu",
    close: "Închide",
    skip: "Sari la conținut",
    language: "Limba",
    home: "Semna, pagina principală",
    breadcrumbHome: "Acasă",
  },
  download: {
    short: "Descarcă",
    soonLabel: "Descarcă pentru macOS",
    soonTag: "în curând",
    soonNote: "Prima versiune notarizată este în pregătire.",
    releases: "Urmărește lansările pe GitHub",
    source: "Compilează din sursă",
    available: "Descarcă Semna",
    requirements: "macOS 15 sau mai nou, Apple Silicon și Intel",
    checksum: "Suma de control SHA-256",
    github: "Codul sursă pe GitHub",
  },
  independence:
    "Semna este un proiect independent, neafiliat cu STISC. MoldSign este o denumire a deținătorului său.",
  home: {
    hero: {
      title: "Semnătură electronică cu tokenul USB, pe Mac",
      lede: "Semna este o aplicație gratuită pentru macOS. Semnează PDF-uri și fișiere cu tokenul emis de STISC, verifică semnături și răspunde site-urilor precum msign.gov.md în locul MoldSign Server. Totul rulează pe Mac-ul tău.",
      facts: ["macOS 15 sau mai nou", "Apple Silicon și Intel", "Gratuită, cod deschis MIT"],
      photoAlt: "Un token USB negru introdus într-un laptop argintiu, pe un birou vechi de stejar, lângă o fereastră cu perdea de in",
      shotAlt: "Fereastra Semna cu un contract PDF pregătit pentru semnare și opțiunile de format, marcă temporală și ștampilă",
      shotCaption: "Un contract pregătit pentru semnare. Certificatul din imagine este unul de test.",
    },
    audience: {
      title: "Pentru oamenii care semnează în fiecare zi",
      items: [
        {
          who: "Contabili",
          text: "e-Factura cere semnătura tokenului de la programul local care de obicei este MoldSign Server. Semna poate fi acel program, iar tu vezi documentul înainte să introduci PIN-ul. Ghidul spune și ce s-a testat până acum.",
          links: [{ label: "e-Factura pe Mac", ref: "@guides/e-factura-mac" }],
        },
        {
          who: "Juriști și notari",
          text: "Contracte și procuri semnate PAdES, cu ștampilă vizibilă așezată unde vrei, marcă temporală și mai multe semnături pe același PDF. Verifici offline ce ai primit și exporți un raport.",
          links: [{ label: "Semnarea PDF", ref: "@guides/sign-pdf-mac" }, { label: "Verificarea semnăturii", ref: "@guides/verify-signature" }],
        },
        {
          who: "Achiziții și licitații",
          text: "Când platforma cere un fișier semnat separat, Semna face semnături XAdES și CAdES pentru orice tip de fișier, în .xades, .p7s sau .p7m, și le poate verifica înainte să le trimiți.",
          links: [{ label: "Fișierul .xades", ref: "@guides/xades-file" }, { label: "Fișierul .p7s", ref: "@guides/p7s-file" }],
        },
        {
          who: "MSign, MPass și banca",
          text: "Semna răspunde site-urilor care caută MoldSign Server. Pe msign.gov.md este testată, iar pentru MPass și maib business ghidurile arată pașii. Aprobi fiecare cerere într-o fereastră care arată site-ul și documentul.",
          links: [{ label: "msign.gov.md", ref: "@guides/msign-mac" }, { label: "MPass", ref: "@guides/mpass-mac" }, { label: "maib business", ref: "@guides/maib-business-mac" }],
        },
        {
          who: "Firme care trec pe Mac-uri noi",
          text: "Pe un Mac cu Apple Silicon nu mai ai nevoie de Java și de două aplicații. Tokenul și PIN-ul rămân aceleași, iar MoldSign poate rămâne instalat până ești sigur.",
          links: [{ label: "Trecerea de la MoldSign", ref: "@moldsign" }],
        },
      ],
    },
    flow: {
      title: "Cum arată o semnătură",
      steps: [
        { state: "14-token-panel", title: "Conectezi tokenul", text: "Semna îl găsește singură și îți arată titularul, emitentul și câte zile mai are certificatul. De aici schimbi PIN-ul sau îl deblochezi cu PUK.", alt: "Panoul tokenului în Semna, cu numele titularului, data expirării și zilele rămase" },
        { state: "04-sign-queued", title: "Tragi documentele în fereastră", text: "Fiecare PDF primește propria semnătură, cu un singur PIN pentru toate. În dreapta alegi marca temporală, datele de validare și ștampila.", alt: "Trei PDF-uri pregătite pentru semnare în Semna, cu opțiunile de marcă temporală și ștampilă" },
        { state: "05-sign-progress", title: "Tokenul semnează", text: "Pentru orice alt fișier, Semna face XAdES sau CAdES. Etapele arată ce se întâmplă: tokenul, PIN-ul, semnătura, marca temporală, salvarea.", alt: "Etapele semnării XAdES afișate în Semna în timp ce tokenul semnează" },
        { state: "07-verify-valid", title: "Verifici ce ai semnat sau primit", text: "Fișierul este neschimbat, cine a semnat și când, dacă certificatul este pe lista de încredere din Moldova. Exporți un raport PDF.", alt: "Rezultatul verificării în Semna: toate semnăturile sunt valabile, cu semnatarii pe o axă a timpului" },
      ],
      cta: "Ghidul de semnare PDF",
    },
    features: {
      title: "Ce mai face",
      indexLabel: "Funcții",
      items: [
        { id: "sign-pdf", name: "Semnare PDF", title: "PDF semnat PAdES, cu ștampilă vizibilă", text: "Adaugi o marcă temporală de încredere și o ștampilă neutră, configurabilă, pe care o așezi cu un clic. Etapele semnării îți arată ce face tokenul, iar pe același document pot sta mai multe semnături." },
        { id: "batch", name: "Semnare în lot", title: "Mai multe PDF-uri, un singur PIN", text: "Tragi mai multe fișiere și le semnezi împreună. Vezi rezultatul pentru fiecare, fișierele existente nu sunt înlocuite niciodată, iar o copie a fiecărui fișier semnat poate ajunge și într-un dosar ales de tine." },
        { id: "sign-files", name: "Orice fișier", title: "XAdES și CAdES, separat sau cu fișierul inclus", text: "Semnătură separată sau care include fișierul, în .xades, .p7s sau .p7m, plus adăugarea unei semnături la una existentă. Sau faci clic dreapta pe un fișier în Finder și alegi Semnează cu Semna." },
        { id: "verify", name: "Verificare", title: "Fără limita de 15 MB, cu raport PDF", text: "Semna arată dacă fișierul este neschimbat, cine l-a semnat și dacă certificatul aparține listei de încredere din Moldova, cu fiecare semnătură pe o axă a timpului. Exporți și un raport PDF." },
        { id: "websites", name: "Semnare pe site-uri", title: "msign.gov.md fără MoldSign Server", text: "Semna răspunde la aceeași adresă locală pe care o caută site-urile. Aprobi fiecare semnătură într-o fereastră care arată site-ul și documentul și poți adăuga o ștampilă pe PDF-urile semnate pentru site-uri." },
        { id: "token", name: "Token", title: "PIN, PUK și data expirării, la vedere", text: "Cardul tokenului arată certificatul și timpul rămas până la expirare. Schimbi PIN-ul, îl deblochezi cu PUK și, dacă vrei, păstrezi PIN-ul în Keychain pentru Touch ID." },
        { id: "protect", name: "Criptare", title: "Cu parolă sau pentru un certificat", text: "În meniul Instrumente: formatul cu parolă al MoldSign și CMS pentru titularul unui certificat. Ștergerea sigură suprascrie un fișier înainte de a-l elimina." },
        { id: "history", name: "Istoric", title: "Un jurnal local, fără conținutul documentelor", text: "Cauți documentele semnate, vezi dacă un fișier s-a schimbat de la semnare și exporți CSV. Nu păstrează conținutul documentelor, îl poți opri și poți lăsa Spotlight să găsească ce ai semnat." },
      ],
      macTitle: "Și restul Mac-ului",
      macText: "Clic dreapta în Finder, Scurtături, Spotlight, Touch ID pentru PIN-ul salvat, deschidere automată când conectezi tokenul și o linie de comandă cu server MCP pentru agenți AI. Tot ce schimbă felul în care se comportă Mac-ul este oprit până îl pornești.",
      macCta: "Linia de comandă și agenții AI",
      cta: "Toate ghidurile",
    },
    switch: {
      title: "Ai lucrat cu MoldSign? Tokenul rămâne același.",
      lede: "Semna face într-o singură aplicație nativă ce făceau MoldSign și MoldSign Server, fără Java. Poate înlocui MoldSign Server pentru site-uri și îl poate pune înapoi dintr-un buton.",
      cols: ["", "MoldSign și MoldSign Server", "Semna"],
      rows: [
        ["Aplicații de instalat", "două", "una"],
        ["Java", "necesar", "nu"],
        ["Procesoare Mac", "depinde de versiune și de drivere", "Apple Silicon și Intel, nativ"],
        ["Semnare pe site-uri", "pornește la deschiderea sesiunii", "inclusă, oprită până o activezi"],
        ["Cod sursă", "nepublicat", "deschis, licența MIT"],
      ],
      note: "Ce nu face Semna: reînnoirea certificatului, care se face prin STISC, și operațiile care pot șterge conținutul tokenului.",
      cta: "Pașii de trecere de la MoldSign",
    },
    tokens: {
      title: "Tokenurile cu care lucrează",
      lede: "Semna folosește driverul producătorului tokenului, instalat din sursa lui oficială. Semna nu include drivere.",
      device: "Token",
      eid: "Buletinul electronic (eID) nu este acceptat. Semna este făcută pentru tokenurile USB emise de STISC și acceptă doar chei RSA.",
      cta: "Toate tokenurile",
      ctaDrivers: "Unde găsești driverele",
    },
    privacy: {
      title: "Nimic nu pleacă de pe Mac fără motiv",
      text: "Semna nu are conturi, server sau telemetrie, iar noi nu colectăm date. Documentele, PIN-ul și istoricul rămân pe Mac. Acestea sunt singurele conexiuni pe care le face aplicația:",
      rows: [
        { what: "Marcă temporală", where: "Serverul de marcă temporală din Setări, implicit cel național", why: "Primește doar amprenta documentului, nu documentul." },
        { what: "Verificarea revocării", where: "Adresele OCSP și CRL din certificatele de pe lista de încredere", why: "Doar când verifici sau adaugi date de validare pe termen lung." },
        { what: "Semnare pe site-uri", where: "127.0.0.1, adică doar Mac-ul tău", why: "Oprită implicit. Răspunde doar site-urilor pe care le permiți." },
        { what: "Verificarea actualizărilor", where: "semna.md, o dată pe zi", why: "Întreabă doar care este cel mai nou număr de versiune. O poți opri." },
        { what: "Pictogramele site-urilor", where: "Direct de pe fiecare site permis", why: "Descărcate de pe site-ul respectiv și păstrate pe Mac." },
      ],
      photoAlt: "Pânză de in țesută de mână, cu o bandă de cusături în cruce roșii, negre și aurii, lângă câteva foi albe și un token USB",
      cta: "Politica de confidențialitate",
      ctaSecurity: "Cum funcționează securitatea",
    },
    legal: {
      title: "Semnătura are puterea certificatului tău",
      text: "Potrivit Legii nr. 124/2022 privind identificarea electronică și serviciile de încredere, semnătura electronică calificată are același efect juridic ca semnătura de mână. Ea vine din certificatul calificat emis de STISC pe tokenul tău. Semna pregătește documentul și salvează semnătura în formatul standard, dar nu emite certificate.",
      cta: "Ce este semnătura calificată",
    },
    open: {
      title: "Cod deschis, de verificat",
      text: "Tot codul este public pe GitHub, sub licența MIT. Fiecare lansare va fi semnată cu Developer ID, notarizată de Apple și publicată cu suma SHA-256, ca să poți verifica fișierul descărcat.",
      cta: "Cum verifici descărcarea",
      ctaRepo: "Codul pe GitHub",
    },
    closing: {
      title: "Prima versiune notarizată este în pregătire",
      titleReady: "Descarcă Semna",
      text: "Până atunci, poți compila Semna din sursă. Windows și Linux urmează.",
      textReady: "Gratuită, pentru macOS 15 sau mai nou, pe Mac-uri cu Apple Silicon și Intel. Windows și Linux urmează.",
      photoAlt: "Un stilou cu peniță de oțel pe o foaie de hârtie crem, lângă un token USB, pe un birou de stejar în lumina după-amiezii",
    },
    platforms: {
      title: "Pentru Mac acum. Windows și Linux urmează.",
      mac: { name: "macOS", text: "macOS 15 sau mai nou, pe Mac-uri cu Apple Silicon sau Intel." },
      windows: { name: "Windows", text: "Versiunea pentru Windows este în lucru." },
      linux: { name: "Linux", text: "Versiunea pentru Linux este în lucru." },
      soon: "În curând",
      available: "Disponibil",
      inPrep: "În pregătire",
      cta: "Urmărește proiectul pe GitHub",
    },
    faq: {
      title: "Întrebări frecvente",
      cta: "Toate întrebările",
    },
  },
  hubs: {
    guides: {
      title: "Ghiduri pentru semnătura electronică pe Mac",
      metaTitle: "Ghiduri Semna: semnare cu token USB pe Mac",
      description: "Ghiduri pas cu pas pentru semnătura electronică pe Mac: instalare, drivere, semnare PDF, XAdES și CAdES, verificare, msign.gov.md, MPass și e-Factura.",
      lede: "Instrucțiuni pas cu pas, cu denumirile exacte din aplicație. Începe cu instalarea, apoi alege ce vrei să faci.",
      groups: { start: "Primii pași", files: "Documente și fișiere", web: "Semnare pe site-uri" },
    },
    troubleshooting: {
      title: "Probleme cu semnătura electronică pe Mac",
      metaTitle: "MoldSign sau tokenul nu merge pe Mac? Soluții",
      description: "Cauze și soluții când MoldSign Server nu funcționează pe Mac, tokenul nu este detectat, nu se găsește niciun certificat sau msign arată eroare necunoscută.",
      lede: "Cele mai dese probleme cu tokenul și semnarea pe Mac, cu mesajul exact, cauza probabilă și ce faci mai departe.",
    },
    devices: {
      title: "Tokenuri USB compatibile pe Mac",
      metaTitle: "Tokenuri USB pe Mac: ePass2003, eToken, bit4id",
      description: "Tokenurile folosite cu MoldSign pe Mac: ePass2003, SafeNet eToken, CryptoMate64, bit4id și IDPrime. Driver, instalare și semnare cu Semna, pe Apple Silicon și Intel.",
      lede: "Semna lucrează cu tokenul prin driverul producătorului. Alege dispozitivul tău ca să vezi driverul, unde se instalează și ce poți verifica.",
    },
  },
  article: {
    updated: "Actualizat",
    onThisPage: "Pe această pagină",
    related: "Citește și",
    faq: "Întrebări",
    copy: "Copiază",
    copied: "Copiat",
    errorShown: "Mesajul afișat",
    report: "Ai găsit o greșeală sau un caz nou? Scrie-ne pe GitHub.",
    reportCta: "Deschide o problemă pe GitHub",
  },
  drivers: {
    title: "Drivere pentru tokenuri pe Mac",
    metaTitle: "Drivere token pe Mac (Apple Silicon și Intel)",
    description: "Ce driver îți trebuie pentru tokenul USB pe Mac cu Apple Silicon sau Intel: ePass2003, SafeNet eToken, bit4id, IDPrime, CryptoMate64. Surse oficiale și compatibilitate.",
    lede: "Semna nu include drivere. Tokenul tău funcționează prin driverul producătorului, instalat din sursa lui oficială. După instalare, conectezi din nou tokenul și Semna îl găsește singur.",
    columns: { device: "Dispozitiv", driver: "Driver", source: "De unde", arm: "Apple Silicon", intel: "Intel", path: "Se instalează în" },
    arm: { yes: "nativ", no: "fără versiune nativă", unknown: "neconfirmat" },
    intel: { yes: "funcționează", no: "fără versiune Intel", unknown: "neconfirmat" },
    official: "Sursa oficială",
    pending: "Lista cu legăturile oficiale se completează. Până atunci, descarcă driverul doar de pe site-ul producătorului tokenului sau de la emitentul certificatului.",
    caution: "Un driver rulează în Semna și vede PIN-urile introduse, deci instalează doar drivere de la producătorul dispozitivului.",
    check: "Cum verifici",
    checkText: "În Semna, deschide Setări, apoi Drivere, sau alege Driverele tokenului din meniul Instrumente. Fiecare driver apare ca Pregătit, Negăsit sau Eșuat, iar un driver făcut doar pentru Intel îți spune că funcționează când Semna rulează pe un Mac cu Intel. Butonul Copiază raportul îți dă un text pe care îl poți atașa la o problemă pe GitHub.",
    verifyOfficial: "Verifică pe pagina oficială a producătorului.",
    noPublic: "Producătorul nu oferă o descărcare publică.",
    bundleNote: "Dacă ai instalat MoldSign, driverele lui se află în dosarul /Applications/STISC/MoldSign/native_lib. Semna caută acolo ultima dată și, pe conturile de administrator, îți cere să alegi dosarul în Setări, ca să nu încarce un fișier pe care alt program l-ar putea înlocui.",
    deviceLink: "Pagina dispozitivului",
  },
  windows: {
    title: "Semna pentru Windows",
    metaTitle: "Semna pentru Windows, în curând",
    description: "Versiunea Semna pentru Windows este în lucru. Până atunci, Semna rulează pe Mac cu Apple Silicon și Intel. Urmărește lansările pe GitHub.",
    lede: "Versiunea pentru Windows este în lucru. Nu colectăm adrese de e-mail, deci cel mai simplu mod de a afla când apare este să urmărești lansările pe GitHub.",
    body: "Până atunci, pe Windows rămâi cu aplicațiile STISC. Pe Mac, Semna funcționează deja.",
  },
  linux: {
    title: "Semna pentru Linux",
    metaTitle: "Semna pentru Linux, în curând",
    description: "Versiunea Semna pentru Linux este în lucru. Până atunci, Semna rulează pe Mac cu Apple Silicon și Intel. Urmărește lansările pe GitHub.",
    lede: "Versiunea pentru Linux este în lucru. Nu colectăm adrese de e-mail, deci cel mai simplu mod de a afla când apare este să urmărești lansările pe GitHub.",
    body: "Codul este deschis. Dacă vrei să ajuți la portare, deschide o discuție pe GitHub.",
  },
  notFound: {
    title: "Pagina nu există",
    text: "Adresa poate fi greșită sau pagina a fost mutată.",
    cta: "Înapoi la pagina principală",
  },
  footer: {
    tagline: "Semnătură electronică pe Mac, cu tokenul tău.",
    product: "Produs",
    help: "Ajutor",
    legal: "Legal",
    projectOf: "Un proiect",
    rights: "Cod sub licența MIT.",
    contact: "Contact",
  },
  legal: {
    updated: "Ultima actualizare: 28 noiembrie 2026",
  },
  privacy: {
    title: "Politica de confidențialitate",
    metaTitle: "Politica de confidențialitate",
    description: "Semna rulează doar pe Mac-ul tău și nu stochează date pe servere. Site-ul semna.md nu folosește cookie-uri și nici instrumente de analiză.",
    lede: "Pe scurt: aplicația Semna nu trimite documentele sau datele tale nicăieri, iar acest site nu folosește cookie-uri și nici instrumente de analiză.",
    sections: [
      {
        id: "operator",
        h: "Cine răspunde de site și de aplicație",
        blocks: [
          { t: "p", text: "Site-ul semna.md și aplicația Semna sunt un proiect al „BYTEET SYSTEMS” S.R.L., IDNO 1026600013920, Chișinău, Republica Moldova. Pentru întrebări despre datele personale ne scrii la [info@byteet.md](mailto:info@byteet.md). Pentru probleme tehnice folosește [GitHub](https://github.com/Byteet/semna/issues)." },
        ],
      },
      {
        id: "app",
        h: "Aplicația rulează doar pe Mac-ul tău",
        blocks: [
          { t: "p", text: "Semna nu are conturi, nu trimite telemetrie și nu folosește niciun fel de analiză. Nu primim documentele, certificatele, PIN-ul sau istoricul tău, pentru că aplicația nu le trimite nicăieri." },
          { t: "list", items: [
            "**PIN-ul** ajunge doar la token. Dacă alegi să-l salvezi, rămâne în Keychain-ul acestui Mac, se deschide doar cu Touch ID sau cu parola de login și nu este trimis nicăieri. Un PIN salvat pe care tokenul îl refuză este șters imediat.",
            "**Istoricul semnăturilor** se păstrează pe Mac: numele și locul fișierului, data, semnatarul, formatul și amprentele SHA-256 ale fișierului și certificatului. Nu conține documentele. Îl poți opri din Setări și îl poți șterge oricând.",
            "**Jurnalul cererilor de pe site-uri** se păstrează tot pe Mac, fără conținutul documentelor.",
            "**Spotlight.** Dacă activezi opțiunea, Semna adaugă numele fișierului, data semnării și formatul documentelor semnate în indexul Spotlight al Mac-ului. Indexul rămâne pe Mac, iar dezactivarea opțiunii șterge aceste intrări.",
            "**Asistentul pentru token.** Dacă alegi să deschizi Semna când conectezi un token, un mic asistent pornește odată cu Mac-ul și așteaptă un token USB sau un cititor de carduri. Rulează doar pe Mac, nu se conectează nicăieri și nu face nimic altceva.",
            "**Actualizări.** Semna nu se actualizează singură. Doar te anunță când există o versiune nouă, așa cum este descris mai jos.",
          ] },
        ],
      },
      {
        id: "network",
        h: "Singurele conexiuni de rețea ale aplicației",
        blocks: [
          { t: "list", items: [
            "**Marcă temporală (TSA).** Când alegi să adaugi o marcă temporală, Semna trimite serverului de marcă temporală amprenta documentului și un număr aleator, nu documentul. Implicit este serverul național. Îl poți schimba în Setări.",
            "**Verificarea revocării (OCSP și CRL).** La verificare (opțiunea este activă implicit și o poți opri din Setări) și când se adaugă date de validare pe termen lung, Semna întreabă emitentul certificatului dacă acesta a fost revocat. Adresele vin doar din certificate care aparțin listei de încredere din Moldova. Emitentul află ce certificat a fost verificat.",
            "**Semnarea pe site-uri.** Oprită implicit. Când o activezi, Semna ascultă doar pe 127.0.0.1, adică pe Mac-ul tău, la porturile 18443 și 18480, și răspunde doar site-urilor pe care le permiți. Semnătura pe care o aprobi ajunge la site-ul respectiv, iar acolo se aplică politica acelui site.",
            "**Verificarea actualizărilor.** O dată pe zi, dacă nu o oprești în Setări, Semna cere de la semna.md/latest.json cel mai nou număr de versiune. Nu se trimite nimic despre tine, tokenul tău sau documentele tale. Vercel, furnizorul nostru de găzduire, vede adresa IP a cererii ca la orice vizită pe un site, așa cum este descris mai jos la jurnalele furnizorului de găzduire.",
            "**Pictogramele site-urilor.** În Site-uri, Semna descarcă pictograma fiecărui site permis direct de pe acel site, niciodată printr-un alt serviciu, și o păstrează pe Mac.",
            "**Proxy.** Dacă setezi un proxy în Semna sau în macOS, conexiunile de mai sus trec prin el.",
          ] },
          { t: "p", text: "Codul este deschis, deci oricine poate verifica aceste afirmații pe [GitHub](https://github.com/Byteet/semna). Detaliile tehnice sunt pe pagina [Securitate](@security)." },
        ],
      },
      {
        id: "website",
        h: "Acest site: fără cookie-uri, fără analiză",
        blocks: [
          { t: "p", text: "semna.md nu setează cookie-uri, nu folosește stocarea locală a browserului, nu are instrumente de analiză, pixeli de urmărire sau scripturi de la terți. Fonturile sunt găzduite pe același server, deci browserul nu contactează alte servicii. Din acest motiv nu îți cerem consimțământul pentru cookie-uri și nu vezi niciun banner." },
        ],
      },
      {
        id: "hosting",
        h: "Jurnalele furnizorului de găzduire",
        blocks: [
          { t: "p", text: "Site-ul este găzduit de Vercel Inc. Ca orice server web, Vercel prelucrează date tehnice ale cererilor, precum adresa IP, tipul browserului, pagina cerută și ora, ca să livreze site-ul și să îl protejeze de abuzuri. Noi nu folosim aceste date pentru profilare sau publicitate. Vercel le păstrează și le poate prelucra și în afara Republicii Moldova, conform [politicii sale de confidențialitate](https://vercel.com/legal/privacy-policy). Același lucru se aplică verificării zilnice a actualizărilor din aplicație, care este o cerere către semna.md." },
          { t: "p", text: "Temeiul este interesul legitim de a pune la dispoziție un site sigur și funcțional, conform legislației Republicii Moldova privind protecția datelor cu caracter personal, inclusiv Legea nr. 133/2011, și, pentru vizitatorii din Uniunea Europeană, articolului 6 alineatul (1) litera (f) din Regulamentul (UE) 2016/679 (GDPR)." },
        ],
      },
      {
        id: "links",
        h: "Legături către alte site-uri",
        blocks: [
          { t: "p", text: "Când deschizi GitHub, site-ul unui producător de drivere sau alt site extern, se aplică politica de confidențialitate a acelui site." },
        ],
      },
      {
        id: "rights",
        h: "Drepturile tale",
        blocks: [
          { t: "p", text: "Ai dreptul de acces, rectificare, ștergere, restricționare și opoziție privind datele tale personale, precum și dreptul de a depune o plângere la Centrul Național pentru Protecția Datelor cu Caracter Personal al Republicii Moldova sau, dacă te afli în Uniunea Europeană, la autoritatea de supraveghere din țara ta. Nu deținem date despre vizitatori în afara jurnalelor de găzduire descrise mai sus. Pentru orice cerere ne scrii la [info@byteet.md](mailto:info@byteet.md)." },
        ],
      },
      {
        id: "changes",
        h: "Modificări",
        blocks: [
          { t: "p", text: "Dacă se schimbă ceva, actualizăm această pagină și data de mai sus." },
        ],
      },
    ] as Section[],
  },
  terms: {
    title: "Termeni de utilizare",
    metaTitle: "Termeni de utilizare",
    description: "Semna este gratuită, open source sub licența MIT și oferită ca atare. Nu emite certificate și nu este prestator de servicii de încredere. Nu este afiliată cu STISC.",
    lede: "Semna este gratuită și open source. O folosești pe propria răspundere, iar efectul juridic al semnăturii vine din certificatul tău calificat, nu din aplicație.",
    sections: [
      {
        id: "what",
        h: "Ce este Semna",
        blocks: [
          { t: "p", text: "Semna este o aplicație pentru macOS și un instrument de linie de comandă care folosesc tokenul tău USB ca să semneze, să verifice, să cripteze și să decripteze fișiere. Sunt dezvoltate de Byteet („BYTEET SYSTEMS” S.R.L.) și publicate cu codul sursă pe [GitHub](https://github.com/Byteet/semna)." },
        ],
      },
      {
        id: "license",
        h: "Licența și lipsa garanțiilor",
        blocks: [
          { t: "p", text: "Semna este distribuită gratuit sub [licența MIT](https://github.com/Byteet/semna/blob/main/LICENSE). Software-ul este oferit „ca atare”, fără garanții de niciun fel, exprese sau implicite, inclusiv fără garanții de vandabilitate, de potrivire pentru un anumit scop și de neîncălcare a drepturilor. În limita permisă de lege, autorii și deținătorii drepturilor nu răspund pentru nicio pretenție, daună sau altă răspundere care decurge din folosirea software-ului." },
        ],
      },
      {
        id: "trust",
        h: "Semna nu este prestator de servicii de încredere",
        blocks: [
          { t: "p", text: "Semna nu emite certificate, nu păstrează chei și nu este prestator de servicii de încredere în sensul Legii nr. 124/2022 privind identificarea electronică și serviciile de încredere. Efectul juridic al unei semnături electronice vine din certificatul calificat emis de un prestator autorizat, cum este STISC, și din dispozitivul pe care se află cheia ta, adică tokenul. Semna este doar programul care îi cere tokenului să semneze documentul ales de tine, în formatele standard PAdES, XAdES și CAdES." },
          { t: "p", text: "Nu afirmăm că Semna ar fi certificată sau omologată de vreo autoritate. Dacă un destinatar sau o instituție cere un anumit program sau format, verifică cerințele lor." },
        ],
      },
      {
        id: "responsibility",
        h: "Ce rămâne responsabilitatea ta",
        blocks: [
          { t: "list", items: [
            "Ești responsabil pentru documentele pe care le semnezi. Citește documentul înainte de a introduce PIN-ul.",
            "Păstrează secrete PIN-ul și PUK-ul. Semna nu le trimite nicăieri și nu le poate recupera. Dacă salvezi PIN-ul în Keychain, oricine poate debloca contul tău de pe Mac poate semna cu el, așa că fă asta doar pe un Mac care este doar al tău.",
            "Dacă activezi semnarea nesupravegheată în instrumentul de linie de comandă semna, orice poate porni instrumentul cu acele setări poate semna cu acel certificat. Folosește-o doar pe calculatoare și procese pe care le controlezi.",
            "Aprobă o cerere venită de pe un site doar dacă ai pornit-o tu, pe acel site.",
            "Instalează drivere doar de la producătorul tokenului. Driverele sunt programe ale producătorilor, cu licențele lor, și nu fac parte din Semna.",
          ] },
        ],
      },
      {
        id: "independence",
        h: "Independență și mărci",
        blocks: [
          { t: "p", text: "Semna este un proiect independent, neafiliat cu STISC, MSign, MPass, maib sau vreo autoritate publică și nesusținut de acestea. Termenii STISC (punctul 10.4) precizează că STISC nu răspunde pentru daune cauzate de alte aplicații decât ale sale. Semna este una dintre acestea: are codul deschis, ca oricine să îl poată verifica, și este oferită ca atare." },
          { t: "p", text: "MoldSign este o denumire a deținătorului său. macOS, Finder, Spotlight, Shortcuts și Touch ID sunt mărci ale Apple Inc., Windows a Microsoft Corporation, Linux a lui Linus Torvalds. Celelalte denumiri aparțin deținătorilor lor. Le folosim doar ca să descriem compatibilitatea." },
        ],
      },
      {
        id: "site",
        h: "Informațiile de pe site",
        blocks: [
          { t: "p", text: "Ghidurile și răspunsurile de pe acest site sunt orientative și pot conține greșeli sau pot rămâne în urma schimbărilor de pe alte site-uri. Nu sunt consultanță juridică. Dacă observi o greșeală, spune-ne pe [GitHub](https://github.com/Byteet/semna/issues)." },
        ],
      },
      {
        id: "law",
        h: "Legea aplicabilă și contact",
        blocks: [
          { t: "p", text: "Acești termeni sunt guvernați de legislația Republicii Moldova, fără a limita drepturile pe care ți le dau normele obligatorii din țara ta. Contact: [info@byteet.md](mailto:info@byteet.md)." },
        ],
      },
    ] as Section[],
  },
};

export type Dict = typeof ro;
