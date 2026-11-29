import type { ArticleSet } from "../types";

/** The switching path from MoldSign and MoldSign Server to Semna. Facts match the install and msign guides. */
const page: ArticleSet = {
  id: "moldsign",
  updated: "2026-11-29",
  related: ["guides/install-mac", "guides/msign-mac", "troubleshooting/moldsign-server-not-working", "drivers", "guides/verify-signature"],
  ro: {
    slug: "trecere-de-la-moldsign",
    title: "Trecerea de la MoldSign la Semna, pe Mac",
    metaTitle: "De la MoldSign la Semna pe Mac: ce rămâne, ce se schimbă",
    description:
      "Treci de la MoldSign și MoldSign Server la Semna pe un Mac nou: același token și același PIN, fără Java, pe Apple Silicon și Intel. Pașii, în ordine.",
    lede:
      "Tokenul, certificatul și PIN-ul rămân aceleași. Se schimbă doar aplicația de pe Mac: una singură în locul MoldSign și MoldSign Server, fără Java, nativă pe Apple Silicon și Intel. MoldSign poate rămâne instalat cât timp te obișnuiești.",
    howTo: true,
    sections: [
      {
        id: "ce-ramane",
        h: "Ce rămâne la fel",
        blocks: [
          {
            t: "list",
            items: [
              "**Tokenul USB și certificatul calificat** emis de STISC. Semna folosește cheia de pe token, exact ca MoldSign, și nu emite certificate.",
              "**PIN-ul și PUK-ul.** Le schimbi sau deblochezi tokenul și din Semna, din panoul tokenului.",
              "**Formatele.** PDF semnat (PAdES), fișiere `.xades`, `.p7s` și `.p7m`. Semna creează și verifică aceleași formate standard.",
              "**Fișierele criptate cu parolă** în formatul MoldSign se deschid în Semna, din meniul Instrumente.",
              "**Driverul tokenului.** Semna lucrează prin driverul producătorului și îl poate folosi și pe cel din dosarul MoldSign.",
            ],
          },
        ],
      },
      {
        id: "ce-se-schimba",
        h: "Ce se schimbă",
        blocks: [
          {
            t: "list",
            items: [
              "**O aplicație în loc de două.** Semnarea fișierelor, verificarea și semnarea pe site-uri sunt în aceeași fereastră.",
              "**Fără Java.** Semna este o aplicație nativă pentru macOS 15 sau mai nou, pentru Mac-urile cu Apple Silicon și cu Intel.",
              "**Semnarea pe site-uri este oprită până o pornești.** Când o pornești, aprobi fiecare cerere într-o fereastră care arată site-ul și documentul.",
              "**Codul este deschis**, sub licența MIT, și oricine îl poate citi pe GitHub.",
            ],
          },
        ],
      },
      {
        id: "pasii",
        h: "Pașii, în ordine",
        blocks: [
          {
            t: "steps",
            items: [
              "Verifică versiunea macOS: Semna cere macOS 15 sau mai nou.",
              "Instalează driverul tokenului de la producător. Dacă ai instalat MoldSign, driverele lui sunt deja pe Mac. Lista oficială este pe pagina [Drivere](@drivers).",
              "Instalează Semna după [ghidul de instalare](@guides/install-mac) și conectează tokenul. Certificatul tău apare în bara de instrumente.",
              "Semnează un PDF de probă, apoi deschide-l în **Verifică**. Așa vezi că driverul, tokenul și marca temporală funcționează.",
              "Dacă semnezi pe msign.gov.md, MPass sau în banca ta, pornește semnarea pe site-uri în **Site-uri** și apasă **Înlocuiește MoldSign Server**. Pașii compleți sunt în [ghidul pentru msign.gov.md](@guides/msign-mac).",
              "Păstrează MoldSign instalat până ești sigur. **Restaurează MoldSign Server** pune serviciul înapoi exact cum era.",
            ],
          },
          {
            t: "note",
            tone: "info",
            text: "Pe aceeași adresă locală poate răspunde o singură aplicație. Cât timp Semna a înlocuit MoldSign Server, MoldSign Desktop nu funcționează. Semnarea fișierelor merge în ambele aplicații oricând.",
          },
        ],
      },
      {
        id: "comparatie",
        h: "MoldSign și Semna, punct cu punct",
        blocks: [
          {
            t: "list",
            items: [
              "**Aplicații de instalat:** MoldSign și MoldSign Server, două. Semna, una.",
              "**Java:** necesar pentru MoldSign. Semna nu folosește Java.",
              "**Procesoare Mac:** la MoldSign depinde de versiune și de drivere. Semna rulează nativ pe Apple Silicon și pe Intel.",
              "**Semnare pe site-uri:** MoldSign Server pornește la deschiderea sesiunii. În Semna este inclusă și oprită până o activezi.",
              "**Cod sursă:** MoldSign nu își publică sursa. Semna este open source, sub licența MIT.",
            ],
          },
        ],
      },
      {
        id: "ce-nu-face",
        h: "Ce nu face Semna",
        blocks: [
          {
            t: "list",
            items: [
              "**Reînnoirea certificatului.** Se face prin STISC. Semna te anunță din timp când certificatul se apropie de expirare.",
              "**Operații care pot șterge conținutul tokenului**, cum ar fi generarea de chei noi.",
              "**Buletinul electronic (eID).** Semna este făcută pentru tokenurile USB emise de STISC.",
              "**Windows și Linux.** Versiunile sunt în lucru. Până atunci, pe aceste sisteme rămâi cu aplicațiile STISC.",
            ],
          },
        ],
      },
      {
        id: "companii",
        h: "Pentru o firmă cu mai multe Mac-uri",
        blocks: [
          {
            t: "p",
            text: "Semna nu are conturi, licențe sau server central. Fiecare persoană o instalează pe Mac-ul ei și semnează cu tokenul propriu, iar driverul se instalează pe fiecare Mac, de la producător. Pentru verificări automate și fluxuri din Terminal există [linia de comandă](@guides/cli), care folosește același cod ca aplicația.",
          },
          {
            t: "p",
            text: "Semna este un proiect independent, neafiliat cu STISC. Dacă instituția sau banca ta are reguli proprii despre aplicațiile de semnare, verifică-le înainte de trecere.",
          },
        ],
      },
    ],
    faq: [
      { q: "Trebuie să dezinstalez MoldSign?", a: "Nu. Cele două pot rămâne pe același Mac. Doar răspunsul către site-uri îl dă o singură aplicație odată, iar **Restaurează MoldSign Server** îl dă înapoi lui MoldSign." },
      { q: "Îmi trebuie un certificat nou pentru Semna?", a: "Nu. Semna folosește certificatul de pe tokenul tău, emis de STISC. Valabilitatea juridică a semnăturii vine din acest certificat, nu din aplicație." },
      { q: "Documentele semnate cu MoldSign se pot verifica în Semna?", a: "Da, dacă sunt în formatele standard PAdES, XAdES sau CAdES. Le deschizi în **Verifică** sau faci clic dreapta pe fișier în Finder și alegi **Verifică cu Semna**." },
    ],
  },
  ru: {
    slug: "perehod-s-moldsign",
    title: "Переход с MoldSign на Semna на Mac",
    metaTitle: "С MoldSign на Semna на Mac: что остаётся, что меняется",
    description:
      "Переход с MoldSign и MoldSign Server на Semna на новом Mac: тот же токен и тот же PIN, без Java, на Apple Silicon и Intel. Шаги по порядку.",
    lede:
      "Токен, сертификат и PIN остаются прежними. Меняется только приложение на Mac: одно вместо MoldSign и MoldSign Server, без Java, нативно на Apple Silicon и Intel. MoldSign можно не удалять, пока вы привыкаете.",
    howTo: true,
    sections: [
      {
        id: "chto-ostaetsya",
        h: "Что остаётся прежним",
        blocks: [
          {
            t: "list",
            items: [
              "**USB-токен и квалифицированный сертификат**, выпущенный STISC. Semna использует ключ на токене так же, как MoldSign, и не выпускает сертификаты.",
              "**PIN и PUK.** Сменить PIN или разблокировать токен можно и в Semna, в панели токена.",
              "**Форматы.** Подписанный PDF (PAdES), файлы `.xades`, `.p7s` и `.p7m`. Semna создаёт и проверяет те же стандартные форматы.",
              "**Файлы, зашифрованные паролем** в формате MoldSign, открываются в Semna через меню Инструменты.",
              "**Драйвер токена.** Semna работает через драйвер производителя и может использовать драйвер из папки MoldSign.",
            ],
          },
        ],
      },
      {
        id: "chto-menyaetsya",
        h: "Что меняется",
        blocks: [
          {
            t: "list",
            items: [
              "**Одно приложение вместо двух.** Подпись файлов, проверка и подпись на сайтах находятся в одном окне.",
              "**Без Java.** Semna нативное приложение для macOS 15 и новее, для Mac на Apple Silicon и на Intel.",
              "**Подпись на сайтах выключена, пока вы её не включите.** После включения каждый запрос подтверждается в окне, где видны сайт и документ.",
              "**Код открыт** под лицензией MIT, его может прочитать любой на GitHub.",
            ],
          },
        ],
      },
      {
        id: "shagi",
        h: "Шаги по порядку",
        blocks: [
          {
            t: "steps",
            items: [
              "Проверьте версию macOS: Semna нужна macOS 15 или новее.",
              "Установите драйвер токена от производителя. Если у вас стоял MoldSign, его драйверы уже на Mac. Официальный список на странице [Драйверы](@drivers).",
              "Установите Semna по [инструкции по установке](@guides/install-mac) и подключите токен. Ваш сертификат появится на панели инструментов.",
              "Подпишите пробный PDF и откройте его в разделе **Проверка**. Так вы убедитесь, что драйвер, токен и метка времени работают.",
              "Если вы подписываете на msign.gov.md, в MPass или в банке, включите подпись на сайтах в разделе **Сайты** и нажмите **Заменить MoldSign Server**. Все шаги в [инструкции для msign.gov.md](@guides/msign-mac).",
              "Не удаляйте MoldSign, пока не будете уверены. **Восстановить MoldSign Server** возвращает службу в прежнее состояние.",
            ],
          },
          {
            t: "note",
            tone: "info",
            text: "По одному локальному адресу может отвечать только одно приложение. Пока Semna заменяет MoldSign Server, MoldSign Desktop не работает. Подписывать файлы можно в обоих приложениях в любое время.",
          },
        ],
      },
      {
        id: "sravnenie",
        h: "MoldSign и Semna по пунктам",
        blocks: [
          {
            t: "list",
            items: [
              "**Сколько приложений ставить:** MoldSign и MoldSign Server, два. Semna, одно.",
              "**Java:** нужна для MoldSign. Semna не использует Java.",
              "**Процессоры Mac:** у MoldSign зависит от версии и драйверов. Semna работает нативно на Apple Silicon и на Intel.",
              "**Подпись на сайтах:** MoldSign Server запускается при входе в систему. В Semna она встроена и выключена, пока вы её не включите.",
              "**Исходный код:** MoldSign его не публикует. Semna открыта под лицензией MIT.",
            ],
          },
        ],
      },
      {
        id: "chego-net",
        h: "Чего Semna не делает",
        blocks: [
          {
            t: "list",
            items: [
              "**Продление сертификата.** Это делается через STISC. Semna заранее предупреждает, что срок сертификата подходит к концу.",
              "**Операции, которые могут стереть содержимое токена**, например генерацию новых ключей.",
              "**Электронное удостоверение личности (eID).** Semna сделана для USB-токенов, выпущенных STISC.",
              "**Windows и Linux.** Версии в работе. Пока на этих системах остаются приложения STISC.",
            ],
          },
        ],
      },
      {
        id: "kompanii",
        h: "Для компании с несколькими Mac",
        blocks: [
          {
            t: "p",
            text: "У Semna нет учётных записей, лицензий и центрального сервера. Каждый сотрудник ставит её на свой Mac и подписывает своим токеном, а драйвер устанавливается на каждый Mac от производителя. Для автоматических проверок и сценариев в Терминале есть [командная строка](@guides/cli), она использует тот же код, что и приложение.",
          },
          {
            t: "p",
            text: "Semna независимый проект, не связанный с STISC. Если у вашего учреждения или банка есть свои правила о приложениях для подписи, сверьтесь с ними до перехода.",
          },
        ],
      },
    ],
    faq: [
      { q: "Нужно ли удалять MoldSign?", a: "Нет. Оба приложения могут стоять на одном Mac. Отвечать сайтам может только одно из них, а **Восстановить MoldSign Server** возвращает эту роль MoldSign." },
      { q: "Нужен ли новый сертификат для Semna?", a: "Нет. Semna использует сертификат на вашем токене, выпущенный STISC. Юридическая сила подписи определяется этим сертификатом, а не приложением." },
      { q: "Можно ли проверить в Semna документы, подписанные в MoldSign?", a: "Да, если они в стандартных форматах PAdES, XAdES или CAdES. Откройте их в разделе **Проверка** или нажмите на файл правой кнопкой в Finder и выберите **Проверить в Semna**." },
    ],
  },
  en: {
    slug: "switch-from-moldsign",
    title: "Switching from MoldSign to Semna on a Mac",
    metaTitle: "From MoldSign to Semna on a Mac: what stays, what changes",
    description:
      "Move from MoldSign and MoldSign Server to Semna on a new Mac: the same token and PIN, no Java, on Apple Silicon and Intel. The steps, in order.",
    lede:
      "Your token, certificate and PIN stay the same. Only the app on your Mac changes: one app instead of MoldSign and MoldSign Server, no Java, native on Apple Silicon and Intel. You can keep MoldSign installed while you settle in.",
    howTo: true,
    sections: [
      {
        id: "what-stays",
        h: "What stays the same",
        blocks: [
          {
            t: "list",
            items: [
              "**Your USB token and qualified certificate** issued by STISC. Semna uses the key on the token, just as MoldSign does, and issues no certificates.",
              "**Your PIN and PUK.** You can change the PIN or unblock the token in Semna too, from the token panel.",
              "**The formats.** Signed PDF (PAdES), `.xades`, `.p7s` and `.p7m` files. Semna creates and verifies the same standard formats.",
              "**Password-encrypted files** in MoldSign's format open in Semna, from the Tools menu.",
              "**Your token driver.** Semna works through the maker's driver and can use the one in MoldSign's folder.",
            ],
          },
        ],
      },
      {
        id: "what-changes",
        h: "What changes",
        blocks: [
          {
            t: "list",
            items: [
              "**One app instead of two.** Signing files, verifying and signing on websites live in the same window.",
              "**No Java.** Semna is a native app for macOS 15 or later, on Macs with Apple Silicon and with Intel.",
              "**Website signing stays off until you turn it on.** Once it is on, you approve each request in a window that shows the website and the document.",
              "**The code is open**, under the MIT licence, for anyone to read on GitHub.",
            ],
          },
        ],
      },
      {
        id: "steps",
        h: "The steps, in order",
        blocks: [
          {
            t: "steps",
            items: [
              "Check your macOS version: Semna needs macOS 15 or later.",
              "Install your token's driver from its maker. If you had MoldSign, its drivers are already on your Mac. The official list is on the [Drivers](@drivers) page.",
              "Install Semna with the [installation guide](@guides/install-mac) and plug in your token. Your certificate shows in the toolbar.",
              "Sign a test PDF, then open it in **Verify**. That tells you the driver, the token and the timestamp all work.",
              "If you sign on msign.gov.md, MPass or with your bank, turn on website signing in **Websites** and click **Replace MoldSign Server**. The full steps are in the [msign.gov.md guide](@guides/msign-mac).",
              "Keep MoldSign installed until you are sure. **Restore MoldSign Server** puts the service back exactly as it was.",
            ],
          },
          {
            t: "note",
            tone: "info",
            text: "Only one app can answer on the local address. While Semna has replaced MoldSign Server, MoldSign Desktop does not work. Signing files works in both apps at any time.",
          },
        ],
      },
      {
        id: "comparison",
        h: "MoldSign and Semna, point by point",
        blocks: [
          {
            t: "list",
            items: [
              "**Apps to install:** MoldSign and MoldSign Server, two. Semna, one.",
              "**Java:** required by MoldSign. Semna does not use Java.",
              "**Mac processors:** with MoldSign it depends on the version and the drivers. Semna runs natively on Apple Silicon and on Intel.",
              "**Website signing:** MoldSign Server starts when you log in. In Semna it is built in and off until you turn it on.",
              "**Source code:** MoldSign does not publish it. Semna is open source, under the MIT licence.",
            ],
          },
        ],
      },
      {
        id: "what-it-does-not-do",
        h: "What Semna does not do",
        blocks: [
          {
            t: "list",
            items: [
              "**Certificate renewal.** That goes through STISC. Semna tells you in good time when your certificate is about to expire.",
              "**Operations that can erase the token**, such as generating new keys.",
              "**The electronic ID card (eID).** Semna is made for USB tokens issued by STISC.",
              "**Windows and Linux.** Those versions are in progress. Until then, keep the STISC apps on those systems.",
            ],
          },
        ],
      },
      {
        id: "companies",
        h: "For a company with several Macs",
        blocks: [
          {
            t: "p",
            text: "Semna has no accounts, licences or central server. Each person installs it on their own Mac and signs with their own token, and the driver is installed on each Mac from its maker. For automated checks and Terminal workflows there is the [command line tool](@guides/cli), which uses the same code as the app.",
          },
          {
            t: "p",
            text: "Semna is an independent project, not affiliated with STISC. If your institution or bank has its own rules about signing apps, check them before you switch.",
          },
        ],
      },
    ],
    faq: [
      { q: "Do I have to uninstall MoldSign?", a: "No. Both can stay on the same Mac. Only one app at a time can answer websites, and **Restore MoldSign Server** hands that role back to MoldSign." },
      { q: "Do I need a new certificate for Semna?", a: "No. Semna uses the certificate on your token, issued by STISC. The signature's legal value comes from that certificate, not from the app." },
      { q: "Can Semna verify documents signed with MoldSign?", a: "Yes, when they are in the standard PAdES, XAdES or CAdES formats. Open them in **Verify**, or right-click the file in Finder and choose **Verify with Semna**." },
    ],
  },
};

export default page;
