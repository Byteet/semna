import type { ArticleSet } from "../../types";

const article: ArticleSet = {
  id: "safenet-etoken",
  updated: "2026-11-28",
  related: [
    "guides/install-mac",
    "troubleshooting/token-not-detected-mac",
    "troubleshooting/no-certificate-found",
    "devices/idprime",
    "devices/epass2003",
  ],
  ro: {
    slug: "safenet-etoken-mac",
    title: "Token SafeNet eToken pe Mac: driver și semnare",
    metaTitle: "SafeNet eToken pe Mac: driver și semnare",
    description:
      "Tokenul SafeNet eToken pe Mac, cu Intel sau Apple Silicon: SafeNet Authentication Client de la Thales, unde se instalează, cum îl verifici în Semna și cum semnezi.",
    lede:
      "Tokenul SafeNet eToken funcționează pe Mac prin SafeNet Authentication Client, driverul publicat de Thales. Semna nu include drivere, dar găsește singură biblioteca instalată și îți arată în Setări dacă este pregătită.",
    sections: [
      {
        id: "recunoaste",
        h: "Cum recunoști un token SafeNet eToken",
        blocks: [
          {
            t: "p",
            text: "SafeNet eToken este o familie de tokenuri USB, astăzi produse sub marca Thales (anterior Gemalto). Din familie fac parte modele precum SafeNet eToken 5110. Ca să afli ce model ai, verifică:",
          },
          {
            t: "list",
            items: [
              "Corpul tokenului și ambalajul: de obicei poartă marca SafeNet sau Thales.",
              "Actele primite la emiterea certificatului, unde este trecut dispozitivul.",
              "Aplicația **Informații sistem** de pe Mac (o găsești cu Spotlight), secțiunea USB: numele produsului și al producătorului vin chiar de la dispozitiv.",
              "În Semna, după ce driverul funcționează, secțiunea `Detaliile dispozitivului` din panoul tokenului (cipul cu numele tău din bara de instrumente) arată modelul, cititorul și driverul folosit.",
            ],
          },
          {
            t: "p",
            text: "Același driver servește și cardurile Thales IDPrime. Dacă ai un card, nu un token USB, citește pagina [IDPrime pe Mac](@devices/idprime).",
          },
        ],
      },
      {
        id: "driver",
        h: "Driverul SafeNet eToken pe macOS: SafeNet Authentication Client",
        blocks: [
          {
            t: "p",
            text: "Semna comunică cu tokenul prin driverul PKCS#11 al producătorului. Pentru SafeNet eToken, acesta vine în pachetul SafeNet Authentication Client (SAC) de la Thales, iar biblioteca folosită se numește libeToken. Thales declară suport pentru Apple Silicon în SAC. Semna nu include niciun driver, deci îl instalezi tu.",
          },
          { t: "driver", device: "safenet-etoken" },
          {
            t: "steps",
            items: [
              "Descarcă SafeNet Authentication Client pentru macOS din sursa indicată mai sus sau de pe pagina [Drivere](@drivers). Alege versiunea care menționează versiunea ta de macOS.",
              "Deschide fișierul descărcat și urmează pașii programului de instalare. macOS îți poate cere parola contului.",
              "Scoate tokenul din Mac și introdu-l din nou.",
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
        h: "Unde se instalează driverul libeToken",
        blocks: [
          {
            t: "p",
            text: "SafeNet Authentication Client pune biblioteca în eToken.framework, în /Library/Frameworks, și creează o legătură către ea în /usr/local/lib. Semna caută automat, în această ordine:",
          },
          {
            t: "list",
            items: [
              "`/usr/local/lib/libeTPkcs11.dylib`",
              "`/usr/local/lib/pkcs11/libeTPkcs11.dylib`",
              "`/Library/Frameworks/eToken.framework/Versions/Current/libeToken.dylib`",
              "`/Library/Frameworks/eToken.framework/Versions/A/libeToken.dylib`",
            ],
          },
          {
            t: "p",
            text: "Pentru că libeTPkcs11.dylib este doar o legătură, Semna urmează legătura și încarcă fișierul real o singură dată. În Setări vei vedea deci calea din eToken.framework. Dacă ai MoldSign instalat, Semna se uită la final și în dosarul lui de drivere:",
          },
          { t: "code", text: "/Applications/STISC/MoldSign/native_lib" },
          {
            t: "p",
            text: "Un driver găsit automat se încarcă doar dacă nici fișierul, nici dosarele de deasupra lui nu pot fi modificate de contul tău, ca alt program să nu poată strecura un driver fals care ar vedea PIN-ul. Pe un cont de administrator dosarul /Applications poate fi modificat, deci copia din MoldSign nu se încarcă singură. Dacă ai încredere în ea, o alegi la `Dosarul driverelor`, cu butonul `Schimbă`.",
          },
        ],
      },
      {
        id: "verificare-semna",
        h: "Verifică driverul SafeNet în Semna",
        blocks: [
          {
            t: "steps",
            items: [
              "Deschide Setările Semna: apasă ⌘, sau alege în bara de instrumente `Instrumente`, apoi `Driverele tokenului…`.",
              "Alege fila `Drivere`.",
              "Caută rândul SafeNet, cu fișierul libeToken.dylib, și citește starea din dreapta.",
            ],
          },
          {
            t: "list",
            items: [
              "`Pregătit`: driverul s-a încărcat. Lângă stare vezi versiunea PKCS#11 și numărul de sloturi, iar dedesubt calea, de exemplu `Instalat pe acest Mac:` urmat de calea din eToken.framework.",
              "`Negăsit`: SAC nu este instalat sau a fost instalat în alt loc. Instalează-l și reintrodu tokenul.",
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
        h: "Semnează documente cu SafeNet eToken pe Mac",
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
        h: "Probleme frecvente cu SafeNet eToken pe Mac",
        blocks: [
          {
            t: "list",
            items: [
              "**Tokenul nu apare în Semna.** Verifică întâi starea din `Drivere`. Dacă driverul este `Pregătit`, scoate tokenul, așteaptă câteva secunde și introdu-l din nou, direct în Mac. Toți pașii sunt în [tokenul nu este detectat pe Mac](@troubleshooting/token-not-detected-mac).",
              "**Nu apar certificate.** Semna afișează `Nu s-au găsit certificate pe acest token.` Cauzele și soluțiile sunt în [nu s-a găsit niciun certificat](@troubleshooting/no-certificate-found).",
              "**Codul PIN este blocat.** După prea multe încercări greșite folosești `Deblochează cu PUK`. Dacă și PUK-ul este blocat, doar STISC te mai poate ajuta cu acest token.",
              "**SAC a fost actualizat și driverul are starea `Eșuat`.** Reinstalează SAC din sursa oficială și repornește Semna. Dacă nu ajută, apasă `Copiază raportul` în `Drivere` și deschide o problemă pe [GitHub](https://github.com/Byteet/semna/issues).",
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
        q: "Ce driver folosește SafeNet eToken pe Mac?",
        a: "SafeNet Authentication Client de la Thales. Semna încarcă din el biblioteca libeToken.dylib, pe care o găsește singură după instalare.",
      },
      {
        q: "Am nevoie de MoldSign ca să folosesc tokenul în Semna?",
        a: "Nu. Îți trebuie doar SafeNet Authentication Client instalat. Dacă MoldSign este deja pe Mac, Semna poate folosi și driverul din dosarul lui.",
      },
      {
        q: "Merge SafeNet Authentication Client pe Apple Silicon?",
        a: "Thales declară suport pentru Apple Silicon, iar copia livrată cu MoldSign conține varianta pentru Apple Silicon. Starea `Pregătit` din Semna înseamnă că driverul rulează nativ pe Mac-ul tău.",
      },
    ],
    howTo: true,
  },
  ru: {
    slug: "safenet-etoken-mac",
    title: "Токен SafeNet eToken на Mac: драйвер и подпись",
    metaTitle: "SafeNet eToken на Mac: драйвер и подпись",
    description:
      "Токен SafeNet eToken на Mac с Intel или Apple Silicon: SafeNet Authentication Client от Thales, куда он устанавливается, как проверить его в Semna и как подписывать.",
    lede:
      "Токен SafeNet eToken работает на Mac через SafeNet Authentication Client, драйвер от Thales. Semna не содержит драйверов, но сама находит установленную библиотеку и показывает в настройках, готова ли она.",
    sections: [
      {
        id: "kak-uznat",
        h: "Как узнать токен SafeNet eToken",
        blocks: [
          {
            t: "p",
            text: "SafeNet eToken это семейство USB-токенов, которые сейчас выпускаются под маркой Thales (раньше Gemalto). В него входят, например, модели SafeNet eToken 5110. Чтобы узнать свою модель, проверьте:",
          },
          {
            t: "list",
            items: [
              "Корпус токена и упаковку: обычно на них есть марка SafeNet или Thales.",
              "Документы, полученные при выпуске сертификата, где указано устройство.",
              "Приложение **Информация о системе** на Mac (найдите его через Spotlight), раздел USB: название продукта и производителя сообщает само устройство.",
              "В Semna, когда драйвер работает, раздел `Сведения о токене` в панели токена (кнопка с вашим именем на панели инструментов) показывает модель, считыватель и используемый драйвер.",
            ],
          },
          {
            t: "p",
            text: "Этот же драйвер обслуживает карты Thales IDPrime. Если у вас карта, а не USB-токен, прочитайте страницу [IDPrime на Mac](@devices/idprime).",
          },
        ],
      },
      {
        id: "drajver",
        h: "Драйвер SafeNet eToken для macOS: SafeNet Authentication Client",
        blocks: [
          {
            t: "p",
            text: "Semna работает с токеном через драйвер PKCS#11 от производителя. Для SafeNet eToken он входит в пакет SafeNet Authentication Client (SAC) от Thales, а сама библиотека называется libeToken. Thales заявляет поддержку Apple Silicon в SAC. Драйверов в Semna нет, поэтому вы устанавливаете его сами.",
          },
          { t: "driver", device: "safenet-etoken" },
          {
            t: "steps",
            items: [
              "Скачайте SafeNet Authentication Client для macOS из источника, указанного выше, или со страницы [Драйверы](@drivers). Выбирайте версию, в описании которой есть ваша версия macOS.",
              "Откройте скачанный файл и пройдите шаги установщика. macOS может запросить пароль учётной записи.",
              "Извлеките токен и вставьте его снова.",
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
        h: "Куда устанавливается драйвер libeToken",
        blocks: [
          {
            t: "p",
            text: "SafeNet Authentication Client кладёт библиотеку в eToken.framework в папке /Library/Frameworks и создаёт ссылку на неё в /usr/local/lib. Semna автоматически проверяет по порядку:",
          },
          {
            t: "list",
            items: [
              "`/usr/local/lib/libeTPkcs11.dylib`",
              "`/usr/local/lib/pkcs11/libeTPkcs11.dylib`",
              "`/Library/Frameworks/eToken.framework/Versions/Current/libeToken.dylib`",
              "`/Library/Frameworks/eToken.framework/Versions/A/libeToken.dylib`",
            ],
          },
          {
            t: "p",
            text: "Так как libeTPkcs11.dylib всего лишь ссылка, Semna переходит по ней и загружает настоящий файл один раз. Поэтому в настройках вы увидите путь внутри eToken.framework. Если на Mac установлен MoldSign, в последнюю очередь Semna заглядывает и в его папку драйверов:",
          },
          { t: "code", text: "/Applications/STISC/MoldSign/native_lib" },
          {
            t: "p",
            text: "Найденный автоматически драйвер загружается, только если ни файл, ни папки над ним не может изменить ваша учётная запись, чтобы другая программа не подложила поддельный драйвер, который увидит PIN-код. У администратора папка /Applications доступна для записи, поэтому копия из MoldSign сама не загрузится. Если вы ей доверяете, выберите её в поле `Папка драйверов` кнопкой `Изменить`.",
          },
        ],
      },
      {
        id: "proverka-v-semna",
        h: "Проверка драйвера SafeNet в Semna",
        blocks: [
          {
            t: "steps",
            items: [
              "Откройте настройки Semna: нажмите ⌘, или выберите на панели инструментов `Инструменты`, затем `Драйверы токена…`.",
              "Перейдите на вкладку `Драйверы`.",
              "Найдите строку SafeNet с файлом libeToken.dylib и посмотрите состояние справа.",
            ],
          },
          {
            t: "list",
            items: [
              "`Готов`: драйвер загружен. Рядом указаны версия PKCS#11 и число слотов, ниже путь, например `Установлен на этом Mac:` и путь внутри eToken.framework.",
              "`Не найден`: SAC не установлен или установлен в другое место. Установите его и вставьте токен заново.",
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
        h: "Подпись документов токеном SafeNet eToken на Mac",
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
        h: "Частые проблемы с SafeNet eToken на Mac",
        blocks: [
          {
            t: "list",
            items: [
              "**Токен не появляется в Semna.** Сначала проверьте состояние на вкладке `Драйверы`. Если драйвер `Готов`, извлеките токен, подождите несколько секунд и вставьте его снова, прямо в Mac. Все шаги в статье [токен не определяется на Mac](@troubleshooting/token-not-detected-mac).",
              "**Нет сертификатов.** Semna пишет `На этом токене нет сертификатов.` Причины и решения в статье [сертификат не найден](@troubleshooting/no-certificate-found).",
              "**PIN-код заблокирован.** После слишком многих неверных попыток используйте `Разблокировать PUK`. Если заблокирован и PUK-код, с этим токеном может помочь только STISC.",
              "**После обновления SAC драйвер в состоянии `Сбой`.** Переустановите SAC из официального источника и перезапустите Semna. Если не помогло, нажмите `Скопировать отчёт` на вкладке `Драйверы` и создайте обращение на [GitHub](https://github.com/Byteet/semna/issues).",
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
        q: "Какой драйвер нужен SafeNet eToken на Mac?",
        a: "SafeNet Authentication Client от Thales. Semna загружает из него библиотеку libeToken.dylib и находит её сама после установки.",
      },
      {
        q: "Нужен ли MoldSign, чтобы работать с токеном в Semna?",
        a: "Нет. Достаточно установленного SafeNet Authentication Client. Если MoldSign уже стоит на Mac, Semna может использовать и драйвер из его папки.",
      },
      {
        q: "Работает ли SafeNet Authentication Client на Apple Silicon?",
        a: "Thales заявляет поддержку Apple Silicon, а копия, которая поставляется с MoldSign, содержит вариант для Apple Silicon. Состояние `Готов` в Semna означает, что драйвер работает на вашем Mac нативно.",
      },
    ],
    howTo: true,
  },
  en: {
    slug: "safenet-etoken-mac",
    title: "SafeNet eToken on Mac: driver and signing",
    metaTitle: "SafeNet eToken on Mac: driver and signing",
    description:
      "Using a SafeNet eToken on a Mac, Intel or Apple Silicon: Thales SafeNet Authentication Client, where it installs, how to check it in Semna and how to sign documents.",
    lede:
      "A SafeNet eToken works on a Mac through SafeNet Authentication Client, the driver published by Thales. Semna ships no drivers, but it finds the installed library by itself and shows in Settings whether it is ready.",
    sections: [
      {
        id: "recognise",
        h: "How to recognise a SafeNet eToken",
        blocks: [
          {
            t: "p",
            text: "SafeNet eToken is a family of USB tokens now sold under the Thales brand (formerly Gemalto). It includes models such as the SafeNet eToken 5110. To find out which one you have, check:",
          },
          {
            t: "list",
            items: [
              "The token body and its packaging: they usually carry the SafeNet or Thales brand.",
              "The papers you received when the certificate was issued, which name the device.",
              "The **System Information** app on your Mac (find it with Spotlight), USB section: the product and manufacturer names there come from the device itself.",
              "In Semna, once the driver works, `Token details` in the token panel (the chip with your name in the toolbar) shows the model, the reader and the driver in use.",
            ],
          },
          {
            t: "p",
            text: "The same driver also serves Thales IDPrime cards. If you have a card rather than a USB token, read [IDPrime on Mac](@devices/idprime).",
          },
        ],
      },
      {
        id: "driver",
        h: "The SafeNet eToken driver for macOS: SafeNet Authentication Client",
        blocks: [
          {
            t: "p",
            text: "Semna talks to the token through the manufacturer's PKCS#11 driver. For the SafeNet eToken it comes in the SafeNet Authentication Client (SAC) package from Thales, and the library is called libeToken. Thales states Apple Silicon support for SAC. Semna includes no drivers, so you install it yourself.",
          },
          { t: "driver", device: "safenet-etoken" },
          {
            t: "steps",
            items: [
              "Download SafeNet Authentication Client for macOS from the source shown above or from the [Drivers](@drivers) page. Pick the version that mentions your macOS version.",
              "Open the downloaded file and follow the installer. macOS may ask for your account password.",
              "Unplug the token and plug it in again.",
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
        h: "Where the libeToken driver installs",
        blocks: [
          {
            t: "p",
            text: "SafeNet Authentication Client puts the library in eToken.framework under /Library/Frameworks and creates a link to it in /usr/local/lib. Semna automatically looks for these, in order:",
          },
          {
            t: "list",
            items: [
              "`/usr/local/lib/libeTPkcs11.dylib`",
              "`/usr/local/lib/pkcs11/libeTPkcs11.dylib`",
              "`/Library/Frameworks/eToken.framework/Versions/Current/libeToken.dylib`",
              "`/Library/Frameworks/eToken.framework/Versions/A/libeToken.dylib`",
            ],
          },
          {
            t: "p",
            text: "Because libeTPkcs11.dylib is only a link, Semna follows it and loads the real file once. Settings therefore shows the path inside eToken.framework. If MoldSign is installed, Semna finally also looks in its driver folder:",
          },
          { t: "code", text: "/Applications/STISC/MoldSign/native_lib" },
          {
            t: "p",
            text: "A driver found automatically is loaded only if neither the file nor any folder above it can be changed by your user account, so no other program can slip in a fake driver that would see your PIN. On an administrator account /Applications is writable, so the copy inside MoldSign is not loaded by itself. If you trust it, pick that folder under `Driver folder` with the `Change` button.",
          },
        ],
      },
      {
        id: "check-in-semna",
        h: "Check the SafeNet driver in Semna",
        blocks: [
          {
            t: "steps",
            items: [
              "Open Semna's Settings: press ⌘, or choose `Tools`, then `Token drivers…` in the toolbar.",
              "Choose the `Drivers` tab.",
              "Find the SafeNet row with the libeToken.dylib file and read the status on the right.",
            ],
          },
          {
            t: "list",
            items: [
              "`Ready`: the driver loaded. Next to it you see the PKCS#11 version and the number of slots, and below it the path, for example `Installed on this Mac:` followed by the path inside eToken.framework.",
              "`Not found`: SAC is not installed, or was installed somewhere else. Install it and plug the token in again.",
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
        h: "Sign documents with a SafeNet eToken on a Mac",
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
        h: "Common SafeNet eToken problems on a Mac",
        blocks: [
          {
            t: "list",
            items: [
              "**The token does not appear in Semna.** First check the status under `Drivers`. If the driver is `Ready`, unplug the token, wait a few seconds and plug it straight into the Mac again. All the steps are in [token not detected on Mac](@troubleshooting/token-not-detected-mac).",
              "**No certificates appear.** Semna shows `No certificates were found on this token.` Causes and fixes are in [no certificate found](@troubleshooting/no-certificate-found).",
              "**The PIN is locked.** After too many wrong attempts, use `Unblock with PUK`. If the PUK is locked too, only STISC can help with this token.",
              "**After a SAC update the driver shows `Failed`.** Reinstall SAC from the official source and restart Semna. If that does not help, click `Copy report` under `Drivers` and open an issue on [GitHub](https://github.com/Byteet/semna/issues).",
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
        q: "Which driver does a SafeNet eToken use on a Mac?",
        a: "SafeNet Authentication Client from Thales. Semna loads its libeToken.dylib library and finds it by itself after installation.",
      },
      {
        q: "Do I need MoldSign to use the token in Semna?",
        a: "No. You only need SafeNet Authentication Client installed. If MoldSign is already on the Mac, Semna can also use the driver in its folder.",
      },
      {
        q: "Does SafeNet Authentication Client work on Apple Silicon?",
        a: "Thales states Apple Silicon support, and the copy shipped with MoldSign includes an Apple Silicon build. The `Ready` status in Semna means the driver runs natively on your Mac.",
      },
    ],
    howTo: true,
  },
};

export default article;
