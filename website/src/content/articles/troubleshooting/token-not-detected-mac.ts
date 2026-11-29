import type { ArticleSet } from "../../types";

const article: ArticleSet = {
  id: "token-not-detected-mac",
  updated: "2026-11-28",
  related: [
    "troubleshooting/no-certificate-found",
    "guides/install-mac",
    "devices/epass2003",
    "devices/safenet-etoken",
    "devices/cryptomate64",
    "devices/bit4id",
    "devices/idprime",
  ],
  ro: {
    slug: "token-nedetectat-mac",
    title: "Tokenul USB nu e detectat pe Mac: ce verifici",
    metaTitle: "Token USB nedetectat pe Mac: adaptor, driver, Apple Silicon",
    description:
      "Tokenul USB nu apare pe Mac? Verifică adaptorul USB-C sau hub-ul, driverul pentru modelul tău, versiunea pentru Apple Silicon și raportul de drivere din Semna.",
    lede:
      "Un token nedetectat pe Mac are aproape mereu una din trei cauze: legătura USB, driverul care lipsește sau nu e pentru modelul tău, ori un driver fără versiune pentru Apple Silicon. Le verifici în această ordine.",
    sections: [
      {
        id: "adaptor-usb-c",
        h: "Token USB pe Mac: adaptoare USB-C și hub-uri",
        blocks: [
          {
            t: "p",
            text: "Majoritatea tokenurilor au mufă USB-A, iar Mac-urile noi au doar USB-C, deci între ele stă un adaptor, un hub sau o stație de andocare. Fiecare dintre ele poate fi motivul pentru care tokenul nu apare.",
          },
          {
            t: "steps",
            items: [
              "Conectează tokenul printr-un adaptor simplu USB-C la USB-A, direct în Mac, fără hub sau stație de andocare.",
              "Încearcă alt port al Mac-ului și, dacă ai, alt adaptor.",
              "Pe laptopurile cu Apple Silicon, macOS poate întreba dacă permiți conectarea unui accesoriu nou. Alege să-l permiți. Setarea este în System Settings, Privacy & Security, la Allow accessories to connect.",
              "Deschide aplicația System Information și uită-te în secțiunea USB. Dacă tokenul nu apare acolo, problema e la adaptor, port sau token, nu la driver.",
              "Dacă tokenul apare în System Information, treci la driver, mai jos.",
            ],
          },
        ],
      },
      {
        id: "driver-pe-model",
        h: "Driverul potrivit pentru modelul tău de token",
        blocks: [
          {
            t: "p",
            text: "Semna nu include drivere. Vorbește cu tokenul prin driverul făcut de producătorul acestuia, pe care îl instalezi tu din sursa oficială. Semna îl caută apoi singură acolo unde îl pun programele de instalare oficiale. Ce driver îi trebuie fiecărui model găsești pe pagina cu [driverele](@drivers):",
          },
          {
            t: "list",
            items: [
              "**Feitian ePass2003**: biblioteca `libcastle`. Vezi [ePass2003](@devices/epass2003).",
              "**SafeNet eToken**: SafeNet Authentication Client, biblioteca `libeTPkcs11.dylib`. Vezi [SafeNet eToken](@devices/safenet-etoken).",
              "**Thales IDPrime**: biblioteca `libidprimepkcs11.dylib`. Vezi [IDPrime](@devices/idprime).",
              "**bit4id**: biblioteca `libbit4xpki.dylib`. Vezi [bit4id](@devices/bit4id).",
              "**ACS CryptoMate64**: biblioteca `libacos5pkcs11.dylib`. Vezi [CryptoMate64](@devices/cryptomate64).",
            ],
          },
          {
            t: "p",
            text: "Dacă nu știi ce model ai, uită-te pe token sau în System Information, la USB. După ce instalezi driverul, scoate tokenul și introdu-l din nou.",
          },
        ],
      },
      {
        id: "apple-silicon",
        h: "Drivere fără versiune pentru Apple Silicon",
        blocks: [
          {
            t: "p",
            text: "Pe un Mac cu cip M, un program nativ poate încărca doar drivere care au versiune pentru Apple Silicon. Un driver făcut doar pentru Intel nu se încarcă, chiar dacă e instalat corect. Semna verifică asta înainte să-l folosească și scrie în setări, la **Drivere**:",
          },
          {
            t: "error",
            text: "Fără versiune pentru Apple Silicon (x86_64). Acest driver funcționează când Semna rulează pe un Mac cu Intel.",
            source: "Semna",
          },
          {
            t: "p",
            text: "Pe un Mac cu Apple Silicon, soluția este o versiune mai nouă a driverului, cu suport pentru Apple Silicon, de la producătorul tokenului. Pe un Mac cu Intel, Semna este universală și încarcă driverul fără probleme.",
          },
          {
            t: "note",
            tone: "caution",
            text: "**CryptoMate64:** driverul său pentru macOS, `libacos5pkcs11.dylib`, există doar pentru Intel. Pe un Mac cu Intel funcționează în Semna, iar pe un Mac cu cip M depinde de o versiune nouă de la producător. Detalii pe pagina [CryptoMate64](@devices/cryptomate64).",
          },
        ],
      },
      {
        id: "driver-refuzat",
        h: "Driver găsit, dar neîncărcat: dosare pe care contul tău le poate modifica",
        blocks: [
          {
            t: "p",
            text: "Un driver rulează în interiorul Semna și vede codul PIN pe care îl introduci. De aceea Semna nu încarcă singură un driver dintr-un loc pe care contul tău îl poate modifica, pentru că acolo l-ar putea înlocui și alt program. În setări, la **Drivere**, vezi atunci mesajul:",
          },
          {
            t: "error",
            text: "Nu a fost încărcat din /usr/local/lib/libcastle.dylib, deoarece contul dvs. poate modifica acel fișier sau un dosar de deasupra lui, deci alt program l-ar putea înlocui. Dacă aveți încredere în el, alegeți dosarul său mai sus.",
            source: "Semna, exemplu",
          },
          {
            t: "p",
            text: "Se întâmplă de obicei când fișierul a fost copiat de mână sau când un dosar precum `/usr/local/lib` aparține contului tău. Ai două variante:",
          },
          {
            t: "list",
            items: [
              "Instalează din nou driverul cu programul de instalare oficial al producătorului, ca fișierul să ajungă într-un loc protejat.",
              "Dacă ai încredere în fișier, alege-i dosarul în setări, la **Drivere**, cu **Schimbă** de lângă **Dosarul driverelor**, sau adaugă fișierul cu **Adaugă un driver…**. Adaugă doar drivere de la producătorul tokenului.",
            ],
          },
          {
            t: "p",
            text: "De ce Semna e atât de strictă cu driverele explicăm pe pagina de [securitate](@security).",
          },
        ],
      },
      {
        id: "raport-drivere",
        h: "Raportul din setări, la Drivere",
        blocks: [
          {
            t: "p",
            text: "Când nu e clar unde e problema, setările Semna îți arată starea fiecărui driver cunoscut și te ajută să ceri ajutor.",
          },
          {
            t: "steps",
            items: [
              "Deschide setările Semna cu tastele Cmd și virgulă, apoi alege **Drivere**. Același loc îl găsești în bara de instrumente, la **Instrumente**, **Driverele tokenului…**, sau cu butonul **Verifică driverele** din panoul tokenului, când cipul arată **Niciun token**.",
              "Citește starea fiecărui driver: **Pregătit** cu numărul de sloturi, **Negăsit**, **Eșuat** sau nota „Fără versiune pentru Apple Silicon” când driverul este doar pentru Intel. Sub fiecare driver găsit vezi și locul din care a fost încărcat.",
              "Apasă **Copiază raportul**. Raportul conține versiunea Semna și macOS, numărul de tokenuri văzute și starea fiecărui driver. Nu conține codul PIN și nici date din certificat.",
              "Deschide o problemă pe [GitHub](https://github.com/Byteet/semna/issues), lipește raportul și scrie ce model de token ai.",
            ],
          },
          {
            t: "p",
            text: "Dacă tokenul e detectat, dar un site tot nu-l vede, continuă cu [„Nu s-a găsit niciun certificat!”](@troubleshooting/no-certificate-found) sau [MoldSign Server nu funcționează](@troubleshooting/moldsign-server-not-working).",
          },
        ],
      },
    ],
    faq: [
      {
        q: "De ce nu vede Mac-ul tokenul prin hub?",
        a: "Unele hub-uri și stații de andocare nu transmit corect tokenul. Conectează-l printr-un adaptor simplu USB-C la USB-A direct în Mac ca să excluzi această cauză.",
      },
      {
        q: "Semna vine cu drivere pentru tokenuri?",
        a: "Nu. Instalezi driverul producătorului tokenului din sursa oficială, iar Semna îl găsește singură. Pagina cu driverele îți arată ce driver îi trebuie fiecărui model.",
      },
      {
        q: "Merge un driver făcut doar pentru Intel?",
        a: "Pe un Mac cu Intel, da: Semna este universală și îl încarcă. Pe un Mac cu Apple Silicon, Semna rulează nativ și nu poate încărca un driver făcut doar pentru Intel, deci ai nevoie de o versiune pentru Apple Silicon de la producător.",
      },
      {
        q: "Funcționează CryptoMate64 pe un Mac cu cip M?",
        a: "Driverul său pentru macOS există doar pentru Intel. Pe un Mac cu Intel funcționează în Semna, iar pe un Mac cu cip M depinde de producător să ofere o versiune nativă.",
      },
    ],
    howTo: true,
  },
  ru: {
    slug: "token-ne-viden-mac",
    title: "Mac не видит USB-токен: что проверить",
    metaTitle: "Mac не видит USB-токен: переходник, драйвер, Apple Silicon",
    description:
      "Mac не видит USB-токен? Проверьте переходник USB-C или хаб, драйвер для вашей модели, версию для Apple Silicon и отчёт о драйверах в Semna. Пошаговые проверки.",
    lede:
      "Если Mac не видит токен, причина почти всегда одна из трёх: USB-подключение, драйвер, которого нет или который не для вашей модели, либо драйвер без версии для Apple Silicon. Проверяйте в этом порядке.",
    sections: [
      {
        id: "perehodnik-usb-c",
        h: "USB-токен на Mac: переходники USB-C и хабы",
        blocks: [
          {
            t: "p",
            text: "У большинства токенов разъём USB-A, а у новых Mac только USB-C, поэтому между ними стоит переходник, хаб или док-станция. Каждый из них может оказаться причиной того, что токен не появляется.",
          },
          {
            t: "steps",
            items: [
              "Подключите токен через простой переходник USB-C на USB-A прямо в Mac, без хаба и док-станции.",
              "Попробуйте другой порт Mac и, если есть, другой переходник.",
              "На ноутбуках с Apple Silicon macOS может спросить, разрешить ли подключение нового аксессуара. Разрешите. Настройка находится в System Settings, Privacy & Security, пункт Allow accessories to connect.",
              "Откройте приложение System Information и посмотрите раздел USB. Если токена там нет, проблема в переходнике, порту или самом токене, а не в драйвере.",
              "Если токен виден в System Information, переходите к драйверу, ниже.",
            ],
          },
        ],
      },
      {
        id: "drajver-dlya-modeli",
        h: "Подходящий драйвер для вашей модели токена",
        blocks: [
          {
            t: "p",
            text: "Semna не содержит драйверов. Она работает с токеном через драйвер его производителя, который вы устанавливаете сами из официального источника. Затем Semna сама ищет его там, куда его кладут официальные установщики. Какой драйвер нужен каждой модели, указано на странице [драйверов](@drivers):",
          },
          {
            t: "list",
            items: [
              "**Feitian ePass2003**: библиотека `libcastle`. См. [ePass2003](@devices/epass2003).",
              "**SafeNet eToken**: SafeNet Authentication Client, библиотека `libeTPkcs11.dylib`. См. [SafeNet eToken](@devices/safenet-etoken).",
              "**Thales IDPrime**: библиотека `libidprimepkcs11.dylib`. См. [IDPrime](@devices/idprime).",
              "**bit4id**: библиотека `libbit4xpki.dylib`. См. [bit4id](@devices/bit4id).",
              "**ACS CryptoMate64**: библиотека `libacos5pkcs11.dylib`. См. [CryptoMate64](@devices/cryptomate64).",
            ],
          },
          {
            t: "p",
            text: "Если вы не знаете модель, посмотрите на корпус токена или в System Information, раздел USB. После установки драйвера выньте токен и вставьте снова.",
          },
        ],
      },
      {
        id: "apple-silicon",
        h: "Драйверы без версии для Apple Silicon",
        blocks: [
          {
            t: "p",
            text: "На Mac с чипом M нативная программа может загрузить только драйвер с версией для Apple Silicon. Драйвер, собранный только для Intel, не загрузится, даже если установлен правильно. Semna проверяет это до загрузки и пишет в настройках, раздел **Драйверы**:",
          },
          {
            t: "error",
            text: "Нет версии для Apple Silicon (x86_64). Этот драйвер работает, когда Semna запущена на Mac с Intel.",
            source: "Semna",
          },
          {
            t: "p",
            text: "На Mac с Apple Silicon решение одно: более новая версия драйвера с поддержкой Apple Silicon от производителя токена. На Mac с Intel Semna универсальная и загружает такой драйвер без проблем.",
          },
          {
            t: "note",
            tone: "caution",
            text: "**CryptoMate64:** его драйвер для macOS, `libacos5pkcs11.dylib`, существует только для Intel. На Mac с Intel он работает в Semna, а на Mac с чипом M всё зависит от того, выпустит ли производитель новую версию. Подробнее на странице [CryptoMate64](@devices/cryptomate64).",
          },
        ],
      },
      {
        id: "drajver-otklonen",
        h: "Драйвер найден, но не загружен: папки, которые может менять ваша учётная запись",
        blocks: [
          {
            t: "p",
            text: "Драйвер работает внутри Semna и видит вводимый PIN-код. Поэтому Semna сама не загружает драйвер из места, которое может изменить ваша учётная запись: там его могла бы подменить и другая программа. В настройках, раздел **Драйверы**, вы увидите сообщение:",
          },
          {
            t: "error",
            text: "Не загружен из /usr/local/lib/libcastle.dylib: ваша учётная запись может изменить этот файл или папку над ним, поэтому другая программа могла бы его подменить. Если вы ему доверяете, выберите его папку выше.",
            source: "Semna, пример",
          },
          {
            t: "p",
            text: "Обычно так бывает, когда файл скопировали вручную или когда папка вроде `/usr/local/lib` принадлежит вашей учётной записи. Есть два варианта:",
          },
          {
            t: "list",
            items: [
              "Переустановите драйвер официальным установщиком производителя, чтобы файл оказался в защищённом месте.",
              "Если вы доверяете файлу, выберите его папку в настройках, раздел **Драйверы**, кнопкой **Изменить** рядом с **Папка драйверов**, или добавьте файл через **Добавить драйвер…**. Добавляйте только драйверы от производителя токена.",
            ],
          },
          {
            t: "p",
            text: "Почему Semna так строга к драйверам, объясняем на странице [безопасности](@security).",
          },
        ],
      },
      {
        id: "otchet-drajvery",
        h: "Отчёт в настройках, раздел «Драйверы»",
        blocks: [
          {
            t: "p",
            text: "Когда непонятно, в чём проблема, настройки Semna показывают состояние каждого известного драйвера и помогают обратиться за помощью.",
          },
          {
            t: "steps",
            items: [
              "Откройте настройки Semna клавишами Cmd и запятая, затем выберите **Драйверы**. То же место открывается с панели инструментов: **Инструменты**, **Драйверы токена…**, или кнопкой **Проверить драйверы** в панели токена, когда на кнопке написано **Нет токена**.",
              "Посмотрите состояние каждого драйвера: **Готов** с числом слотов, **Не найден**, **Сбой** или пометка «Нет версии для Apple Silicon», если драйвер только для Intel. Под каждым найденным драйвером указано, откуда он загружен.",
              "Нажмите **Скопировать отчёт**. В отчёте версия Semna и macOS, число видимых токенов и состояние каждого драйвера. PIN-кода и данных сертификата в нём нет.",
              "Создайте обращение на [GitHub](https://github.com/Byteet/semna/issues), вставьте отчёт и укажите модель токена.",
            ],
          },
          {
            t: "p",
            text: "Если токен виден, но сайт его всё равно не находит, переходите к статьям [«Nu s-a găsit niciun certificat!»](@troubleshooting/no-certificate-found) и [MoldSign Server не работает](@troubleshooting/moldsign-server-not-working).",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Почему Mac не видит токен через хаб?",
        a: "Некоторые хабы и док-станции неправильно передают токен. Подключите его через простой переходник USB-C на USB-A прямо в Mac, чтобы исключить эту причину.",
      },
      {
        q: "Есть ли в Semna драйверы для токенов?",
        a: "Нет. Установите драйвер производителя токена из официального источника, и Semna найдёт его сама. Страница драйверов показывает, какой драйвер нужен каждой модели.",
      },
      {
        q: "Заработает ли драйвер, собранный только для Intel?",
        a: "На Mac с Intel да: Semna универсальная и загружает его. На Mac с Apple Silicon Semna работает нативно и не может загрузить драйвер только для Intel, поэтому нужна версия для Apple Silicon от производителя.",
      },
      {
        q: "Работает ли CryptoMate64 на Mac с чипом M?",
        a: "Его драйвер для macOS существует только для Intel. На Mac с Intel он работает в Semna, а на Mac с чипом M всё зависит от того, выпустит ли производитель нативную версию.",
      },
    ],
    howTo: true,
  },
  en: {
    slug: "token-not-detected-mac",
    title: "USB token not detected on a Mac: what to check",
    metaTitle: "Token not detected on Mac: adapter, driver, Apple Silicon",
    description:
      "Your USB token doesn't show up on a Mac? Check the USB-C adapter or hub, the driver for your model, its Apple Silicon version and the driver report in Semna.",
    lede:
      "A token the Mac doesn't detect almost always comes down to one of three things: the USB connection, a driver that is missing or meant for another model, or a driver with no Apple Silicon version. Check them in that order.",
    sections: [
      {
        id: "usb-c-adapters",
        h: "USB token on a Mac: USB-C adapters and hubs",
        blocks: [
          {
            t: "p",
            text: "Most tokens have a USB-A plug and recent Macs only have USB-C, so there is an adapter, hub or dock in between. Any of them can be the reason the token doesn't show up.",
          },
          {
            t: "steps",
            items: [
              "Connect the token through a simple USB-C to USB-A adapter, straight into the Mac, with no hub or dock.",
              "Try another port on the Mac and, if you have one, another adapter.",
              "On Apple Silicon laptops, macOS may ask whether to allow a new accessory to connect. Allow it. The setting is in System Settings, Privacy & Security, under Allow accessories to connect.",
              "Open the System Information app and look in the USB section. If the token isn't listed there, the problem is the adapter, the port or the token, not the driver.",
              "If the token is listed in System Information, move on to the driver, below.",
            ],
          },
        ],
      },
      {
        id: "driver-per-model",
        h: "The right driver for your token model",
        blocks: [
          {
            t: "p",
            text: "Semna doesn't include drivers. It talks to your token through the driver made by its manufacturer, which you install from the official source. Semna then finds it on its own, where the official installers put it. Which driver each model needs is on the [drivers](@drivers) page:",
          },
          {
            t: "list",
            items: [
              "**Feitian ePass2003**: the `libcastle` library. See [ePass2003](@devices/epass2003).",
              "**SafeNet eToken**: SafeNet Authentication Client, the `libeTPkcs11.dylib` library. See [SafeNet eToken](@devices/safenet-etoken).",
              "**Thales IDPrime**: the `libidprimepkcs11.dylib` library. See [IDPrime](@devices/idprime).",
              "**bit4id**: the `libbit4xpki.dylib` library. See [bit4id](@devices/bit4id).",
              "**ACS CryptoMate64**: the `libacos5pkcs11.dylib` library. See [CryptoMate64](@devices/cryptomate64).",
            ],
          },
          {
            t: "p",
            text: "If you don't know your model, look at the token itself or in System Information, under USB. After installing the driver, unplug the token and plug it back in.",
          },
        ],
      },
      {
        id: "apple-silicon",
        h: "Drivers with no Apple Silicon version",
        blocks: [
          {
            t: "p",
            text: "On a Mac with an M chip, a native program can only load drivers that have an Apple Silicon version. A driver built only for Intel won't load, even when it is installed correctly. Semna checks this before using it and shows, in Settings under **Drivers**:",
          },
          {
            t: "error",
            text: "No Apple Silicon version (x86_64). This driver works when Semna runs on an Intel Mac.",
            source: "Semna",
          },
          {
            t: "p",
            text: "On an Apple Silicon Mac, the fix is a newer version of the driver with Apple Silicon support from the token's manufacturer. On an Intel Mac, Semna is universal and loads the driver without trouble.",
          },
          {
            t: "note",
            tone: "caution",
            text: "**CryptoMate64:** its macOS driver, `libacos5pkcs11.dylib`, exists for Intel only. On an Intel Mac it works in Semna, and on a Mac with an M chip it depends on the manufacturer providing a new version. Details on the [CryptoMate64](@devices/cryptomate64) page.",
          },
        ],
      },
      {
        id: "driver-refused",
        h: "Driver found but not loaded: folders your account can change",
        blocks: [
          {
            t: "p",
            text: "A driver runs inside Semna and sees the PIN you type. So Semna won't load a driver on its own from a place your user account can change, because another program could replace it there. In Settings, under **Drivers**, you then see:",
          },
          {
            t: "error",
            text: "Not loaded from /usr/local/lib/libcastle.dylib, because your user account can change that file or a folder above it, so another program could replace it. If you trust it, choose its folder above.",
            source: "Semna, example",
          },
          {
            t: "p",
            text: "This usually happens when the file was copied by hand, or when a folder such as `/usr/local/lib` belongs to your account. You have two options:",
          },
          {
            t: "list",
            items: [
              "Reinstall the driver with the manufacturer's official installer, so the file lands in a protected location.",
              "If you trust the file, choose its folder in Settings, under **Drivers**, with **Change** next to **Driver folder**, or add the file with **Add a driver…**. Only add drivers from your token's manufacturer.",
            ],
          },
          {
            t: "p",
            text: "Why Semna is this strict about drivers is explained on the [security](@security) page.",
          },
        ],
      },
      {
        id: "drivers-report",
        h: "The report in Settings, under Drivers",
        blocks: [
          {
            t: "p",
            text: "When it isn't clear where the problem is, Semna's settings show the state of every known driver and help you ask for help.",
          },
          {
            t: "steps",
            items: [
              "Open Semna's settings with Cmd and comma, then choose **Drivers**. You get to the same place from the toolbar with **Tools**, **Token drivers…**, or with the **Check drivers** button in the token panel while the chip reads **No token**.",
              "Read each driver's state: **Ready** with its number of slots, **Not found**, **Failed**, or the note \"No Apple Silicon version\" when the driver is Intel only. Under each driver found you also see where it was loaded from.",
              "Press **Copy report**. The report holds the Semna and macOS versions, the number of tokens seen and the state of each driver. It contains no PIN and no certificate details.",
              "Open an issue on [GitHub](https://github.com/Byteet/semna/issues), paste the report and say which token model you have.",
            ],
          },
          {
            t: "p",
            text: "If the token is detected but a website still can't see it, continue with [\"Nu s-a găsit niciun certificat!\"](@troubleshooting/no-certificate-found) or [MoldSign Server not working](@troubleshooting/moldsign-server-not-working).",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Why doesn't my Mac see the token through a hub?",
        a: "Some hubs and docks don't pass the token through properly. Connect it through a simple USB-C to USB-A adapter straight into the Mac to rule this out.",
      },
      {
        q: "Does Semna come with token drivers?",
        a: "No. You install the driver from your token's manufacturer, from its official source, and Semna finds it on its own. The drivers page shows which driver each model needs.",
      },
      {
        q: "Will a driver built only for Intel work?",
        a: "On an Intel Mac, yes: Semna is universal and loads it. On an Apple Silicon Mac, Semna runs natively and can't load an Intel only driver, so you need an Apple Silicon version from the manufacturer.",
      },
      {
        q: "Does CryptoMate64 work on a Mac with an M chip?",
        a: "Its macOS driver exists for Intel only. On an Intel Mac it works in Semna, and on a Mac with an M chip it depends on the manufacturer providing a native version.",
      },
    ],
    howTo: true,
  },
};

export default article;
