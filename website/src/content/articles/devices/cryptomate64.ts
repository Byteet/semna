import type { ArticleSet } from "../../types";

const article: ArticleSet = {
  id: "cryptomate64",
  updated: "2026-11-28",
  related: [
    "troubleshooting/token-not-detected-mac",
    "guides/install-mac",
    "troubleshooting/no-certificate-found",
    "devices/epass2003",
    "devices/safenet-etoken",
  ],
  ro: {
    slug: "cryptomate64-mac",
    title: "Token CryptoMate64 pe Mac: driver și semnare (Intel și Apple Silicon)",
    metaTitle: "CryptoMate64 pe Mac: driver ACOS5, Intel și Apple Silicon",
    description:
      "Tokenul ACS CryptoMate64 pe Mac: driverul ACOS5 funcționează în Semna pe un Mac cu Intel. Pe Apple Silicon lipsește varianta nativă a driverului, iar Semna îți spune asta clar.",
    lede:
      "Tokenul ACS CryptoMate64 are nevoie de driverul ACOS5, libacos5pkcs11.dylib. Pe un Mac cu Intel, Semna îl încarcă la fel ca pe oricare alt driver. Pe un Mac cu Apple Silicon driverul cunoscut nu are versiune nativă, iar Semna îți spune că funcționează pe un Mac cu Intel.",
    sections: [
      {
        id: "recunoaste",
        h: "Cum recunoști tokenul CryptoMate64",
        blocks: [
          {
            t: "p",
            text: "CryptoMate64 este un token USB produs de ACS (Advanced Card Systems), construit pe cipul ACOS5. Din aceeași familie face parte și CryptoMate Nano, care folosește același driver. Ca să afli ce model ai, verifică:",
          },
          {
            t: "list",
            items: [
              "Corpul tokenului și ambalajul: caută numele modelului sau marca ACS.",
              "Actele primite la emiterea certificatului, unde este trecut dispozitivul.",
              "Aplicația **Informații sistem** de pe Mac (o găsești cu Spotlight), secțiunea USB: numele produsului și al producătorului vin chiar de la dispozitiv.",
            ],
          },
          {
            t: "p",
            text: "La momentul scrierii, pagina de dispozitive a STISC indică doar Windows pentru ambele modele CryptoMate. Dacă tokenul tău este alt model, vezi lista completă pe pagina [dispozitive](@devices).",
          },
        ],
      },
      {
        id: "driver",
        h: "Driverul ACOS5: pe Intel da, pe Apple Silicon nu nativ",
        blocks: [
          {
            t: "p",
            text: "Semna semnează prin driverul PKCS#11 al producătorului. Pentru CryptoMate64 acesta este libacos5pkcs11.dylib, driverul ACOS5 de la ACS. Copia pe care o livrează MoldSign conține doar cod pentru procesoare Intel. Semna este o aplicație universală pentru macOS 15 sau mai nou, deci pe un Mac cu Intel încarcă acest driver ca pe oricare altul.",
          },
          { t: "driver", device: "cryptomate64" },
          {
            t: "p",
            text: "Pe un Mac cu Apple Silicon, Semna rulează nativ și nu poate încărca un driver făcut doar pentru Intel. Nu am găsit un program public de instalare care să pună un driver ACOS5 pentru Apple Silicon pe Mac, deci verifică pe pagina oficială ACS dacă a apărut unul.",
          },
          {
            t: "p",
            text: "Pentru macOS, STISC oferă pentru CryptoMate64 doar programul acsccid, care este driverul de cititor PC/SC, nu un driver PKCS#11. Cu el, macOS vede dispozitivul, dar Semna are nevoie în continuare de driverul ACOS5.",
          },
          {
            t: "note",
            tone: "info",
            text: "Pe scurt: pe un Mac cu Intel, CryptoMate64 funcționează în Semna cu driverul ACOS5. Pe un Mac cu Apple Silicon funcționează doar dacă ACS publică un driver pentru Apple Silicon. Până atunci, Semna îți spune clar de ce, în loc să afișeze o eroare de încărcare.",
          },
        ],
      },
      {
        id: "unde-se-instaleaza",
        h: "Unde se instalează driverul libacos5pkcs11",
        blocks: [
          {
            t: "p",
            text: "Semna caută automat driverul în locurile de mai jos. Nu am găsit un program public de instalare care să pună driverul ACOS5 în /usr/local/lib, deci verifică pe pagina oficială ACS unde se instalează. Ultima cale există doar dacă ai MoldSign instalat:",
          },
          {
            t: "list",
            items: [
              "`/usr/local/lib/libacos5pkcs11.dylib`",
              "`/Applications/STISC/MoldSign/native_lib/libacos5pkcs11.dylib`",
            ],
          },
          {
            t: "p",
            text: "Un driver găsit automat se încarcă doar dacă nici fișierul, nici dosarele de deasupra lui nu pot fi modificate de contul tău. Pe un cont de administrator dosarul /Applications poate fi modificat, deci copia din MoldSign nu se încarcă singură. Dacă ai încredere în ea, alege dosarul ei la `Dosarul driverelor`. Un driver de la ACS aflat în alt loc îl poți adăuga în Setări cu `Adaugă un driver…`, doar dacă vine de la producător.",
          },
        ],
      },
      {
        id: "verificare-semna",
        h: "Ce îți arată Semna pentru CryptoMate64",
        blocks: [
          {
            t: "steps",
            items: [
              "Deschide Semna și alege, în bara de instrumente, meniul `Instrumente`, apoi `Driverele tokenului…`. Poți apăsa și ⌘, și alege fila `Drivere`.",
              "Caută rândul ACS CryptoMate (ACOS5), cu fișierul libacos5pkcs11.dylib, și citește starea din dreapta.",
            ],
          },
          {
            t: "list",
            items: [
              "`Pregătit`: driverul s-a încărcat. Pe un Mac cu Intel acesta este rezultatul așteptat. Lângă stare vezi versiunea PKCS#11 și numărul de sloturi.",
              "Nota „Fără versiune pentru Apple Silicon (…). Acest driver funcționează când Semna rulează pe un Mac cu Intel.”: ești pe un Mac cu Apple Silicon, iar driverul găsit este doar pentru Intel.",
              "`Negăsit`: nu există niciun driver ACOS5 în căile de mai sus.",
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
        id: "ce-poti-face",
        h: "Ce poți face dacă ai un CryptoMate64",
        blocks: [
          {
            t: "list",
            items: [
              "**Pe un Mac cu Intel:** instalează driverul ACOS5 de la ACS sau folosește copia din MoldSign, apoi verifică starea `Pregătit` la `Drivere`.",
              "**Pe un Mac cu Apple Silicon:** întreabă ACS dacă are un driver ACOS5 nativ pentru macOS și întreabă STISC ce opțiuni ai pentru semnarea pe Mac cu certificatul tău.",
              "Urmărește pagina [Drivere](@drivers): când apare un driver pentru Apple Silicon, îl trecem acolo.",
              "Dacă ai și un alt token, vezi pagina lui, de exemplu [SafeNet eToken](@devices/safenet-etoken), al cărui driver are variantă pentru Apple Silicon.",
            ],
          },
          {
            t: "p",
            text: "Când driverul este `Pregătit`, semnarea merge ca la orice token: în bara de instrumente alegi `Semnează`, așezi documentul pe pânză, apeși butonul roșu `Semnează` din dreapta jos și introduci codul PIN, care ajunge doar la token. Instalarea Semna este descrisă în [ghidul de instalare pe Mac](@guides/install-mac).",
          },
        ],
      },
      {
        id: "probleme",
        h: "Probleme frecvente cu CryptoMate64 pe Mac",
        blocks: [
          {
            t: "list",
            items: [
              "**Tokenul nu apare în Semna pe Apple Silicon.** Cu driverul doar pentru Intel, acesta este rezultatul așteptat. Verifică nota din `Drivere`. Pentru alte cauze, vezi [tokenul nu este detectat pe Mac](@troubleshooting/token-not-detected-mac).",
              "**Site-ul nu găsește certificatul.** Fără un driver care se încarcă, nici site-urile nu pot citi certificatul prin Semna. Vezi [nu s-a găsit niciun certificat](@troubleshooting/no-certificate-found).",
              "**Ai instalat acsccid și tot nu merge.** acsccid este doar driverul de cititor. Semna are nevoie de driverul PKCS#11 ACOS5.",
              "**Ai găsit un driver ACOS5 pentru Apple Silicon.** Spune-ne pe [GitHub](https://github.com/Byteet/semna/issues) de unde provine, ca să actualizăm pagina.",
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
        q: "Funcționează CryptoMate64 cu Semna pe un Mac cu Intel?",
        a: "Da. Semna este universală și pe un Mac cu Intel încarcă driverul ACOS5, care există doar pentru Intel. Verifică la `Drivere` că starea este `Pregătit`.",
      },
      {
        q: "Funcționează CryptoMate64 cu Semna pe Apple Silicon?",
        a: "Doar dacă ACS oferă un driver ACOS5 pentru Apple Silicon, deci verifică pe pagina oficială ACS. Un driver doar pentru Intel apare în Semna, la `Drivere`, cu nota că funcționează când Semna rulează pe un Mac cu Intel.",
      },
      {
        q: "Ajută programul acsccid de pe pagina STISC?",
        a: "Este driverul de cititor PC/SC, nu driverul de semnare. Semna are nevoie de driverul PKCS#11 ACOS5.",
      },
    ],
  },
  ru: {
    slug: "cryptomate64-mac",
    title: "Токен CryptoMate64 на Mac: драйвер и подпись (Intel и Apple Silicon)",
    metaTitle: "CryptoMate64 на Mac: драйвер ACOS5, Intel и Apple Silicon",
    description:
      "Токен ACS CryptoMate64 на Mac: драйвер ACOS5 работает в Semna на Mac с Intel. Для Apple Silicon нативной версии драйвера нет, и Semna прямо об этом сообщает.",
    lede:
      "Токену ACS CryptoMate64 нужен драйвер ACOS5, libacos5pkcs11.dylib. На Mac с Intel Semna загружает его как любой другой драйвер. На Mac с Apple Silicon у известного драйвера нет нативной версии, и Semna сообщает, что он работает на Mac с Intel.",
    sections: [
      {
        id: "kak-uznat",
        h: "Как узнать токен CryptoMate64",
        blocks: [
          {
            t: "p",
            text: "CryptoMate64 это USB-токен производства ACS (Advanced Card Systems) на чипе ACOS5. К этому же семейству относится CryptoMate Nano, он использует тот же драйвер. Чтобы узнать свою модель, проверьте:",
          },
          {
            t: "list",
            items: [
              "Корпус токена и упаковку: ищите название модели или марку ACS.",
              "Документы, полученные при выпуске сертификата, где указано устройство.",
              "Приложение **Информация о системе** на Mac (найдите его через Spotlight), раздел USB: название продукта и производителя сообщает само устройство.",
            ],
          },
          {
            t: "p",
            text: "На момент написания страница устройств STISC указывает для обеих моделей CryptoMate только Windows. Если у вас другая модель, посмотрите полный список на странице [устройства](@devices).",
          },
        ],
      },
      {
        id: "drajver",
        h: "Драйвер ACOS5: на Intel работает, на Apple Silicon нативно нет",
        blocks: [
          {
            t: "p",
            text: "Semna подписывает через драйвер PKCS#11 производителя. Для CryptoMate64 это libacos5pkcs11.dylib, драйвер ACOS5 от ACS. Копия, которую поставляет MoldSign, содержит код только для процессоров Intel. Semna это универсальное приложение для macOS 15 и новее, поэтому на Mac с Intel она загружает этот драйвер как любой другой.",
          },
          { t: "driver", device: "cryptomate64" },
          {
            t: "p",
            text: "На Mac с Apple Silicon Semna работает нативно и не может загрузить драйвер, собранный только для Intel. Публичного установщика с драйвером ACOS5 для Apple Silicon мы не нашли, поэтому проверьте на официальной странице ACS, не появился ли он.",
          },
          {
            t: "p",
            text: "Для macOS STISC предлагает для CryptoMate64 только программу acsccid, это драйвер считывателя PC/SC, а не драйвер PKCS#11. С ним macOS видит устройство, но Semna всё равно нужен драйвер ACOS5.",
          },
          {
            t: "note",
            tone: "info",
            text: "Коротко: на Mac с Intel CryptoMate64 работает в Semna с драйвером ACOS5. На Mac с Apple Silicon он заработает, только если ACS выпустит драйвер для Apple Silicon. До тех пор Semna прямо объясняет причину вместо ошибки загрузки.",
          },
        ],
      },
      {
        id: "kuda-ustanavlivaetsya",
        h: "Куда устанавливается драйвер libacos5pkcs11",
        blocks: [
          {
            t: "p",
            text: "Semna автоматически ищет драйвер в местах ниже. Публичного установщика, который кладёт драйвер ACOS5 в /usr/local/lib, мы не нашли, поэтому уточните место установки на официальной странице ACS. Последний путь есть только при установленном MoldSign:",
          },
          {
            t: "list",
            items: [
              "`/usr/local/lib/libacos5pkcs11.dylib`",
              "`/Applications/STISC/MoldSign/native_lib/libacos5pkcs11.dylib`",
            ],
          },
          {
            t: "p",
            text: "Автоматически найденный драйвер загружается, только если ни файл, ни папки над ним не может изменить ваша учётная запись. В учётной записи администратора папка /Applications доступна для записи, поэтому копия из MoldSign сама не загружается. Если вы ей доверяете, выберите её папку в поле `Папка драйверов`. Драйвер ACS из другого места можно добавить в настройках кнопкой `Добавить драйвер…`, только если он от производителя.",
          },
        ],
      },
      {
        id: "proverka-v-semna",
        h: "Что показывает Semna для CryptoMate64",
        blocks: [
          {
            t: "steps",
            items: [
              "Откройте Semna и выберите на панели инструментов меню `Инструменты`, затем `Драйверы токена…`. Можно также нажать ⌘, и открыть вкладку `Драйверы`.",
              "Найдите строку ACS CryptoMate (ACOS5) с файлом libacos5pkcs11.dylib и посмотрите состояние справа.",
            ],
          },
          {
            t: "list",
            items: [
              "`Готов`: драйвер загрузился. На Mac с Intel это ожидаемый результат. Рядом видны версия PKCS#11 и число слотов.",
              "Примечание «Нет версии для Apple Silicon (…). Этот драйвер работает, когда Semna запущена на Mac с Intel.»: у вас Mac с Apple Silicon, а найденный драйвер только для Intel.",
              "`Не найден`: драйвера ACOS5 нет ни по одному из путей выше.",
              "`Сбой`: файл есть, но использовать его не удалось. Причина указана под строкой.",
            ],
          },
          {
            t: "p",
            text: "Если под строкой написано `Не загружен из` и путь, ваша учётная запись может изменить этот файл, поэтому Semna не загрузила его автоматически. Выберите его папку в поле `Папка драйверов`, только если знаете, откуда он.",
          },
        ],
      },
      {
        id: "chto-delat",
        h: "Что делать, если у вас CryptoMate64",
        blocks: [
          {
            t: "list",
            items: [
              "**На Mac с Intel:** установите драйвер ACOS5 от ACS или используйте копию из MoldSign, затем проверьте состояние `Готов` во вкладке `Драйверы`.",
              "**На Mac с Apple Silicon:** спросите ACS, есть ли нативный драйвер ACOS5 для macOS, и уточните в STISC, какие есть варианты подписи на Mac с вашим сертификатом.",
              "Следите за страницей [Драйверы](@drivers): когда появится драйвер для Apple Silicon, мы добавим его туда.",
              "Если у вас есть и другой токен, посмотрите его страницу, например [SafeNet eToken](@devices/safenet-etoken), у его драйвера есть версия для Apple Silicon.",
            ],
          },
          {
            t: "p",
            text: "Когда драйвер `Готов`, подпись работает как с любым токеном: на панели инструментов выберите `Подписать`, положите документ на полотно, нажмите красную кнопку `Подписать` справа внизу и введите PIN-код, он передаётся только токену. Установка Semna описана в [инструкции по установке на Mac](@guides/install-mac).",
          },
        ],
      },
      {
        id: "problemy",
        h: "Частые проблемы с CryptoMate64 на Mac",
        blocks: [
          {
            t: "list",
            items: [
              "**Токен не появляется в Semna на Apple Silicon.** С драйвером только для Intel это ожидаемо. Посмотрите примечание во вкладке `Драйверы`. Другие причины описаны в статье [токен не определяется на Mac](@troubleshooting/token-not-detected-mac).",
              "**Сайт не находит сертификат.** Без загружаемого драйвера сайты тоже не могут прочитать сертификат через Semna. Смотрите [сертификат не найден](@troubleshooting/no-certificate-found).",
              "**Вы установили acsccid, но не работает.** acsccid это только драйвер считывателя. Semna нужен драйвер PKCS#11 ACOS5.",
              "**Вы нашли драйвер ACOS5 для Apple Silicon.** Напишите нам на [GitHub](https://github.com/Byteet/semna/issues), откуда он, и мы обновим страницу.",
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
        q: "Работает ли CryptoMate64 с Semna на Mac с Intel?",
        a: "Да. Semna универсальная и на Mac с Intel загружает драйвер ACOS5, который существует только для Intel. Проверьте во вкладке `Драйверы`, что состояние `Готов`.",
      },
      {
        q: "Работает ли CryptoMate64 с Semna на Apple Silicon?",
        a: "Только если ACS выпустит драйвер ACOS5 для Apple Silicon, проверьте это на официальной странице ACS. Драйвер только для Intel Semna показывает во вкладке `Драйверы` с примечанием, что он работает на Mac с Intel.",
      },
      {
        q: "Поможет ли программа acsccid со страницы STISC?",
        a: "Это драйвер считывателя PC/SC, а не драйвер подписи. Semna нужен драйвер PKCS#11 ACOS5.",
      },
    ],
  },
  en: {
    slug: "cryptomate64-mac",
    title: "CryptoMate64 token on Mac: driver and signing (Intel and Apple Silicon)",
    metaTitle: "CryptoMate64 on Mac: ACOS5 driver, Intel and Apple Silicon",
    description:
      "The ACS CryptoMate64 token on a Mac: the ACOS5 driver works in Semna on an Intel Mac. There is no native driver for Apple Silicon, and Semna tells you so clearly.",
    lede:
      "The ACS CryptoMate64 needs the ACOS5 driver, libacos5pkcs11.dylib. On an Intel Mac, Semna loads it like any other driver. On an Apple Silicon Mac the known driver has no native version, and Semna tells you it works on an Intel Mac.",
    sections: [
      {
        id: "recognise",
        h: "How to recognise a CryptoMate64 token",
        blocks: [
          {
            t: "p",
            text: "The CryptoMate64 is a USB token made by ACS (Advanced Card Systems), built on the ACOS5 chip. The CryptoMate Nano belongs to the same family and uses the same driver. To find out which model you have, check:",
          },
          {
            t: "list",
            items: [
              "The token body and its packaging: look for the model name or the ACS brand.",
              "The papers you received when the certificate was issued, which name the device.",
              "The **System Information** app on your Mac (find it with Spotlight), USB section: the product and manufacturer names there come from the device itself.",
            ],
          },
          {
            t: "p",
            text: "At the time of writing, STISC's device page lists Windows only for both CryptoMate models. If your token is a different model, see the full list on the [devices](@devices) page.",
          },
        ],
      },
      {
        id: "driver",
        h: "The ACOS5 driver: yes on Intel, not native on Apple Silicon",
        blocks: [
          {
            t: "p",
            text: "Semna signs through the manufacturer's PKCS#11 driver. For the CryptoMate64 that is libacos5pkcs11.dylib, the ACOS5 driver from ACS. The copy MoldSign ships contains code for Intel processors only. Semna is a universal app for macOS 15 or later, so on an Intel Mac it loads this driver like any other.",
          },
          { t: "driver", device: "cryptomate64" },
          {
            t: "p",
            text: "On an Apple Silicon Mac, Semna runs natively and cannot load a driver built only for Intel. We found no public installer that puts an Apple Silicon ACOS5 driver on a Mac, so check ACS's official page for one.",
          },
          {
            t: "p",
            text: "For macOS, STISC offers only acsccid for the CryptoMate64, which is the PC/SC reader driver, not a PKCS#11 driver. With it macOS sees the device, but Semna still needs the ACOS5 driver.",
          },
          {
            t: "note",
            tone: "info",
            text: "In short: on an Intel Mac, the CryptoMate64 works in Semna with the ACOS5 driver. On an Apple Silicon Mac it works only if ACS publishes an Apple Silicon driver. Until then, Semna tells you why plainly instead of showing a load error.",
          },
        ],
      },
      {
        id: "install-location",
        h: "Where the libacos5pkcs11 driver installs",
        blocks: [
          {
            t: "p",
            text: "Semna looks for the driver automatically in the places below. We found no public installer that puts the ACOS5 driver in /usr/local/lib, so check ACS's official page for where it installs. The last path exists only if MoldSign is installed:",
          },
          {
            t: "list",
            items: [
              "`/usr/local/lib/libacos5pkcs11.dylib`",
              "`/Applications/STISC/MoldSign/native_lib/libacos5pkcs11.dylib`",
            ],
          },
          {
            t: "p",
            text: "A driver found automatically is loaded only if neither the file nor any folder above it can be changed by your user account. On an administrator account /Applications is writable, so the copy inside MoldSign is not loaded by itself. If you trust it, choose its folder under `Driver folder`. An ACS driver somewhere else can be added in Settings with `Add a driver…`, but only if it comes from the manufacturer.",
          },
        ],
      },
      {
        id: "check-in-semna",
        h: "What Semna shows for the CryptoMate64",
        blocks: [
          {
            t: "steps",
            items: [
              "Open Semna and choose the `Tools` menu in the toolbar, then `Token drivers…`. You can also press ⌘, and pick the `Drivers` tab.",
              "Find the ACS CryptoMate (ACOS5) row, with the file libacos5pkcs11.dylib, and read the status on the right.",
            ],
          },
          {
            t: "list",
            items: [
              "`Ready`: the driver loaded. On an Intel Mac this is the expected result. Next to it you see the PKCS#11 version and the number of slots.",
              "The note “No Apple Silicon version (…). This driver works when Semna runs on an Intel Mac.”: you are on an Apple Silicon Mac and the driver found is Intel only.",
              "`Not found`: there is no ACOS5 driver in the paths above.",
              "`Failed`: the file exists but could not be used. The reason appears under the row.",
            ],
          },
          {
            t: "p",
            text: "If the row says `Not loaded from` followed by a path, your user account can change that file, so Semna did not load it automatically. Choose its folder under `Driver folder` only if you know where it came from.",
          },
        ],
      },
      {
        id: "what-you-can-do",
        h: "What you can do with a CryptoMate64",
        blocks: [
          {
            t: "list",
            items: [
              "**On an Intel Mac:** install the ACOS5 driver from ACS or use the copy inside MoldSign, then check for `Ready` under `Drivers`.",
              "**On an Apple Silicon Mac:** ask ACS whether it has a native ACOS5 driver for macOS, and ask STISC what options you have for signing on a Mac with your certificate.",
              "Watch the [Drivers](@drivers) page: when an Apple Silicon driver appears, we add it there.",
              "If you also have another token, see its page, for example [SafeNet eToken](@devices/safenet-etoken), whose driver has an Apple Silicon version.",
            ],
          },
          {
            t: "p",
            text: "When the driver is `Ready`, signing works as with any token: choose `Sign` in the toolbar, lay the document on the cloth, click the red `Sign` button at the bottom right and enter your PIN, which goes only to the token. Installing Semna is covered in the [Mac install guide](@guides/install-mac).",
          },
        ],
      },
      {
        id: "common-problems",
        h: "Common CryptoMate64 problems on Mac",
        blocks: [
          {
            t: "list",
            items: [
              "**The token does not show up in Semna on Apple Silicon.** With an Intel only driver, that is expected. Check the note under `Drivers`. For other causes, see [token not detected on Mac](@troubleshooting/token-not-detected-mac).",
              "**The website does not find the certificate.** Without a driver that loads, websites cannot read the certificate through Semna either. See [no certificate found](@troubleshooting/no-certificate-found).",
              "**You installed acsccid and it still does not work.** acsccid is only the reader driver. Semna needs the ACOS5 PKCS#11 driver.",
              "**You found an Apple Silicon ACOS5 driver.** Tell us on [GitHub](https://github.com/Byteet/semna/issues) where it comes from, so we can update this page.",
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
        q: "Does the CryptoMate64 work with Semna on an Intel Mac?",
        a: "Yes. Semna is universal, and on an Intel Mac it loads the ACOS5 driver, which exists for Intel only. Check that the status under `Drivers` is `Ready`.",
      },
      {
        q: "Does the CryptoMate64 work with Semna on Apple Silicon?",
        a: "Only if ACS offers an ACOS5 driver for Apple Silicon, so check ACS's official page. An Intel only driver shows in Semna under `Drivers` with a note that it works when Semna runs on an Intel Mac.",
      },
      {
        q: "Does the acsccid program from STISC's page help?",
        a: "It is the PC/SC reader driver, not the signing driver. Semna needs the ACOS5 PKCS#11 driver.",
      },
    ],
  },
};

export default article;
