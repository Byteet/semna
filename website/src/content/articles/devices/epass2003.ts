import type { ArticleSet } from "../../types";

const article: ArticleSet = {
  id: "epass2003",
  updated: "2026-11-28",
  related: [
    "guides/install-mac",
    "troubleshooting/token-not-detected-mac",
    "troubleshooting/no-certificate-found",
    "devices/safenet-etoken",
    "devices/bit4id",
  ],
  ro: {
    slug: "epass2003-mac",
    title: "Token ePass2003 pe Mac: driver și semnare",
    metaTitle: "ePass2003 pe Mac: driver și semnare",
    description:
      "Tokenul Feitian ePass2003 pe Mac, cu Intel sau Apple Silicon: ce driver instalezi, unde ajunge libcastle, cum îl verifici în Semna și cum semnezi documente.",
    lede:
      "Ca să folosești tokenul Feitian ePass2003 în Semna, ai nevoie de driverul producătorului, biblioteca libcastle. Semna nu include drivere, dar îl caută singură și îți arată în Setări dacă este pregătit.",
    sections: [
      {
        id: "recunoaste",
        h: "Cum recunoști tokenul ePass2003",
        blocks: [
          {
            t: "p",
            text: "ePass2003 este un token USB produs de Feitian. Este unul dintre dispozitivele pentru care pagina de drivere a STISC oferă un program de instalare pentru macOS. Ca să fii sigur că ai acest model, verifică:",
          },
          {
            t: "list",
            items: [
              "Corpul tokenului și ambalajul: caută numele modelului sau al producătorului.",
              "Actele primite la emiterea certificatului, unde este trecut de obicei dispozitivul.",
              "Aplicația **Informații sistem** de pe Mac (o găsești cu Spotlight), secțiunea USB: numele produsului și al producătorului vin chiar de la dispozitiv.",
              "În Semna, după ce driverul funcționează, secțiunea `Detaliile dispozitivului` din panoul tokenului (cipul cu numele tău din bara de instrumente) arată modelul, cititorul și driverul folosit.",
            ],
          },
          {
            t: "p",
            text: "Dacă tokenul tău se dovedește a fi alt model, vezi lista completă pe pagina [dispozitive](@devices).",
          },
        ],
      },
      {
        id: "driver",
        h: "Driverul pentru ePass2003 pe macOS: libcastle",
        blocks: [
          {
            t: "p",
            text: "Semna comunică cu tokenul prin driverul PKCS#11 făcut de producător. Pentru ePass2003, acesta este biblioteca libcastle din pachetul Feitian pentru macOS, al cărui program de instalare se numește EnterSafe Castle. Semna nu include niciun driver, deci îl instalezi tu din sursa oficială.",
          },
          { t: "driver", device: "epass2003" },
          {
            t: "steps",
            items: [
              "Descarcă programul de instalare pentru macOS din sursa indicată mai sus sau de pe pagina [Drivere](@drivers).",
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
        h: "Unde se instalează driverul libcastle",
        blocks: [
          {
            t: "p",
            text: "Semna caută automat biblioteca libcastle în /usr/local/lib, sub mai multe nume, pentru că numele diferă între versiunile driverului. Calea exactă folosită de programul tău de instalare nu este confirmată de o sursă publică, deci verifică pe pagina oficială a producătorului. Semna încearcă, în această ordine:",
          },
          {
            t: "list",
            items: [
              "`/usr/local/lib/libcastle.1.0.0.dylib`",
              "`/usr/local/lib/libcastle_v2.1.0.0.dylib`",
              "`/usr/local/lib/libcastle.dylib`",
            ],
          },
          {
            t: "p",
            text: "Dacă ai MoldSign instalat, Semna se uită la final și în dosarul în care MoldSign își ține driverele:",
          },
          { t: "code", text: "/Applications/STISC/MoldSign/native_lib" },
          {
            t: "p",
            text: "Un driver găsit automat se încarcă doar dacă nici fișierul, nici dosarele de deasupra lui nu pot fi modificate de contul tău. Așa, alt program nu poate strecura un driver fals care ar vedea PIN-ul. Pe un cont de administrator dosarul /Applications poate fi modificat, deci copia din MoldSign nu se încarcă singură. Dacă ai încredere în ea, o alegi tu la `Dosarul driverelor`, cu butonul `Schimbă`.",
          },
        ],
      },
      {
        id: "verificare-semna",
        h: "Verifică driverul ePass2003 în Semna",
        blocks: [
          {
            t: "steps",
            items: [
              "Deschide Setările Semna: apasă ⌘, sau alege în bara de instrumente `Instrumente`, apoi `Driverele tokenului…`.",
              "Alege fila `Drivere`.",
              "Caută rândul Feitian ePass2003, cu fișierul libcastle, și citește starea din dreapta.",
            ],
          },
          {
            t: "list",
            items: [
              "`Pregătit`: driverul s-a încărcat. Lângă stare vezi versiunea PKCS#11 și numărul de sloturi, iar dedesubt calea, de exemplu `Instalat pe acest Mac: /usr/local/lib/libcastle.1.0.0.dylib`.",
              "`Negăsit`: fișierul nu există în niciuna din căile de mai sus. Instalează driverul și reintrodu tokenul.",
              "Nota „Fără versiune pentru Apple Silicon”, pe un Mac cu Apple Silicon: fișierul găsit este făcut doar pentru procesoare Intel și se încarcă doar când Semna rulează pe un Mac cu Intel. Instalează versiunea actuală a driverului din sursa oficială.",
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
        h: "Semnează documente cu ePass2003 pe Mac",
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
        h: "Probleme frecvente cu ePass2003 pe Mac",
        blocks: [
          {
            t: "list",
            items: [
              "**Tokenul nu apare în Semna.** Verifică întâi starea din `Drivere`. Dacă driverul este `Pregătit`, scoate tokenul, așteaptă câteva secunde și introdu-l din nou, direct în Mac. Toți pașii sunt în [tokenul nu este detectat pe Mac](@troubleshooting/token-not-detected-mac).",
              "**Nu apar certificate.** Semna afișează `Nu s-au găsit certificate pe acest token.` Cauzele și soluțiile sunt în [nu s-a găsit niciun certificat](@troubleshooting/no-certificate-found).",
              "**Codul PIN este blocat.** După prea multe încercări greșite folosești `Deblochează cu PUK`. Dacă și PUK-ul este blocat, doar STISC te mai poate ajuta cu acest token.",
              "**Driverul are starea `Eșuat`.** Reinstalează driverul din sursa oficială. Dacă nu ajută, apasă `Copiază raportul` în `Drivere` și deschide o problemă pe [GitHub](https://github.com/Byteet/semna/issues).",
            ],
          },
          {
            t: "p",
            text: "Pe site-uri, lipsa driverului sau a tokenului apare des sub forma mesajului de mai jos. Pe Mac, verifică mai întâi driverul în Semna.",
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
        q: "Am nevoie de MoldSign ca să folosesc ePass2003 în Semna?",
        a: "Nu. Îți trebuie doar driverul Feitian instalat. Dacă MoldSign este deja pe Mac, Semna poate folosi și driverul din dosarul lui.",
      },
      {
        q: "Driverul ePass2003 are versiune pentru Apple Silicon?",
        a: "Nu am putut confirma asta dintr-o sursă oficială, deci verifică pe pagina oficială a producătorului. Pe Mac-ul tău, Semna îți arată răspunsul la `Drivere`: `Pregătit` înseamnă că driverul rulează nativ, iar nota „Fără versiune pentru Apple Silicon” că este doar pentru Intel.",
      },
      {
        q: "Merge pe un Mac cu procesor Intel?",
        a: "Da. Semna rulează pe macOS 15 sau mai nou, pe Mac-uri cu Intel și cu Apple Silicon. Starea `Pregătit` la `Drivere` îți confirmă că driverul tokenului se încarcă pe Mac-ul tău.",
      },
    ],
    howTo: true,
  },
  ru: {
    slug: "epass2003-mac",
    title: "Токен ePass2003 на Mac: драйвер и подпись",
    metaTitle: "ePass2003 на Mac: драйвер и подпись",
    description:
      "Токен Feitian ePass2003 на Mac с Intel или Apple Silicon: какой драйвер установить, куда ставится libcastle, как проверить его в Semna и как подписывать документы.",
    lede:
      "Чтобы работать с токеном Feitian ePass2003 в Semna, нужен драйвер производителя, библиотека libcastle. Semna не содержит драйверов, но находит установленный сама и показывает в настройках, готов ли он.",
    sections: [
      {
        id: "kak-uznat",
        h: "Как узнать токен ePass2003",
        blocks: [
          {
            t: "p",
            text: "ePass2003 это USB-токен производства Feitian. Для него на странице драйверов STISC есть установщик для macOS. Чтобы убедиться, что у вас именно эта модель, проверьте:",
          },
          {
            t: "list",
            items: [
              "Корпус токена и упаковку: ищите название модели или производителя.",
              "Документы, полученные при выпуске сертификата, где обычно указано устройство.",
              "Приложение **Информация о системе** на Mac (найдите его через Spotlight), раздел USB: название продукта и производителя сообщает само устройство.",
              "В Semna, когда драйвер работает, раздел `Сведения о токене` в панели токена (кнопка с вашим именем на панели инструментов) показывает модель, считыватель и используемый драйвер.",
            ],
          },
          {
            t: "p",
            text: "Если у вас другая модель, посмотрите полный список на странице [устройства](@devices).",
          },
        ],
      },
      {
        id: "drajver",
        h: "Драйвер ePass2003 для macOS: libcastle",
        blocks: [
          {
            t: "p",
            text: "Semna работает с токеном через драйвер PKCS#11 от производителя. Для ePass2003 это библиотека libcastle из пакета Feitian для macOS, установщик которого называется EnterSafe Castle. Драйверов в Semna нет, поэтому вы устанавливаете его сами из официального источника.",
          },
          { t: "driver", device: "epass2003" },
          {
            t: "steps",
            items: [
              "Скачайте установщик для macOS из источника, указанного выше, или со страницы [Драйверы](@drivers).",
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
        h: "Куда устанавливается драйвер libcastle",
        blocks: [
          {
            t: "p",
            text: "Semna автоматически ищет библиотеку libcastle в /usr/local/lib под несколькими именами, потому что имя меняется от версии к версии. Точный путь, который использует ваш установщик, публичным источником не подтверждён, поэтому проверьте на официальной странице производителя. Semna проверяет по порядку:",
          },
          {
            t: "list",
            items: [
              "`/usr/local/lib/libcastle.1.0.0.dylib`",
              "`/usr/local/lib/libcastle_v2.1.0.0.dylib`",
              "`/usr/local/lib/libcastle.dylib`",
            ],
          },
          {
            t: "p",
            text: "Если на Mac установлен MoldSign, в последнюю очередь Semna заглядывает и в папку, где MoldSign хранит драйверы:",
          },
          { t: "code", text: "/Applications/STISC/MoldSign/native_lib" },
          {
            t: "p",
            text: "Найденный автоматически драйвер загружается, только если ни сам файл, ни папки над ним не может изменить ваша учётная запись. Так другая программа не сможет подложить поддельный драйвер, который увидит PIN-код. У администратора папка /Applications доступна для записи, поэтому копия из MoldSign сама не загрузится. Если вы ей доверяете, выберите её в поле `Папка драйверов` кнопкой `Изменить`.",
          },
        ],
      },
      {
        id: "proverka-v-semna",
        h: "Проверка драйвера ePass2003 в Semna",
        blocks: [
          {
            t: "steps",
            items: [
              "Откройте настройки Semna: нажмите ⌘, или выберите на панели инструментов `Инструменты`, затем `Драйверы токена…`.",
              "Перейдите на вкладку `Драйверы`.",
              "Найдите строку Feitian ePass2003 с файлом libcastle и посмотрите состояние справа.",
            ],
          },
          {
            t: "list",
            items: [
              "`Готов`: драйвер загружен. Рядом указаны версия PKCS#11 и число слотов, ниже путь, например `Установлен на этом Mac: /usr/local/lib/libcastle.1.0.0.dylib`.",
              "`Не найден`: файла нет ни по одному из путей выше. Установите драйвер и вставьте токен заново.",
              "Пометка `Нет версии для Apple Silicon` на Mac с Apple Silicon: найденный файл собран только для процессоров Intel и загружается, только когда Semna запущена на Mac с Intel. Установите актуальную версию драйвера из официального источника.",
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
        h: "Подпись документов токеном ePass2003 на Mac",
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
        h: "Частые проблемы с ePass2003 на Mac",
        blocks: [
          {
            t: "list",
            items: [
              "**Токен не появляется в Semna.** Сначала проверьте состояние на вкладке `Драйверы`. Если драйвер `Готов`, извлеките токен, подождите несколько секунд и вставьте его снова, прямо в Mac. Все шаги в статье [токен не определяется на Mac](@troubleshooting/token-not-detected-mac).",
              "**Нет сертификатов.** Semna пишет `На этом токене нет сертификатов.` Причины и решения в статье [сертификат не найден](@troubleshooting/no-certificate-found).",
              "**PIN-код заблокирован.** После слишком многих неверных попыток используйте `Разблокировать PUK`. Если заблокирован и PUK-код, с этим токеном может помочь только STISC.",
              "**Драйвер в состоянии `Сбой`.** Переустановите драйвер из официального источника. Если не помогло, нажмите `Скопировать отчёт` на вкладке `Драйверы` и создайте обращение на [GitHub](https://github.com/Byteet/semna/issues).",
            ],
          },
          {
            t: "p",
            text: "На сайтах отсутствие драйвера или токена часто выглядит как сообщение ниже. На Mac сначала проверьте драйвер в Semna.",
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
        q: "Нужен ли MoldSign, чтобы работать с ePass2003 в Semna?",
        a: "Нет. Достаточно установленного драйвера Feitian. Если MoldSign уже стоит на Mac, Semna может использовать и драйвер из его папки.",
      },
      {
        q: "Есть ли у драйвера ePass2003 версия для Apple Silicon?",
        a: "Официальным источником это не подтверждено, поэтому проверьте на официальной странице производителя. На вашем Mac ответ показывает Semna на вкладке `Драйверы`: `Готов` означает, что драйвер работает нативно, а пометка `Нет версии для Apple Silicon`, что он только для Intel.",
      },
      {
        q: "Будет ли это работать на Mac с процессором Intel?",
        a: "Да. Semna работает на macOS 15 и новее, на Mac с Intel и с Apple Silicon. Состояние `Готов` во вкладке `Драйверы` подтверждает, что драйвер токена загружается на вашем Mac.",
      },
    ],
    howTo: true,
  },
  en: {
    slug: "epass2003-mac",
    title: "ePass2003 token on Mac: driver and signing",
    metaTitle: "ePass2003 on Mac: driver and signing",
    description:
      "Using the Feitian ePass2003 token on a Mac, Intel or Apple Silicon: which driver to install, where libcastle goes, how to check it in Semna and how to sign documents.",
    lede:
      "To use a Feitian ePass2003 token in Semna you need the manufacturer's driver, the libcastle library. Semna ships no drivers, but it finds an installed one by itself and shows in Settings whether it is ready.",
    sections: [
      {
        id: "recognise",
        h: "How to recognise an ePass2003 token",
        blocks: [
          {
            t: "p",
            text: "The ePass2003 is a USB token made by Feitian. STISC's driver page offers a macOS installer for it. To make sure this is the model you have, check:",
          },
          {
            t: "list",
            items: [
              "The token body and its packaging: look for the model or manufacturer name.",
              "The papers you received when the certificate was issued, which usually name the device.",
              "The **System Information** app on your Mac (find it with Spotlight), USB section: the product and manufacturer names there come from the device itself.",
              "In Semna, once the driver works, `Token details` in the token panel (the chip with your name in the toolbar) shows the model, the reader and the driver in use.",
            ],
          },
          {
            t: "p",
            text: "If your token turns out to be a different model, see the full list on the [devices](@devices) page.",
          },
        ],
      },
      {
        id: "driver",
        h: "The ePass2003 driver for macOS: libcastle",
        blocks: [
          {
            t: "p",
            text: "Semna talks to the token through the manufacturer's PKCS#11 driver. For the ePass2003 this is the libcastle library from Feitian's macOS package, whose installer is called EnterSafe Castle. Semna includes no drivers, so you install it yourself from the official source.",
          },
          { t: "driver", device: "epass2003" },
          {
            t: "steps",
            items: [
              "Download the macOS installer from the source shown above or from the [Drivers](@drivers) page.",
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
        h: "Where the libcastle driver installs",
        blocks: [
          {
            t: "p",
            text: "Semna automatically looks for the libcastle library in /usr/local/lib under several names, because the name varies between driver versions. The exact path your installer uses is not confirmed by a public source, so check the manufacturer's official page. Semna tries these, in order:",
          },
          {
            t: "list",
            items: [
              "`/usr/local/lib/libcastle.1.0.0.dylib`",
              "`/usr/local/lib/libcastle_v2.1.0.0.dylib`",
              "`/usr/local/lib/libcastle.dylib`",
            ],
          },
          {
            t: "p",
            text: "If MoldSign is installed, Semna finally also looks in the folder where MoldSign keeps its drivers:",
          },
          { t: "code", text: "/Applications/STISC/MoldSign/native_lib" },
          {
            t: "p",
            text: "A driver found automatically is loaded only if neither the file nor any folder above it can be changed by your user account. That way no other program can slip in a fake driver that would see your PIN. On an administrator account /Applications is writable, so the copy inside MoldSign is not loaded by itself. If you trust it, pick that folder under `Driver folder` with the `Change` button.",
          },
        ],
      },
      {
        id: "check-in-semna",
        h: "Check the ePass2003 driver in Semna",
        blocks: [
          {
            t: "steps",
            items: [
              "Open Semna's Settings: press ⌘, or choose `Tools`, then `Token drivers…` in the toolbar.",
              "Choose the `Drivers` tab.",
              "Find the Feitian ePass2003 row with the libcastle file and read the status on the right.",
            ],
          },
          {
            t: "list",
            items: [
              "`Ready`: the driver loaded. Next to it you see the PKCS#11 version and the number of slots, and below it the path, for example `Installed on this Mac: /usr/local/lib/libcastle.1.0.0.dylib`.",
              "`Not found`: the file is in none of the paths above. Install the driver and plug the token in again.",
              "The note \"No Apple Silicon version\" on an Apple Silicon Mac: the file found is built for Intel processors only and loads only when Semna runs on an Intel Mac. Install the current driver from the official source.",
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
        h: "Sign documents with an ePass2003 on a Mac",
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
        h: "Common ePass2003 problems on a Mac",
        blocks: [
          {
            t: "list",
            items: [
              "**The token does not appear in Semna.** First check the status under `Drivers`. If the driver is `Ready`, unplug the token, wait a few seconds and plug it straight into the Mac again. All the steps are in [token not detected on Mac](@troubleshooting/token-not-detected-mac).",
              "**No certificates appear.** Semna shows `No certificates were found on this token.` Causes and fixes are in [no certificate found](@troubleshooting/no-certificate-found).",
              "**The PIN is locked.** After too many wrong attempts, use `Unblock with PUK`. If the PUK is locked too, only STISC can help with this token.",
              "**The driver shows `Failed`.** Reinstall the driver from the official source. If that does not help, click `Copy report` under `Drivers` and open an issue on [GitHub](https://github.com/Byteet/semna/issues).",
            ],
          },
          {
            t: "p",
            text: "On websites, a missing driver or token often shows up as the message below. On a Mac, check the driver in Semna first.",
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
        q: "Do I need MoldSign to use an ePass2003 in Semna?",
        a: "No. You only need Feitian's driver installed. If MoldSign is already on the Mac, Semna can also use the driver in its folder.",
      },
      {
        q: "Does the ePass2003 driver have an Apple Silicon version?",
        a: "We could not confirm this from an official source, so check the manufacturer's official page. On your Mac, Semna shows the answer under `Drivers`: `Ready` means the driver runs natively, and the note \"No Apple Silicon version\" means it is Intel only.",
      },
      {
        q: "Does it work on an Intel Mac?",
        a: "Yes. Semna runs on macOS 15 or later, on Intel and Apple Silicon Macs. The `Ready` status under `Drivers` confirms that the token's driver loads on your Mac.",
      },
    ],
    howTo: true,
  },
};

export default article;
