import type { ArticleSet } from "../../types";

const article: ArticleSet = {
  id: "idprime",
  updated: "2026-11-28",
  related: [
    "devices/safenet-etoken",
    "guides/install-mac",
    "troubleshooting/token-not-detected-mac",
    "troubleshooting/no-certificate-found",
  ],
  ro: {
    slug: "idprime-mac",
    title: "Card Thales IDPrime pe Mac: driver și semnare",
    metaTitle: "Thales IDPrime pe Mac: driver și semnare",
    description:
      "Cardurile Thales IDPrime pe Mac, cu Intel sau Apple Silicon: driverul din SafeNet Authentication Client, unde se instalează, cum îl verifici în Semna și cum semnezi.",
    lede:
      "Pe macOS, cardurile Thales IDPrime funcționează prin SafeNet Authentication Client, același pachet ca pentru SafeNet eToken. Semna nu include drivere, dar găsește singură biblioteca libeToken și îți arată în Setări dacă este pregătită.",
    sections: [
      {
        id: "recunoaste",
        h: "Cum recunoști un card Thales IDPrime",
        blocks: [
          {
            t: "p",
            text: "IDPrime este o familie de carduri inteligente Thales (anterior Gemalto). Un card se folosește într-un cititor de carduri USB conectat la Mac. Lista de dispozitive a STISC nu numește explicit IDPrime, deci verifică ce ai:",
          },
          {
            t: "list",
            items: [
              "Cardul și ambalajul: caută marca IDPrime, Thales sau Gemalto.",
              "Actele primite la emiterea certificatului, unde este trecut dispozitivul.",
              "Aplicația **Informații sistem** de pe Mac (o găsești cu Spotlight), secțiunea USB: aici apare cititorul de carduri, nu cardul însuși.",
              "În Semna, după ce driverul funcționează, secțiunea `Detaliile dispozitivului` din panoul tokenului (cipul cu numele tău din bara de instrumente) arată modelul cardului, cititorul și driverul folosit.",
            ],
          },
          {
            t: "p",
            text: "Dacă ai un token USB SafeNet, nu un card, citește pagina [SafeNet eToken pe Mac](@devices/safenet-etoken). Cardul de identitate electronic nu este suportat de Semna.",
          },
        ],
      },
      {
        id: "driver",
        h: "Driverul IDPrime pe macOS: SafeNet Authentication Client",
        blocks: [
          {
            t: "p",
            text: "Semna semnează prin driverul PKCS#11 al producătorului. Pe macOS, suportul pentru IDPrime vine în SafeNet Authentication Client (SAC) de la Thales: biblioteca libeToken încarcă din același pachet componentele pentru cardurile IDPrime. Așa le folosește și MoldSign. Semna nu include niciun driver, deci instalezi SAC tu.",
          },
          { t: "driver", device: "idprime" },
          {
            t: "steps",
            items: [
              "Descarcă SafeNet Authentication Client pentru macOS din sursa indicată mai sus sau de pe pagina [Drivere](@drivers).",
              "Deschide fișierul descărcat și urmează pașii programului de instalare. macOS îți poate cere parola contului.",
              "Conectează cititorul de carduri și introdu cardul.",
              "Deschide Semna și verifică starea driverului, ca în secțiunea de mai jos.",
            ],
          },
          {
            t: "note",
            tone: "caution",
            text: "Un driver rulează în Semna și vede codul PIN pe care îl introduci. Instalează SAC doar din sursa oficială sau din cea indicată de STISC, niciodată dintr-o arhivă primită pe chat sau găsită pe un forum.",
          },
        ],
      },
      {
        id: "unde-se-instaleaza",
        h: "Unde se instalează driverul pentru IDPrime",
        blocks: [
          {
            t: "p",
            text: "SAC pune biblioteca libeToken în eToken.framework, în /Library/Frameworks, cu o legătură în /usr/local/lib. Pentru cardurile IDPrime, Semna caută automat aceleași fișiere ca pentru SafeNet eToken:",
          },
          {
            t: "list",
            items: [
              "`/usr/local/lib/libeTPkcs11.dylib`",
              "`/usr/local/lib/pkcs11/libeTPkcs11.dylib`",
              "`/Library/Frameworks/eToken.framework/Versions/Current/libeToken.dylib`",
              "`/Library/Frameworks/eToken.framework/Versions/A/libeToken.dylib`",
              "`/Applications/STISC/MoldSign/native_lib/libeToken.dylib`, dacă ai MoldSign instalat",
            ],
          },
          {
            t: "p",
            text: "Pachetul poate conține și o bibliotecă separată, libIDPrimePKCS11.dylib. Semna nu o încarcă automat, pentru că libeToken acoperă deja cardurile IDPrime. Dacă ai nevoie de ea, o adaugi în Setări cu `Adaugă un driver…`.",
          },
          {
            t: "p",
            text: "Un driver găsit automat se încarcă doar dacă nici fișierul, nici dosarele de deasupra lui nu pot fi modificate de contul tău, ca alt program să nu poată strecura un driver fals care ar vedea PIN-ul. Pe un cont de administrator dosarul /Applications poate fi modificat, deci copia din MoldSign nu se încarcă singură. Dacă ai încredere în ea, o alegi la `Dosarul driverelor`, cu butonul `Schimbă`.",
          },
        ],
      },
      {
        id: "verificare-semna",
        h: "Verifică driverul IDPrime în Semna",
        blocks: [
          {
            t: "steps",
            items: [
              "Deschide Setările Semna: apasă ⌘, sau alege în bara de instrumente `Instrumente`, apoi `Driverele tokenului…`.",
              "Alege fila `Drivere`.",
              "Caută rândul SafeNet / Thales IDPrime, cu fișierul libeToken.dylib, și citește starea din dreapta.",
            ],
          },
          {
            t: "list",
            items: [
              "`Pregătit`: driverul s-a încărcat. Lângă stare vezi versiunea PKCS#11 și numărul de sloturi, iar dedesubt calea din eToken.framework.",
              "`Negăsit`: SAC nu este instalat sau a fost instalat în alt loc. Instalează-l și reintrodu cardul.",
              "Nota „Fără versiune pentru Apple Silicon”, pe un Mac cu Apple Silicon: fișierul găsit este făcut doar pentru procesoare Intel și se încarcă doar când Semna rulează pe un Mac cu Intel. Instalează o versiune actuală de SAC.",
              "`Eșuat`: fișierul există, dar nu a putut fi folosit. Motivul apare sub rând.",
            ],
          },
          {
            t: "p",
            text: "Dacă sub rând apare `Nu a fost încărcat din` urmat de o cale, contul tău poate modifica acel fișier, deci Semna nu l-a încărcat automat. Alege dosarul lui la `Dosarul driverelor` doar dacă știi de unde provine.",
          },
        ],
      },
      {
        id: "semnare",
        h: "Semnează documente cu un card IDPrime pe Mac",
        blocks: [
          {
            t: "p",
            text: "Când driverul este `Pregătit` și cardul e în cititor, Semna îl găsește în câteva secunde și îi arată numele în cipul tokenului din bara de instrumente, iar certificatele în panoul tokenului.",
          },
          {
            t: "steps",
            items: [
              "Alege `Semnează` în bara de instrumente și trage documentul pe pânză. Un PDF primește semnătură PAdES, orice alt fișier primește XAdES sau CAdES.",
              "Bifează `Adaugă marcă temporală` ca momentul semnării să poată fi dovedit și după expirarea certificatului. Pentru asta ai nevoie de internet.",
              "La un PDF poți activa `Afișează ștampila pe pagină` și o plasezi cu un clic sau prin tragere.",
              "Apasă butonul roșu `Semnează` din dreapta jos și introdu codul PIN al cardului. PIN-ul ajunge doar la card. Semna îl păstrează doar dacă bifezi `Ține minte PIN-ul pentru acest token`, și atunci doar în Keychain-ul Mac-ului.",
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
        h: "Probleme frecvente cu IDPrime pe Mac",
        blocks: [
          {
            t: "list",
            items: [
              "**Cardul nu apare în Semna.** Verifică întâi starea din `Drivere`. Dacă driverul este `Pregătit`, scoate cardul din cititor și introdu-l din nou, apoi încearcă și cititorul în alt port USB. Toți pașii sunt în [tokenul nu este detectat pe Mac](@troubleshooting/token-not-detected-mac).",
              "**Nu apar certificate.** Semna afișează `Nu s-au găsit certificate pe acest token.` Cauzele și soluțiile sunt în [nu s-a găsit niciun certificat](@troubleshooting/no-certificate-found).",
              "**Codul PIN este blocat.** După prea multe încercări greșite folosești `Deblochează cu PUK`. Dacă și PUK-ul este blocat, doar STISC te mai poate ajuta.",
              "**Driverul are starea `Eșuat`.** Reinstalează SAC din sursa oficială. Dacă nu ajută, apasă `Copiază raportul` în `Drivere` și deschide o problemă pe [GitHub](https://github.com/Byteet/semna/issues).",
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
        q: "Ce driver folosește un card IDPrime pe Mac?",
        a: "SafeNet Authentication Client de la Thales. Semna încarcă din el biblioteca libeToken.dylib, care servește și cardurile IDPrime.",
      },
      {
        q: "Am nevoie de un cititor de carduri?",
        a: "Da, un card IDPrime se introduce într-un cititor de carduri conectat la Mac. Semna îl găsește în câteva secunde după ce introduci cardul.",
      },
      {
        q: "De ce nu încarcă Semna automat libIDPrimePKCS11.dylib?",
        a: "Pentru că libeToken din SAC acoperă deja cardurile IDPrime, așa cum le folosește și MoldSign. Dacă ai nevoie de biblioteca separată, o adaugi în Setări cu `Adaugă un driver…`.",
      },
    ],
    howTo: true,
  },
  ru: {
    slug: "idprime-mac",
    title: "Карта Thales IDPrime на Mac: драйвер и подпись",
    metaTitle: "Thales IDPrime на Mac: драйвер и подпись",
    description:
      "Карты Thales IDPrime на Mac с Intel или Apple Silicon: драйвер из SafeNet Authentication Client, куда он устанавливается, как проверить его в Semna и как подписывать.",
    lede:
      "На macOS карты Thales IDPrime работают через SafeNet Authentication Client, тот же пакет, что и для SafeNet eToken. Semna не содержит драйверов, но сама находит библиотеку libeToken и показывает в настройках, готова ли она.",
    sections: [
      {
        id: "kak-uznat",
        h: "Как узнать карту Thales IDPrime",
        blocks: [
          {
            t: "p",
            text: "IDPrime это семейство смарт-карт Thales (раньше Gemalto). Карта используется в USB-кардридере, подключённом к Mac. В списке устройств STISC IDPrime прямо не назван, поэтому проверьте, что у вас:",
          },
          {
            t: "list",
            items: [
              "Карту и упаковку: ищите марку IDPrime, Thales или Gemalto.",
              "Документы, полученные при выпуске сертификата, где указано устройство.",
              "Приложение **Информация о системе** на Mac (найдите его через Spotlight), раздел USB: там виден кардридер, а не сама карта.",
              "В Semna, когда драйвер работает, раздел `Сведения о токене` в панели токена (кнопка с вашим именем на панели инструментов) показывает модель карты, считыватель и используемый драйвер.",
            ],
          },
          {
            t: "p",
            text: "Если у вас USB-токен SafeNet, а не карта, прочитайте страницу [SafeNet eToken на Mac](@devices/safenet-etoken). Электронное удостоверение личности Semna не поддерживает.",
          },
        ],
      },
      {
        id: "drajver",
        h: "Драйвер IDPrime для macOS: SafeNet Authentication Client",
        blocks: [
          {
            t: "p",
            text: "Semna подписывает через драйвер PKCS#11 от производителя. На macOS поддержка IDPrime входит в SafeNet Authentication Client (SAC) от Thales: библиотека libeToken загружает из того же пакета компоненты для карт IDPrime. Так их использует и MoldSign. Драйверов в Semna нет, поэтому SAC вы устанавливаете сами.",
          },
          { t: "driver", device: "idprime" },
          {
            t: "steps",
            items: [
              "Скачайте SafeNet Authentication Client для macOS из источника, указанного выше, или со страницы [Драйверы](@drivers).",
              "Откройте скачанный файл и пройдите шаги установщика. macOS может запросить пароль учётной записи.",
              "Подключите кардридер и вставьте карту.",
              "Откройте Semna и проверьте состояние драйвера, как описано ниже.",
            ],
          },
          {
            t: "note",
            tone: "caution",
            text: "Драйвер работает внутри Semna и видит вводимый PIN-код. Устанавливайте SAC только из официального источника или из того, на который ссылается STISC, а не из архива, присланного в чате или найденного на форуме.",
          },
        ],
      },
      {
        id: "kuda-ustanavlivaetsya",
        h: "Куда устанавливается драйвер для IDPrime",
        blocks: [
          {
            t: "p",
            text: "SAC кладёт библиотеку libeToken в eToken.framework в папке /Library/Frameworks и создаёт ссылку в /usr/local/lib. Для карт IDPrime Semna автоматически ищет те же файлы, что и для SafeNet eToken:",
          },
          {
            t: "list",
            items: [
              "`/usr/local/lib/libeTPkcs11.dylib`",
              "`/usr/local/lib/pkcs11/libeTPkcs11.dylib`",
              "`/Library/Frameworks/eToken.framework/Versions/Current/libeToken.dylib`",
              "`/Library/Frameworks/eToken.framework/Versions/A/libeToken.dylib`",
              "`/Applications/STISC/MoldSign/native_lib/libeToken.dylib`, если установлен MoldSign",
            ],
          },
          {
            t: "p",
            text: "В пакете может быть и отдельная библиотека libIDPrimePKCS11.dylib. Semna не загружает её автоматически, потому что libeToken уже обслуживает карты IDPrime. Если она вам нужна, добавьте её в настройках кнопкой `Добавить драйвер…`.",
          },
          {
            t: "p",
            text: "Найденный автоматически драйвер загружается, только если ни файл, ни папки над ним не может изменить ваша учётная запись, чтобы другая программа не подложила поддельный драйвер, который увидит PIN-код. У администратора папка /Applications доступна для записи, поэтому копия из MoldSign сама не загрузится. Если вы ей доверяете, выберите её в поле `Папка драйверов` кнопкой `Изменить`.",
          },
        ],
      },
      {
        id: "proverka-v-semna",
        h: "Проверка драйвера IDPrime в Semna",
        blocks: [
          {
            t: "steps",
            items: [
              "Откройте настройки Semna: нажмите ⌘, или выберите на панели инструментов `Инструменты`, затем `Драйверы токена…`.",
              "Перейдите на вкладку `Драйверы`.",
              "Найдите строку SafeNet / Thales IDPrime с файлом libeToken.dylib и посмотрите состояние справа.",
            ],
          },
          {
            t: "list",
            items: [
              "`Готов`: драйвер загружен. Рядом указаны версия PKCS#11 и число слотов, ниже путь внутри eToken.framework.",
              "`Не найден`: SAC не установлен или установлен в другое место. Установите его и вставьте карту заново.",
              "Пометка `Нет версии для Apple Silicon` на Mac с Apple Silicon: найденный файл собран только для процессоров Intel и загружается, только когда Semna запущена на Mac с Intel. Установите актуальную версию SAC.",
              "`Сбой`: файл есть, но использовать его не удалось. Причина указана под строкой.",
            ],
          },
          {
            t: "p",
            text: "Если под строкой написано `Не загружен из` и путь, ваша учётная запись может изменить этот файл, поэтому Semna не загрузила его автоматически. Выбирайте его папку в поле `Папка драйверов`, только если знаете, откуда он взялся.",
          },
        ],
      },
      {
        id: "podpis",
        h: "Подпись документов картой IDPrime на Mac",
        blocks: [
          {
            t: "p",
            text: "Когда драйвер в состоянии `Готов` и карта в кардридере, Semna находит её за несколько секунд и показывает имя владельца в кнопке токена на панели инструментов, а сертификаты в панели токена.",
          },
          {
            t: "steps",
            items: [
              "Выберите `Подписать` на панели инструментов и перетащите документ на полотно. PDF получает подпись PAdES, любой другой файл получает XAdES или CAdES.",
              "Включите `Добавить метку времени`, чтобы время подписи можно было подтвердить и после истечения сертификата. Для этого нужен интернет.",
              "Для PDF можно включить `Показать штамп на странице` и разместить его щелчком или перетаскиванием.",
              "Нажмите красную кнопку `Подписать` справа внизу и введите PIN-код карты. PIN передаётся только карте. Semna сохраняет его, только если вы отметите `Запомнить PIN для этого токена`, и тогда только в Связке ключей Mac.",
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
        h: "Частые проблемы с IDPrime на Mac",
        blocks: [
          {
            t: "list",
            items: [
              "**Карта не появляется в Semna.** Сначала проверьте состояние на вкладке `Драйверы`. Если драйвер `Готов`, выньте карту из кардридера и вставьте снова, затем попробуйте подключить кардридер к другому порту USB. Все шаги в статье [токен не определяется на Mac](@troubleshooting/token-not-detected-mac).",
              "**Нет сертификатов.** Semna пишет `На этом токене нет сертификатов.` Причины и решения в статье [сертификат не найден](@troubleshooting/no-certificate-found).",
              "**PIN-код заблокирован.** После слишком многих неверных попыток используйте `Разблокировать PUK`. Если заблокирован и PUK-код, помочь может только STISC.",
              "**Драйвер в состоянии `Сбой`.** Переустановите SAC из официального источника. Если не помогло, нажмите `Скопировать отчёт` на вкладке `Драйверы` и создайте обращение на [GitHub](https://github.com/Byteet/semna/issues).",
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
        q: "Какой драйвер нужен карте IDPrime на Mac?",
        a: "SafeNet Authentication Client от Thales. Semna загружает из него библиотеку libeToken.dylib, которая обслуживает и карты IDPrime.",
      },
      {
        q: "Нужен ли кардридер?",
        a: "Да, карта IDPrime вставляется в кардридер, подключённый к Mac. Semna находит её за несколько секунд после того, как вы вставите карту.",
      },
      {
        q: "Почему Semna не загружает libIDPrimePKCS11.dylib автоматически?",
        a: "Потому что libeToken из SAC уже обслуживает карты IDPrime, так же их использует и MoldSign. Если вам нужна отдельная библиотека, добавьте её в настройках кнопкой `Добавить драйвер…`.",
      },
    ],
    howTo: true,
  },
  en: {
    slug: "idprime-mac",
    title: "Thales IDPrime card on Mac: driver and signing",
    metaTitle: "Thales IDPrime on Mac: driver and signing",
    description:
      "Thales IDPrime cards on a Mac, Intel or Apple Silicon: the driver inside SafeNet Authentication Client, where it installs, how to check it in Semna and how to sign.",
    lede:
      "On macOS, Thales IDPrime cards work through SafeNet Authentication Client, the same package used for SafeNet eToken. Semna ships no drivers, but it finds the libeToken library by itself and shows in Settings whether it is ready.",
    sections: [
      {
        id: "recognise",
        h: "How to recognise a Thales IDPrime card",
        blocks: [
          {
            t: "p",
            text: "IDPrime is a family of Thales smart cards (formerly Gemalto). A card is used in a USB card reader connected to the Mac. STISC's device list does not name IDPrime explicitly, so check what you have:",
          },
          {
            t: "list",
            items: [
              "The card and its packaging: look for the IDPrime, Thales or Gemalto brand.",
              "The papers you received when the certificate was issued, which name the device.",
              "The **System Information** app on your Mac (find it with Spotlight), USB section: it shows the card reader, not the card itself.",
              "In Semna, once the driver works, `Token details` in the token panel (the chip with your name in the toolbar) shows the card model, the reader and the driver in use.",
            ],
          },
          {
            t: "p",
            text: "If you have a SafeNet USB token rather than a card, read [SafeNet eToken on Mac](@devices/safenet-etoken). Semna does not support the electronic identity card.",
          },
        ],
      },
      {
        id: "driver",
        h: "The IDPrime driver for macOS: SafeNet Authentication Client",
        blocks: [
          {
            t: "p",
            text: "Semna signs through the manufacturer's PKCS#11 driver. On macOS, IDPrime support comes in SafeNet Authentication Client (SAC) from Thales: the libeToken library loads the IDPrime components from the same package. This is also how MoldSign uses these cards. Semna includes no drivers, so you install SAC yourself.",
          },
          { t: "driver", device: "idprime" },
          {
            t: "steps",
            items: [
              "Download SafeNet Authentication Client for macOS from the source shown above or from the [Drivers](@drivers) page.",
              "Open the downloaded file and follow the installer. macOS may ask for your account password.",
              "Connect the card reader and insert the card.",
              "Open Semna and check the driver status as described below.",
            ],
          },
          {
            t: "note",
            tone: "caution",
            text: "A driver runs inside Semna and sees the PIN you type. Install SAC only from the official source or the one STISC points to, never from an archive sent in a chat or found on a forum.",
          },
        ],
      },
      {
        id: "install-location",
        h: "Where the IDPrime driver installs",
        blocks: [
          {
            t: "p",
            text: "SAC puts the libeToken library in eToken.framework under /Library/Frameworks, with a link in /usr/local/lib. For IDPrime cards, Semna automatically looks for the same files as for the SafeNet eToken:",
          },
          {
            t: "list",
            items: [
              "`/usr/local/lib/libeTPkcs11.dylib`",
              "`/usr/local/lib/pkcs11/libeTPkcs11.dylib`",
              "`/Library/Frameworks/eToken.framework/Versions/Current/libeToken.dylib`",
              "`/Library/Frameworks/eToken.framework/Versions/A/libeToken.dylib`",
              "`/Applications/STISC/MoldSign/native_lib/libeToken.dylib`, if MoldSign is installed",
            ],
          },
          {
            t: "p",
            text: "The package may also contain a separate library, libIDPrimePKCS11.dylib. Semna does not load it automatically, because libeToken already covers IDPrime cards. If you need it, add it in Settings with `Add a driver…`.",
          },
          {
            t: "p",
            text: "A driver found automatically is loaded only if neither the file nor any folder above it can be changed by your user account, so no other program can slip in a fake driver that would see your PIN. On an administrator account /Applications is writable, so the copy inside MoldSign is not loaded by itself. If you trust it, pick that folder under `Driver folder` with the `Change` button.",
          },
        ],
      },
      {
        id: "check-in-semna",
        h: "Check the IDPrime driver in Semna",
        blocks: [
          {
            t: "steps",
            items: [
              "Open Semna's Settings: press ⌘, or choose `Tools`, then `Token drivers…` in the toolbar.",
              "Choose the `Drivers` tab.",
              "Find the SafeNet / Thales IDPrime row with the libeToken.dylib file and read the status on the right.",
            ],
          },
          {
            t: "list",
            items: [
              "`Ready`: the driver loaded. Next to it you see the PKCS#11 version and the number of slots, and below it the path inside eToken.framework.",
              "`Not found`: SAC is not installed, or was installed somewhere else. Install it and insert the card again.",
              "The note \"No Apple Silicon version\" on an Apple Silicon Mac: the file found is built for Intel processors only and loads only when Semna runs on an Intel Mac. Install a current version of SAC.",
              "`Failed`: the file exists but could not be used. The reason appears below the row.",
            ],
          },
          {
            t: "p",
            text: "If the row says `Not loaded from` followed by a path, your account can change that file, so Semna did not load it automatically. Choose its folder under `Driver folder` only if you know where it came from.",
          },
        ],
      },
      {
        id: "signing",
        h: "Sign documents with an IDPrime card on a Mac",
        blocks: [
          {
            t: "p",
            text: "Once the driver is `Ready` and the card is in the reader, Semna finds it within a few seconds and shows the holder's name in the token chip in the toolbar and the certificates in the token panel.",
          },
          {
            t: "steps",
            items: [
              "Choose `Sign` in the toolbar and drop the document on the cloth. A PDF gets a PAdES signature, any other file gets XAdES or CAdES.",
              "Tick `Add a trusted timestamp` so the signing time can still be proven after the certificate expires. This needs internet.",
              "For a PDF you can turn on `Show stamp on the page` and place it with a click or by dragging.",
              "Click the red `Sign` button at the bottom right and enter the card's PIN. The PIN goes only to the card. Semna keeps it only if you tick `Remember PIN for this token`, and then only in your Mac's Keychain.",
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
        h: "Common IDPrime problems on a Mac",
        blocks: [
          {
            t: "list",
            items: [
              "**The card does not appear in Semna.** First check the status under `Drivers`. If the driver is `Ready`, take the card out of the reader and insert it again, then try the reader in another USB port. All the steps are in [token not detected on Mac](@troubleshooting/token-not-detected-mac).",
              "**No certificates appear.** Semna shows `No certificates were found on this token.` Causes and fixes are in [no certificate found](@troubleshooting/no-certificate-found).",
              "**The PIN is locked.** After too many wrong attempts, use `Unblock with PUK`. If the PUK is locked too, only STISC can help.",
              "**The driver shows `Failed`.** Reinstall SAC from the official source. If that does not help, click `Copy report` under `Drivers` and open an issue on [GitHub](https://github.com/Byteet/semna/issues).",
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
        q: "Which driver does an IDPrime card use on a Mac?",
        a: "SafeNet Authentication Client from Thales. Semna loads its libeToken.dylib library, which also serves IDPrime cards.",
      },
      {
        q: "Do I need a card reader?",
        a: "Yes, an IDPrime card goes into a card reader connected to the Mac. Semna finds it within a few seconds after you insert the card.",
      },
      {
        q: "Why does Semna not load libIDPrimePKCS11.dylib automatically?",
        a: "Because libeToken from SAC already covers IDPrime cards, which is also how MoldSign uses them. If you need the separate library, add it in Settings with `Add a driver…`.",
      },
    ],
    howTo: true,
  },
};

export default article;
