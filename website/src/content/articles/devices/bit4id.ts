import type { ArticleSet } from "../../types";

const article: ArticleSet = {
  id: "bit4id",
  updated: "2026-11-28",
  related: [
    "guides/install-mac",
    "troubleshooting/token-not-detected-mac",
    "troubleshooting/no-certificate-found",
    "devices/epass2003",
    "devices/safenet-etoken",
  ],
  ro: {
    slug: "bit4id-mac",
    title: "Token bit4id pe Mac: driver și semnare",
    metaTitle: "Token bit4id pe Mac: driver și semnare",
    description:
      "Tokenurile bit4id pe Mac, cu Intel sau Apple Silicon: driverul libbit4xpki, unde se instalează, cum îl verifici în Semna, cum semnezi și ce faci când nu apare.",
    lede:
      "Tokenurile bit4id comunică cu Semna prin driverul producătorului, biblioteca libbit4xpki. Semna nu include drivere, dar o găsește singură după instalare și îți arată în Setări dacă este pregătită.",
    sections: [
      {
        id: "recunoaste",
        h: "Cum recunoști un token bit4id",
        blocks: [
          {
            t: "p",
            text: "bit4id este un producător de tokenuri și programe de semnătură electronică, astăzi parte din grupul Namirial. Pentru dispozitivele lui, pagina de drivere a STISC oferă un program de instalare pentru macOS. Ca să afli dacă tokenul tău este bit4id, verifică:",
          },
          {
            t: "list",
            items: [
              "Corpul tokenului și ambalajul: caută marca bit4id.",
              "Actele primite la emiterea certificatului, unde este trecut dispozitivul.",
              "Aplicația **Informații sistem** de pe Mac (o găsești cu Spotlight), secțiunea USB: numele produsului și al producătorului vin chiar de la dispozitiv.",
              "În Semna, după ce driverul funcționează, secțiunea `Detaliile dispozitivului` din panoul tokenului (cipul cu numele tău din bara de instrumente) arată modelul, cititorul și driverul folosit.",
            ],
          },
          {
            t: "note",
            tone: "info",
            text: "Această pagină este despre tokenuri USB. Semna nu oferă suport pentru buletinul de identitate electronic.",
          },
        ],
      },
      {
        id: "driver",
        h: "Driverul bit4id pe macOS: libbit4xpki",
        blocks: [
          {
            t: "p",
            text: "Semna comunică cu tokenul prin driverul PKCS#11 al producătorului. Pentru bit4id, acesta este biblioteca libbit4xpki.dylib, inclusă în programele bit4id pentru macOS, cum sunt Universal Middleware și PKI Manager. Semna nu include niciun driver, deci îl instalezi tu din sursa oficială.",
          },
          { t: "driver", device: "bit4id" },
          {
            t: "steps",
            items: [
              "Descarcă programul bit4id pentru macOS din sursa indicată mai sus sau de pe pagina [Drivere](@drivers).",
              "Deschide fișierul descărcat și urmează pașii programului de instalare. macOS îți poate cere parola contului.",
              "Scoate tokenul din Mac și introdu-l din nou.",
              "Deschide Semna și verifică starea driverului, ca în secțiunea de mai jos.",
            ],
          },
          {
            t: "note",
            tone: "caution",
            text: "Un driver rulează în Semna și vede codul PIN pe care îl introduci. Instalează-l doar din sursa oficială a producătorului sau de pe pagina de drivere a STISC, niciodată dintr-o arhivă primită pe chat sau găsită pe un forum.",
          },
        ],
      },
      {
        id: "unde-se-instaleaza",
        h: "Unde se instalează driverul libbit4xpki",
        blocks: [
          {
            t: "p",
            text: "Semna caută automat biblioteca în locurile folosite de programele bit4id, în această ordine:",
          },
          {
            t: "list",
            items: [
              "`/Library/bit4id/pkcs11/libbit4xpki.dylib`",
              "`/Applications/PKIManager-bit4id.app/Contents/Resources/etc/libbit4xpki.dylib`",
              "`/Applications/STISC/MoldSign/native_lib/libbit4xpki.dylib`, dacă ai MoldSign instalat",
            ],
          },
          {
            t: "p",
            text: "Un driver găsit automat se încarcă doar dacă nici fișierul, nici dosarele de deasupra lui nu pot fi modificate de contul tău, ca alt program să nu poată strecura un driver fals care ar vedea PIN-ul. Pe un cont de administrator dosarul /Applications poate fi modificat, deci copiile din PKI Manager și din MoldSign se încarcă singure doar pe un cont standard. Pe un cont de administrator, dacă ai încredere în ele, alegi dosarul la `Dosarul driverelor`, cu butonul `Schimbă`.",
          },
          {
            t: "p",
            text: "Versiunile vechi bit4id foloseau un fișier cu alt nume, libbit4ipki.dylib, pe care Semna nu îl caută. Dacă ai doar o versiune veche, instalează una actuală.",
          },
        ],
      },
      {
        id: "verificare-semna",
        h: "Verifică driverul bit4id în Semna",
        blocks: [
          {
            t: "steps",
            items: [
              "Deschide Setările Semna: apasă ⌘, sau alege în bara de instrumente `Instrumente`, apoi `Driverele tokenului…`.",
              "Alege fila `Drivere`.",
              "Caută rândul bit4id, cu fișierul libbit4xpki.dylib, și citește starea din dreapta.",
            ],
          },
          {
            t: "list",
            items: [
              "`Pregătit`: driverul s-a încărcat. Lângă stare vezi versiunea PKCS#11 și numărul de sloturi, iar dedesubt calea, de exemplu `Instalat pe acest Mac: /Library/bit4id/pkcs11/libbit4xpki.dylib`.",
              "`Negăsit`: fișierul nu există în niciuna din căile de mai sus. Instalează driverul și reintrodu tokenul.",
              "Nota „Fără versiune pentru Apple Silicon”, pe un Mac cu Apple Silicon: fișierul găsit este făcut doar pentru procesoare Intel și se încarcă doar când Semna rulează pe un Mac cu Intel. Instalează versiunea actuală din sursa oficială.",
              "`Eșuat`: fișierul există, dar nu a putut fi folosit. Motivul apare sub rând.",
            ],
          },
          {
            t: "p",
            text: "Dacă sub rând apare `Nu a fost încărcat din` urmat de o cale, contul tău poate modifica acel fișier, deci Semna nu l-a încărcat automat. Se întâmplă des cu copia din /Applications pe un cont de administrator. Alege dosarul lui la `Dosarul driverelor` doar dacă știi de unde provine.",
          },
        ],
      },
      {
        id: "semnare",
        h: "Semnează documente cu un token bit4id pe Mac",
        blocks: [
          {
            t: "p",
            text: "Când driverul este `Pregătit` și tokenul e conectat, Semna îl găsește în câteva secunde și îi arată numele în cipul tokenului din bara de instrumente, iar certificatele în panoul tokenului.",
          },
          {
            t: "steps",
            items: [
              "Alege `Semnează` în bara de instrumente și trage documentul pe pânză. Un PDF primește semnătură PAdES, orice alt fișier primește XAdES sau CAdES.",
              "Bifează `Adaugă marcă temporală` ca momentul semnării să poată fi dovedit și după expirarea certificatului. Pentru asta ai nevoie de internet.",
              "La un PDF poți activa `Afișează ștampila pe pagină` și o plasezi cu un clic sau prin tragere.",
              "Apasă butonul roșu `Semnează` din dreapta jos și introdu codul PIN al tokenului. PIN-ul ajunge doar la token. Semna îl păstrează doar dacă bifezi `Ține minte PIN-ul pentru acest token`, și atunci doar în Keychain-ul Mac-ului.",
            ],
          },
          {
            t: "p",
            text: "Pentru semnarea pe site-uri precum msign.gov.md, alege `Site-uri` în bara de instrumente și activează `Permite semnarea de pe site-uri` în coloana din dreapta. Instalarea Semna pas cu pas este în [ghidul de instalare pe Mac](@guides/install-mac).",
          },
        ],
      },
      {
        id: "probleme",
        h: "Probleme frecvente cu tokenurile bit4id pe Mac",
        blocks: [
          {
            t: "list",
            items: [
              "**Tokenul nu apare în Semna.** Verifică întâi starea din `Drivere`. Dacă driverul este `Pregătit`, scoate tokenul, așteaptă câteva secunde și introdu-l din nou, direct în Mac. Toți pașii sunt în [tokenul nu este detectat pe Mac](@troubleshooting/token-not-detected-mac).",
              "**Ai instalat PKI Manager, dar driverul apare `Negăsit`.** Pe un cont de administrator, copia din /Applications nu se încarcă automat. Citește mesajul de sub rând și alege dosarul dacă ai încredere în el.",
              "**Nu apar certificate.** Semna afișează `Nu s-au găsit certificate pe acest token.` Cauzele și soluțiile sunt în [nu s-a găsit niciun certificat](@troubleshooting/no-certificate-found).",
              "**Codul PIN este blocat.** După prea multe încercări greșite folosești `Deblochează cu PUK`. Dacă și PUK-ul este blocat, doar STISC te mai poate ajuta cu acest token.",
              "**Driverul are starea `Eșuat`.** Reinstalează driverul din sursa oficială. Dacă nu ajută, apasă `Copiază raportul` în `Drivere` și deschide o problemă pe [GitHub](https://github.com/Byteet/semna/issues).",
            ],
          },
          {
            t: "error",
            text: "Nu s-a găsit niciun certificat! Verificați dacă ați inserat cardul sau token-ul…",
            source: "MoldSign și site-urile care îl folosesc",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Ce driver folosește un token bit4id pe Mac?",
        a: "Biblioteca libbit4xpki.dylib din programele bit4id pentru macOS. Semna o găsește singură după instalare.",
      },
      {
        q: "Am nevoie de MoldSign ca să folosesc tokenul bit4id în Semna?",
        a: "Nu. Îți trebuie doar driverul bit4id instalat. Dacă MoldSign este deja pe Mac, Semna poate folosi și driverul din dosarul lui.",
      },
      {
        q: "Pot semna cu buletinul electronic în Semna?",
        a: "Nu. Semna lucrează cu tokenurile USB emise pentru MoldSign și nu oferă suport pentru buletinul de identitate electronic.",
      },
    ],
    howTo: true,
  },
  ru: {
    slug: "bit4id-mac",
    title: "Токен bit4id на Mac: драйвер и подпись",
    metaTitle: "Токен bit4id на Mac: драйвер и подпись",
    description:
      "Токены bit4id на Mac с Intel или Apple Silicon: драйвер libbit4xpki, куда он устанавливается, как проверить его в Semna, как подписывать и что делать, если токена нет.",
    lede:
      "Токены bit4id работают с Semna через драйвер производителя, библиотеку libbit4xpki. Semna не содержит драйверов, но сама находит её после установки и показывает в настройках, готова ли она.",
    sections: [
      {
        id: "kak-uznat",
        h: "Как узнать токен bit4id",
        blocks: [
          {
            t: "p",
            text: "bit4id производит токены и программы для электронной подписи и сейчас входит в группу Namirial. Для его устройств на странице драйверов STISC есть установщик для macOS. Чтобы понять, bit4id ли у вас, проверьте:",
          },
          {
            t: "list",
            items: [
              "Корпус токена и упаковку: ищите марку bit4id.",
              "Документы, полученные при выпуске сертификата, где указано устройство.",
              "Приложение **Информация о системе** на Mac (найдите его через Spotlight), раздел USB: название продукта и производителя сообщает само устройство.",
              "В Semna, когда драйвер работает, раздел `Сведения о токене` в панели токена (кнопка с вашим именем на панели инструментов) показывает модель, считыватель и используемый драйвер.",
            ],
          },
          {
            t: "note",
            tone: "info",
            text: "Эта страница о USB-токенах. Электронное удостоверение личности Semna не поддерживает.",
          },
        ],
      },
      {
        id: "drajver",
        h: "Драйвер bit4id для macOS: libbit4xpki",
        blocks: [
          {
            t: "p",
            text: "Semna работает с токеном через драйвер PKCS#11 от производителя. Для bit4id это библиотека libbit4xpki.dylib, которая входит в программы bit4id для macOS, например Universal Middleware и PKI Manager. Драйверов в Semna нет, поэтому вы устанавливаете его сами из официального источника.",
          },
          { t: "driver", device: "bit4id" },
          {
            t: "steps",
            items: [
              "Скачайте программу bit4id для macOS из источника, указанного выше, или со страницы [Драйверы](@drivers).",
              "Откройте скачанный файл и пройдите шаги установщика. macOS может запросить пароль учётной записи.",
              "Извлеките токен и вставьте его снова.",
              "Откройте Semna и проверьте состояние драйвера, как описано ниже.",
            ],
          },
          {
            t: "note",
            tone: "caution",
            text: "Драйвер работает внутри Semna и видит вводимый PIN-код. Устанавливайте его только из официального источника производителя или со страницы драйверов STISC, а не из архива, присланного в чате или найденного на форуме.",
          },
        ],
      },
      {
        id: "kuda-ustanavlivaetsya",
        h: "Куда устанавливается драйвер libbit4xpki",
        blocks: [
          {
            t: "p",
            text: "Semna автоматически ищет библиотеку там, куда её кладут программы bit4id, по порядку:",
          },
          {
            t: "list",
            items: [
              "`/Library/bit4id/pkcs11/libbit4xpki.dylib`",
              "`/Applications/PKIManager-bit4id.app/Contents/Resources/etc/libbit4xpki.dylib`",
              "`/Applications/STISC/MoldSign/native_lib/libbit4xpki.dylib`, если установлен MoldSign",
            ],
          },
          {
            t: "p",
            text: "Найденный автоматически драйвер загружается, только если ни файл, ни папки над ним не может изменить ваша учётная запись, чтобы другая программа не подложила поддельный драйвер, который увидит PIN-код. У администратора папка /Applications доступна для записи, поэтому копии из PKI Manager и MoldSign загружаются сами только в стандартной учётной записи. В учётной записи администратора, если вы им доверяете, выберите папку в поле `Папка драйверов` кнопкой `Изменить`.",
          },
          {
            t: "p",
            text: "Старые версии bit4id использовали файл с другим именем, libbit4ipki.dylib, и Semna его не ищет. Если у вас только старая версия, установите актуальную.",
          },
        ],
      },
      {
        id: "proverka-v-semna",
        h: "Проверка драйвера bit4id в Semna",
        blocks: [
          {
            t: "steps",
            items: [
              "Откройте настройки Semna: нажмите ⌘, или выберите на панели инструментов `Инструменты`, затем `Драйверы токена…`.",
              "Перейдите на вкладку `Драйверы`.",
              "Найдите строку bit4id с файлом libbit4xpki.dylib и посмотрите состояние справа.",
            ],
          },
          {
            t: "list",
            items: [
              "`Готов`: драйвер загружен. Рядом указаны версия PKCS#11 и число слотов, ниже путь, например `Установлен на этом Mac: /Library/bit4id/pkcs11/libbit4xpki.dylib`.",
              "`Не найден`: файла нет ни по одному из путей выше. Установите драйвер и вставьте токен заново.",
              "Пометка `Нет версии для Apple Silicon` на Mac с Apple Silicon: найденный файл собран только для процессоров Intel и загружается, только когда Semna запущена на Mac с Intel. Установите актуальную версию из официального источника.",
              "`Сбой`: файл есть, но использовать его не удалось. Причина указана под строкой.",
            ],
          },
          {
            t: "p",
            text: "Если под строкой написано `Не загружен из` и путь, ваша учётная запись может изменить этот файл, поэтому Semna не загрузила его автоматически. Так часто бывает с копией в /Applications у администратора. Выбирайте его папку в поле `Папка драйверов`, только если знаете, откуда он взялся.",
          },
        ],
      },
      {
        id: "podpis",
        h: "Подпись документов токеном bit4id на Mac",
        blocks: [
          {
            t: "p",
            text: "Когда драйвер в состоянии `Готов` и токен подключён, Semna находит его за несколько секунд и показывает имя владельца в кнопке токена на панели инструментов, а сертификаты в панели токена.",
          },
          {
            t: "steps",
            items: [
              "Выберите `Подписать` на панели инструментов и перетащите документ на полотно. PDF получает подпись PAdES, любой другой файл получает XAdES или CAdES.",
              "Включите `Добавить метку времени`, чтобы время подписи можно было подтвердить и после истечения сертификата. Для этого нужен интернет.",
              "Для PDF можно включить `Показать штамп на странице` и разместить его щелчком или перетаскиванием.",
              "Нажмите красную кнопку `Подписать` справа внизу и введите PIN-код токена. PIN передаётся только токену. Semna сохраняет его, только если вы отметите `Запомнить PIN для этого токена`, и тогда только в Связке ключей Mac.",
            ],
          },
          {
            t: "p",
            text: "Для подписи на сайтах вроде msign.gov.md выберите `Сайты` на панели инструментов и включите `Разрешить подпись с сайтов` в колонке справа. Установка Semna по шагам описана в [инструкции по установке на Mac](@guides/install-mac).",
          },
        ],
      },
      {
        id: "problemy",
        h: "Частые проблемы с токенами bit4id на Mac",
        blocks: [
          {
            t: "list",
            items: [
              "**Токен не появляется в Semna.** Сначала проверьте состояние на вкладке `Драйверы`. Если драйвер `Готов`, извлеките токен, подождите несколько секунд и вставьте его снова, прямо в Mac. Все шаги в статье [токен не определяется на Mac](@troubleshooting/token-not-detected-mac).",
              "**PKI Manager установлен, а драйвер `Не найден`.** У администратора копия в /Applications не загружается автоматически. Прочитайте сообщение под строкой и выберите папку, если доверяете ей.",
              "**Нет сертификатов.** Semna пишет `На этом токене нет сертификатов.` Причины и решения в статье [сертификат не найден](@troubleshooting/no-certificate-found).",
              "**PIN-код заблокирован.** После слишком многих неверных попыток используйте `Разблокировать PUK`. Если заблокирован и PUK-код, с этим токеном может помочь только STISC.",
              "**Драйвер в состоянии `Сбой`.** Переустановите драйвер из официального источника. Если не помогло, нажмите `Скопировать отчёт` на вкладке `Драйверы` и создайте обращение на [GitHub](https://github.com/Byteet/semna/issues).",
            ],
          },
          {
            t: "error",
            text: "Nu s-a găsit niciun certificat! Verificați dacă ați inserat cardul sau token-ul…",
            source: "MoldSign и сайты, которые его используют",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Какой драйвер нужен токену bit4id на Mac?",
        a: "Библиотека libbit4xpki.dylib из программ bit4id для macOS. Semna находит её сама после установки.",
      },
      {
        q: "Нужен ли MoldSign, чтобы работать с токеном bit4id в Semna?",
        a: "Нет. Достаточно установленного драйвера bit4id. Если MoldSign уже стоит на Mac, Semna может использовать и драйвер из его папки.",
      },
      {
        q: "Можно ли подписывать в Semna электронным удостоверением личности?",
        a: "Нет. Semna работает с USB-токенами, выпущенными для MoldSign, и не поддерживает электронное удостоверение личности.",
      },
    ],
    howTo: true,
  },
  en: {
    slug: "bit4id-mac",
    title: "bit4id token on Mac: driver and signing",
    metaTitle: "bit4id token on Mac: driver and signing",
    description:
      "bit4id tokens on a Mac, Intel or Apple Silicon: the libbit4xpki driver, where it installs, how to check it in Semna, how to sign and what to do if the token is missing.",
    lede:
      "bit4id tokens talk to Semna through the manufacturer's driver, the libbit4xpki library. Semna ships no drivers, but it finds the library by itself after installation and shows in Settings whether it is ready.",
    sections: [
      {
        id: "recognise",
        h: "How to recognise a bit4id token",
        blocks: [
          {
            t: "p",
            text: "bit4id makes tokens and electronic signature software and is now part of the Namirial group. STISC's driver page offers a macOS installer for its devices. To find out whether your token is a bit4id, check:",
          },
          {
            t: "list",
            items: [
              "The token body and its packaging: look for the bit4id brand.",
              "The papers you received when the certificate was issued, which name the device.",
              "The **System Information** app on your Mac (find it with Spotlight), USB section: the product and manufacturer names there come from the device itself.",
              "In Semna, once the driver works, `Token details` in the token panel (the chip with your name in the toolbar) shows the model, the reader and the driver in use.",
            ],
          },
          {
            t: "note",
            tone: "info",
            text: "This page is about USB tokens. Semna does not support the electronic identity card.",
          },
        ],
      },
      {
        id: "driver",
        h: "The bit4id driver for macOS: libbit4xpki",
        blocks: [
          {
            t: "p",
            text: "Semna talks to the token through the manufacturer's PKCS#11 driver. For bit4id this is libbit4xpki.dylib, included in bit4id's macOS software such as Universal Middleware and PKI Manager. Semna includes no drivers, so you install it yourself from the official source.",
          },
          { t: "driver", device: "bit4id" },
          {
            t: "steps",
            items: [
              "Download the bit4id software for macOS from the source shown above or from the [Drivers](@drivers) page.",
              "Open the downloaded file and follow the installer. macOS may ask for your account password.",
              "Unplug the token and plug it in again.",
              "Open Semna and check the driver status as described below.",
            ],
          },
          {
            t: "note",
            tone: "caution",
            text: "A driver runs inside Semna and sees the PIN you type. Install it only from the manufacturer's official source or STISC's driver page, never from an archive sent in a chat or found on a forum.",
          },
        ],
      },
      {
        id: "install-location",
        h: "Where the libbit4xpki driver installs",
        blocks: [
          {
            t: "p",
            text: "Semna automatically looks for the library where bit4id's software puts it, in this order:",
          },
          {
            t: "list",
            items: [
              "`/Library/bit4id/pkcs11/libbit4xpki.dylib`",
              "`/Applications/PKIManager-bit4id.app/Contents/Resources/etc/libbit4xpki.dylib`",
              "`/Applications/STISC/MoldSign/native_lib/libbit4xpki.dylib`, if MoldSign is installed",
            ],
          },
          {
            t: "p",
            text: "A driver found automatically is loaded only if neither the file nor any folder above it can be changed by your user account, so no other program can slip in a fake driver that would see your PIN. On an administrator account /Applications is writable, so the copies inside PKI Manager and MoldSign load by themselves only on a standard account. On an administrator account, if you trust them, pick the folder under `Driver folder` with the `Change` button.",
          },
          {
            t: "p",
            text: "Older bit4id versions used a file with a different name, libbit4ipki.dylib, which Semna does not look for. If you only have an old version, install a current one.",
          },
        ],
      },
      {
        id: "check-in-semna",
        h: "Check the bit4id driver in Semna",
        blocks: [
          {
            t: "steps",
            items: [
              "Open Semna's Settings: press ⌘, or choose `Tools`, then `Token drivers…` in the toolbar.",
              "Choose the `Drivers` tab.",
              "Find the bit4id row with the libbit4xpki.dylib file and read the status on the right.",
            ],
          },
          {
            t: "list",
            items: [
              "`Ready`: the driver loaded. Next to it you see the PKCS#11 version and the number of slots, and below it the path, for example `Installed on this Mac: /Library/bit4id/pkcs11/libbit4xpki.dylib`.",
              "`Not found`: the file is in none of the paths above. Install the driver and plug the token in again.",
              "The note \"No Apple Silicon version\" on an Apple Silicon Mac: the file found is built for Intel processors only and loads only when Semna runs on an Intel Mac. Install the current version from the official source.",
              "`Failed`: the file exists but could not be used. The reason appears below the row.",
            ],
          },
          {
            t: "p",
            text: "If the row says `Not loaded from` followed by a path, your account can change that file, so Semna did not load it automatically. This often happens with the copy in /Applications on an administrator account. Choose its folder under `Driver folder` only if you know where it came from.",
          },
        ],
      },
      {
        id: "signing",
        h: "Sign documents with a bit4id token on a Mac",
        blocks: [
          {
            t: "p",
            text: "Once the driver is `Ready` and the token is plugged in, Semna finds it within a few seconds and shows the holder's name in the token chip in the toolbar and the certificates in the token panel.",
          },
          {
            t: "steps",
            items: [
              "Choose `Sign` in the toolbar and drop the document on the cloth. A PDF gets a PAdES signature, any other file gets XAdES or CAdES.",
              "Tick `Add a trusted timestamp` so the signing time can still be proven after the certificate expires. This needs internet.",
              "For a PDF you can turn on `Show stamp on the page` and place it with a click or by dragging.",
              "Click the red `Sign` button at the bottom right and enter the token's PIN. The PIN goes only to the token. Semna keeps it only if you tick `Remember PIN for this token`, and then only in your Mac's Keychain.",
            ],
          },
          {
            t: "p",
            text: "To sign on websites such as msign.gov.md, choose `Websites` in the toolbar and turn on `Allow signing from websites` in the column on the right. Installing Semna step by step is covered in the [Mac install guide](@guides/install-mac).",
          },
        ],
      },
      {
        id: "common-problems",
        h: "Common bit4id token problems on a Mac",
        blocks: [
          {
            t: "list",
            items: [
              "**The token does not appear in Semna.** First check the status under `Drivers`. If the driver is `Ready`, unplug the token, wait a few seconds and plug it straight into the Mac again. All the steps are in [token not detected on Mac](@troubleshooting/token-not-detected-mac).",
              "**PKI Manager is installed but the driver shows `Not found`.** On an administrator account the copy in /Applications is not loaded automatically. Read the message below the row and pick the folder if you trust it.",
              "**No certificates appear.** Semna shows `No certificates were found on this token.` Causes and fixes are in [no certificate found](@troubleshooting/no-certificate-found).",
              "**The PIN is locked.** After too many wrong attempts, use `Unblock with PUK`. If the PUK is locked too, only STISC can help with this token.",
              "**The driver shows `Failed`.** Reinstall the driver from the official source. If that does not help, click `Copy report` under `Drivers` and open an issue on [GitHub](https://github.com/Byteet/semna/issues).",
            ],
          },
          {
            t: "error",
            text: "Nu s-a găsit niciun certificat! Verificați dacă ați inserat cardul sau token-ul…",
            source: "MoldSign and the websites that use it",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Which driver does a bit4id token use on a Mac?",
        a: "The libbit4xpki.dylib library from bit4id's macOS software. Semna finds it by itself after installation.",
      },
      {
        q: "Do I need MoldSign to use a bit4id token in Semna?",
        a: "No. You only need the bit4id driver installed. If MoldSign is already on the Mac, Semna can also use the driver in its folder.",
      },
      {
        q: "Can I sign with the electronic ID card in Semna?",
        a: "No. Semna works with USB tokens issued for MoldSign and does not support the electronic identity card.",
      },
    ],
    howTo: true,
  },
};

export default article;
