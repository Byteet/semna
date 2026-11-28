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
    title: "Token CryptoMate64 pe Mac (Apple Silicon): driver și semnare",
    metaTitle: "CryptoMate64 pe Mac (Apple Silicon): driver și semnare",
    description:
      "Tokenul ACS CryptoMate64 pe un Mac cu Apple Silicon: driverul ACOS5, de ce lipsește varianta nativă, ce îți arată Semna și ce poți face în continuare.",
    lede:
      "Tokenul ACS CryptoMate64 are nevoie de driverul ACOS5, libacos5pkcs11.dylib. Pe un Mac cu Apple Silicon, tokenul poate funcționa în Semna doar dacă producătorul oferă o versiune a driverului pentru Apple Silicon. Verifică pe pagina oficială ACS dacă există una.",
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
        h: "Driverul ACOS5 pentru CryptoMate64 și Apple Silicon",
        blocks: [
          {
            t: "p",
            text: "Semna semnează prin driverul PKCS#11 al producătorului. Pentru CryptoMate64 acesta este libacos5pkcs11.dylib, driverul ACOS5 de la ACS. Copia pe care o livrează MoldSign pare să conțină doar cod pentru procesoare Intel, iar o aplicație nativă pentru Apple Silicon, cum este Semna, nu poate încărca un astfel de fișier. Informația nu este confirmată de producător, deci verifică pe pagina oficială ACS.",
          },
          { t: "driver", device: "cryptomate64" },
          {
            t: "p",
            text: "Pentru macOS, STISC oferă pentru CryptoMate64 doar programul acsccid, care este driverul de cititor PC/SC, nu un driver PKCS#11. Cu el, macOS vede dispozitivul, dar Semna tot nu are prin ce să semneze. Nu am găsit un program public de instalare care să pună un driver ACOS5 pentru Apple Silicon pe Mac.",
          },
          {
            t: "note",
            tone: "info",
            text: "Pe scurt: pe un Mac cu Apple Silicon, CryptoMate64 funcționează în Semna doar dacă ACS publică un driver ACOS5 pentru Apple Silicon. Până atunci, Semna îți spune clar de ce tokenul nu poate fi folosit, în loc să afișeze o eroare de încărcare.",
          },
        ],
      },
      {
        id: "unde-se-instaleaza",
        h: "Unde se instalează driverul libacos5pkcs11",
        blocks: [
          {
            t: "p",
            text: "Semna caută automat driverul în locurile de mai jos. Nu am găsit un program public de instalare care să pună driverul ACOS5 în /usr/local/lib, deci verifică pe pagina oficială ACS unde se instalează. Ultima cale este folosită doar dacă ai MoldSign instalat:",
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
            text: "Un driver găsit automat se încarcă doar dacă nici fișierul, nici dosarele de deasupra lui nu pot fi modificate de contul tău. Pe un cont de administrator dosarul /Applications poate fi modificat, deci copia din MoldSign nu se încarcă singură. Dacă ACS publică un driver nou într-un alt loc, îl poți adăuga în Setări cu `Adaugă un driver…`, doar dacă vine de la producător.",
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
              "Deschide Semna și apasă ⌘, ca să intri în Setări. Din ecranul `Token` poți folosi și butonul `Verifică driverele`.",
              "Alege fila `Drivere`.",
              "Caută rândul ACS CryptoMate (ACOS5), cu fișierul libacos5pkcs11.dylib, și citește starea din dreapta.",
            ],
          },
          {
            t: "list",
            items: [
              "`x86_64`, cu nota „Fără versiune pentru Apple Silicon (…). Tokenurile care au nevoie de el nu pot funcționa nativ.”: Semna a găsit driverul, dar acesta este doar pentru Intel.",
              "`Negăsit`: nu există niciun driver ACOS5 în căile de mai sus.",
              "`Pregătit`: driverul s-a încărcat, deci ai o versiune pentru Apple Silicon. Lângă stare vezi versiunea PKCS#11 și numărul de sloturi.",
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
        h: "Ce poți face dacă ai un CryptoMate64 și un Mac cu Apple Silicon",
        blocks: [
          {
            t: "list",
            items: [
              "Întreabă ACS dacă are un driver ACOS5 pentru macOS pe Apple Silicon.",
              "Întreabă STISC ce opțiuni ai pentru semnarea pe Mac cu certificatul tău.",
              "Urmărește pagina [Drivere](@drivers): când apare un driver pentru Apple Silicon, îl trecem acolo, iar Semna îl va arăta cu starea `Pregătit`.",
              "Dacă ai și un alt token, vezi pagina lui, de exemplu [SafeNet eToken](@devices/safenet-etoken), al cărui driver are variantă pentru Apple Silicon.",
            ],
          },
          {
            t: "p",
            text: "Când driverul este `Pregătit`, semnarea merge ca la orice token: deschizi `Semnează`, tragi documentul, apeși `Semnează` și introduci codul PIN, care ajunge doar la token. Instalarea Semna este descrisă în [ghidul de instalare pe Mac](@guides/install-mac).",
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
              "**Tokenul nu apare în Semna.** Cu driverul doar pentru Intel, acesta este rezultatul așteptat. Verifică starea în `Drivere`. Pentru alte cauze, vezi [tokenul nu este detectat pe Mac](@troubleshooting/token-not-detected-mac).",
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
        q: "Funcționează CryptoMate64 cu Semna pe Apple Silicon?",
        a: "Doar dacă ACS oferă un driver ACOS5 pentru Apple Silicon, deci verifică pe pagina oficială ACS. Un driver doar pentru Intel apare în Semna, la `Drivere`, cu starea `x86_64` și nota „Fără versiune pentru Apple Silicon”.",
      },
      {
        q: "Pot rula Semna prin Rosetta ca să folosesc driverul pentru Intel?",
        a: "Nu. Semna este făcută doar pentru Apple Silicon. În plus, Apple renunță treptat la Rosetta în versiunile viitoare de macOS.",
      },
      {
        q: "Ajută programul acsccid de pe pagina STISC?",
        a: "Este driverul de cititor PC/SC, nu driverul de semnare. Fără driverul PKCS#11 ACOS5 pentru Apple Silicon, Semna nu poate semna cu acest token.",
      },
    ],
    howTo: false,
  },
  ru: {
    slug: "cryptomate64-mac",
    title: "Токен CryptoMate64 на Mac (Apple Silicon): драйвер и подпись",
    metaTitle: "CryptoMate64 на Mac (Apple Silicon): драйвер и подпись",
    description:
      "Токен ACS CryptoMate64 на Mac с Apple Silicon: драйвер ACOS5, почему нет нативной версии, что показывает Semna в настройках и что можно сделать дальше.",
    lede:
      "Токену ACS CryptoMate64 нужен драйвер ACOS5, libacos5pkcs11.dylib. На Mac с Apple Silicon токен заработает в Semna, только если производитель предоставит версию драйвера для Apple Silicon. Проверьте на официальной странице ACS, есть ли она.",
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
        h: "Драйвер ACOS5 для CryptoMate64 и Apple Silicon",
        blocks: [
          {
            t: "p",
            text: "Semna подписывает через драйвер PKCS#11 от производителя. Для CryptoMate64 это libacos5pkcs11.dylib, драйвер ACOS5 от ACS. Копия, которая поставляется с MoldSign, судя по всему, содержит код только для процессоров Intel, а нативное приложение для Apple Silicon, такое как Semna, не может загрузить такой файл. Производитель это не подтверждал, поэтому проверьте на официальной странице ACS.",
          },
          { t: "driver", device: "cryptomate64" },
          {
            t: "p",
            text: "Для macOS STISC предлагает для CryptoMate64 только программу acsccid. Это драйвер считывателя PC/SC, а не драйвер PKCS#11. С ним macOS видит устройство, но подписывать Semna всё равно нечем. Публичного установщика, который ставит на Mac драйвер ACOS5 для Apple Silicon, мы не нашли.",
          },
          {
            t: "note",
            tone: "info",
            text: "Коротко: на Mac с Apple Silicon CryptoMate64 работает в Semna, только если ACS выпустит драйвер ACOS5 для Apple Silicon. До тех пор Semna прямо сообщает, почему токен нельзя использовать, вместо ошибки загрузки.",
          },
        ],
      },
      {
        id: "kuda-ustanavlivaetsya",
        h: "Куда устанавливается драйвер libacos5pkcs11",
        blocks: [
          {
            t: "p",
            text: "Semna автоматически ищет драйвер по путям ниже. Публичного установщика, который кладёт драйвер ACOS5 в /usr/local/lib, мы не нашли, поэтому проверьте на официальной странице ACS, куда он устанавливается. Последний путь используется, только если установлен MoldSign:",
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
            text: "Найденный автоматически драйвер загружается, только если ни файл, ни папки над ним не может изменить ваша учётная запись. У администратора папка /Applications доступна для записи, поэтому копия из MoldSign сама не загрузится. Если ACS выпустит новый драйвер в другом месте, его можно добавить в настройках кнопкой `Добавить драйвер…`, но только если он от производителя.",
          },
        ],
      },
      {
        id: "proverka-v-semna",
        h: "Что Semna показывает для CryptoMate64",
        blocks: [
          {
            t: "steps",
            items: [
              "Откройте Semna и нажмите ⌘, чтобы открыть настройки. С экрана `Токен` можно также нажать `Проверить драйверы`.",
              "Перейдите на вкладку `Драйверы`.",
              "Найдите строку ACS CryptoMate (ACOS5) с файлом libacos5pkcs11.dylib и посмотрите состояние справа.",
            ],
          },
          {
            t: "list",
            items: [
              "`x86_64` с пометкой `Нет версии для Apple Silicon (…). Токены с этим драйвером не работают нативно.`: Semna нашла драйвер, но он только для Intel.",
              "`Не найден`: драйвера ACOS5 нет ни по одному из путей выше.",
              "`Готов`: драйвер загружен, значит у вас версия для Apple Silicon. Рядом указаны версия PKCS#11 и число слотов.",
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
        id: "chto-delat",
        h: "Что делать, если у вас CryptoMate64 и Mac с Apple Silicon",
        blocks: [
          {
            t: "list",
            items: [
              "Спросите ACS, есть ли драйвер ACOS5 для macOS на Apple Silicon.",
              "Спросите STISC, какие есть варианты подписи на Mac с вашим сертификатом.",
              "Следите за страницей [Драйверы](@drivers): когда появится драйвер для Apple Silicon, мы добавим его туда, а Semna покажет его в состоянии `Готов`.",
              "Если у вас есть и другой токен, посмотрите его страницу, например [SafeNet eToken](@devices/safenet-etoken): у его драйвера есть вариант для Apple Silicon.",
            ],
          },
          {
            t: "p",
            text: "Когда драйвер в состоянии `Готов`, подпись работает как с любым токеном: откройте `Подписать`, перетащите документ, нажмите `Подписать` и введите PIN-код, который передаётся только токену. Установка Semna описана в [инструкции по установке на Mac](@guides/install-mac).",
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
              "**Токен не появляется в Semna.** С драйвером только для Intel так и должно быть. Проверьте состояние на вкладке `Драйверы`. Другие причины в статье [токен не определяется на Mac](@troubleshooting/token-not-detected-mac).",
              "**Сайт не находит сертификат.** Без загружаемого драйвера сайты тоже не могут прочитать сертификат через Semna. См. [сертификат не найден](@troubleshooting/no-certificate-found).",
              "**Вы установили acsccid, но ничего не изменилось.** acsccid это только драйвер считывателя. Semna нужен драйвер PKCS#11 ACOS5.",
              "**Вы нашли драйвер ACOS5 для Apple Silicon.** Сообщите на [GitHub](https://github.com/Byteet/semna/issues), откуда он, чтобы мы обновили страницу.",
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
        q: "Работает ли CryptoMate64 с Semna на Apple Silicon?",
        a: "Только если ACS выпустит драйвер ACOS5 для Apple Silicon, поэтому проверьте на официальной странице ACS. Драйвер только для Intel Semna показывает на вкладке `Драйверы` с состоянием `x86_64` и пометкой `Нет версии для Apple Silicon`.",
      },
      {
        q: "Можно ли запустить Semna через Rosetta, чтобы использовать драйвер для Intel?",
        a: "Нет. Semna создана только для Apple Silicon. К тому же Apple постепенно отказывается от Rosetta в будущих версиях macOS.",
      },
      {
        q: "Поможет ли программа acsccid со страницы STISC?",
        a: "Это драйвер считывателя PC/SC, а не драйвер подписи. Без драйвера PKCS#11 ACOS5 для Apple Silicon Semna не сможет подписывать этим токеном.",
      },
    ],
    howTo: false,
  },
  en: {
    slug: "cryptomate64-mac",
    title: "CryptoMate64 token on Mac (Apple Silicon): driver and signing",
    metaTitle: "CryptoMate64 on Mac (Apple Silicon): driver and signing",
    description:
      "The ACS CryptoMate64 token on an Apple Silicon Mac: the ACOS5 driver, why there is no native build, what Semna shows and what you can do next.",
    lede:
      "The ACS CryptoMate64 needs the ACOS5 driver, libacos5pkcs11.dylib. On an Apple Silicon Mac, the token can work in Semna only if the manufacturer provides an Apple Silicon version of the driver. Check ACS's official page for one.",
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
        h: "The ACOS5 driver for CryptoMate64 and Apple Silicon",
        blocks: [
          {
            t: "p",
            text: "Semna signs through the manufacturer's PKCS#11 driver. For the CryptoMate64 this is libacos5pkcs11.dylib, the ACOS5 driver from ACS. The copy shipped with MoldSign appears to contain code for Intel processors only, and a native Apple Silicon app such as Semna cannot load such a file. The manufacturer has not confirmed this, so check ACS's official page.",
          },
          { t: "driver", device: "cryptomate64" },
          {
            t: "p",
            text: "For macOS, STISC offers only the acsccid program for the CryptoMate64, which is the PC/SC reader driver, not a PKCS#11 driver. With it macOS sees the device, but Semna still has nothing to sign through. We found no public installer that puts an Apple Silicon ACOS5 driver on a Mac.",
          },
          {
            t: "note",
            tone: "info",
            text: "In short: on an Apple Silicon Mac, the CryptoMate64 works in Semna only if ACS publishes an ACOS5 driver for Apple Silicon. Until then, Semna tells you plainly why the token cannot be used instead of showing a load error.",
          },
        ],
      },
      {
        id: "install-location",
        h: "Where the libacos5pkcs11 driver installs",
        blocks: [
          {
            t: "p",
            text: "Semna automatically looks for the driver in the places below. We found no public installer that puts the ACOS5 driver in /usr/local/lib, so check ACS's official page for where it installs. The last path is used only if MoldSign is installed:",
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
            text: "A driver found automatically is loaded only if neither the file nor any folder above it can be changed by your user account. On an administrator account /Applications is writable, so the copy inside MoldSign is not loaded by itself. If ACS publishes a new driver somewhere else, you can add it in Settings with `Add a driver…`, but only if it comes from the manufacturer.",
          },
        ],
      },
      {
        id: "check-in-semna",
        h: "What Semna shows for a CryptoMate64",
        blocks: [
          {
            t: "steps",
            items: [
              "Open Semna and press ⌘, to open Settings. From the `Token` screen you can also use the `Check drivers` button.",
              "Choose the `Drivers` tab.",
              "Find the ACS CryptoMate (ACOS5) row with the libacos5pkcs11.dylib file and read the status on the right.",
            ],
          },
          {
            t: "list",
            items: [
              "`x86_64` with the note \"No Apple Silicon version (…). Tokens that need it cannot work natively.\": Semna found the driver, but it is Intel only.",
              "`Not found`: there is no ACOS5 driver in any of the paths above.",
              "`Ready`: the driver loaded, so you have an Apple Silicon version. Next to it you see the PKCS#11 version and the number of slots.",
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
        id: "what-you-can-do",
        h: "What to do with a CryptoMate64 and an Apple Silicon Mac",
        blocks: [
          {
            t: "list",
            items: [
              "Ask ACS whether it has an ACOS5 driver for macOS on Apple Silicon.",
              "Ask STISC which options you have for signing on a Mac with your certificate.",
              "Keep an eye on the [Drivers](@drivers) page: when an Apple Silicon driver appears we list it there, and Semna will show it as `Ready`.",
              "If you also have another token, see its page, for example [SafeNet eToken](@devices/safenet-etoken), whose driver has an Apple Silicon version.",
            ],
          },
          {
            t: "p",
            text: "Once the driver is `Ready`, signing works as with any token: open `Sign`, drop the document, click `Sign` and enter your PIN, which goes only to the token. Installing Semna is covered in the [Mac install guide](@guides/install-mac).",
          },
        ],
      },
      {
        id: "common-problems",
        h: "Common CryptoMate64 problems on a Mac",
        blocks: [
          {
            t: "list",
            items: [
              "**The token does not appear in Semna.** With an Intel-only driver this is the expected result. Check the status under `Drivers`. For other causes, see [token not detected on Mac](@troubleshooting/token-not-detected-mac).",
              "**A website cannot find the certificate.** Without a driver that loads, websites cannot read the certificate through Semna either. See [no certificate found](@troubleshooting/no-certificate-found).",
              "**You installed acsccid and nothing changed.** acsccid is only the reader driver. Semna needs the ACOS5 PKCS#11 driver.",
              "**You found an ACOS5 driver for Apple Silicon.** Tell us on [GitHub](https://github.com/Byteet/semna/issues) where it comes from, so we can update this page.",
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
        q: "Does the CryptoMate64 work with Semna on Apple Silicon?",
        a: "Only if ACS provides an ACOS5 driver for Apple Silicon, so check ACS's official page. Semna shows an Intel-only driver under `Drivers` with the status `x86_64` and the note \"No Apple Silicon version\".",
      },
      {
        q: "Can I run Semna through Rosetta to use the Intel driver?",
        a: "No. Semna is built for Apple Silicon only. Apple is also phasing out Rosetta in future versions of macOS.",
      },
      {
        q: "Does the acsccid program on STISC's page help?",
        a: "It is the PC/SC reader driver, not the signing driver. Without an ACOS5 PKCS#11 driver for Apple Silicon, Semna cannot sign with this token.",
      },
    ],
    howTo: false,
  },
};

export default article;
