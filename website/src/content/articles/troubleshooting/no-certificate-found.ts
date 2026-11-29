import type { ArticleSet } from "../../types";

const ERROR_TEXT = "Nu s-a găsit niciun certificat! Verificați dacă ați inserat cardul sau token-ul…";

const article: ArticleSet = {
  id: "no-certificate-found",
  updated: "2026-11-28",
  related: [
    "troubleshooting/token-not-detected-mac",
    "troubleshooting/moldsign-server-not-working",
    "troubleshooting/msign-unknown-error",
    "guides/install-mac",
    "guides/msign-mac",
  ],
  ro: {
    slug: "nu-s-a-gasit-niciun-certificat",
    title: "„Nu s-a găsit niciun certificat!” pe Mac: cauze și soluții",
    metaTitle: "Nu s-a găsit niciun certificat pe Mac: ce faci",
    description:
      "Vezi „Nu s-a găsit niciun certificat!” când semnezi pe Mac? Cauze: token nevăzut, driver lipsă sau fără versiune pentru Apple Silicon, certificat expirat.",
    lede:
      "Mesajul apare când programul care trebuie să semneze nu găsește pe token niciun certificat pe care să-l poată folosi. De cele mai multe ori tokenul e în regulă, doar că Mac-ul nu-l vede sau driverul lipsește.",
    sections: [
      {
        id: "ce-inseamna",
        h: "Ce înseamnă „Nu s-a găsit niciun certificat!”",
        blocks: [
          { t: "error", text: ERROR_TEXT },
          {
            t: "p",
            text: "Vezi acest mesaj de obicei când semnezi pe un site precum msign.gov.md sau în MoldSign. Programul a căutat certificatul tău prin driverul tokenului și n-a primit nimic înapoi. Asta nu înseamnă că certificatul a dispărut de pe token. Înseamnă că o verigă dintre token și program lipsește.",
          },
          {
            t: "p",
            text: "Mesajul este același pentru cauze foarte diferite, așa că verifici pe rând, de la cea mai simplă.",
          },
        ],
      },
      {
        id: "cauze",
        h: "Cauze frecvente pe Mac",
        blocks: [
          {
            t: "list",
            items: [
              "**Tokenul nu e introdus sau Mac-ul nu-l vede.** Adaptoarele USB-C, hub-urile și stațiile de andocare pot face ca tokenul să nu apară deloc. Pe laptopurile cu Apple Silicon, macOS poate cere permisiunea de a conecta un accesoriu nou. Detalii în [tokenul nu e detectat pe Mac](@troubleshooting/token-not-detected-mac).",
              "**Driverul lipsește sau nu e cel potrivit.** Fiecare model de token are driverul producătorului său. Un driver pentru alt model nu vede tokenul tău. Lista pe modele este pe pagina cu [driverele](@drivers).",
              "**Driverul nu are versiune pentru Apple Silicon.** Pe un Mac cu cip M, un program nativ nu poate încărca un driver făcut doar pentru Intel. Tokenul e introdus, driverul e instalat, dar certificatul tot nu apare.",
              "**Cititorul de carduri.** Dacă certificatul e pe un card introdus într-un cititor, cititorul trebuie să fie recunoscut de macOS și cardul introdus corect.",
              "**Certificatul a expirat.** Un certificat expirat nu mai poate crea semnături valabile, iar unele programe nu-l mai oferă deloc la semnare.",
              "**MoldSign Server nu rulează.** Pe site-uri, semnarea trece prin serviciul local. Dacă acesta nu pornește sau nu vede tokenul, site-ul nu primește niciun certificat. Vezi [MoldSign Server nu funcționează](@troubleshooting/moldsign-server-not-working).",
            ],
          },
        ],
      },
      {
        id: "ce-verifici",
        h: "Ce verifici, în această ordine",
        blocks: [
          {
            t: "steps",
            items: [
              "Scoate tokenul și introdu-l din nou, direct în Mac sau printr-un adaptor simplu USB-C, fără hub. Dacă macOS întreabă dacă permiți conectarea accesoriului, alege să-l permiți.",
              "Verifică ce model de token ai și dacă ai instalat driverul pentru el din sursa oficială a producătorului. Pagina cu [driverele](@drivers) îți arată ce driver îi trebuie fiecărui model.",
              "Verifică dacă driverul are versiune pentru Apple Silicon. În Semna, Setări, **Drivere** îți arată asta pentru fiecare driver găsit.",
              "Verifică data de expirare a certificatului. În Semna o vezi pe cardul din panoul tokenului (apasă cipul tokenului din bara de instrumente), la **Valabil până la**.",
              "Dacă semnezi pe un site, verifică dacă serviciul local rulează: MoldSign Server sau Semna cu semnarea pe site-uri pornită.",
              "Reîncarcă pagina site-ului și încearcă din nou.",
            ],
          },
        ],
      },
      {
        id: "ce-arata-semna",
        h: "Ce îți arată Semna în locul acestui mesaj",
        blocks: [
          {
            t: "p",
            text: "Semna nu folosește un singur mesaj pentru toate cauzele. Îți spune ce verigă lipsește:",
          },
          {
            t: "list",
            items: [
              "**„Conectați tokenul”**, cu textul „Introduceți tokenul USB sau cititorul de carduri. Semna îl găsește în câteva secunde.” Mac-ul nu vede niciun token. Butonul **Verifică driverele** deschide setările cu driverele.",
              "**„Nu s-a găsit niciun driver de token”**: pe Mac nu e instalat niciun driver. Semna nu include drivere, deci îl instalezi pe cel al producătorului tokenului tău.",
              "**„Fără versiune pentru Apple Silicon (x86_64). Acest driver funcționează când Semna rulează pe un Mac cu Intel.”** Driverul există, dar e făcut doar pentru Intel. Pe un Mac cu Apple Silicon ai nevoie de o versiune nouă de la producător.",
              "**„Nu s-au găsit certificate pe acest token.”** Tokenul e văzut și driverul merge, dar pe token nu e niciun certificat. În acest caz te adresezi la STISC.",
              "**„Acest certificat a expirat și nu mai poate crea semnături valabile.”** Certificatul e acolo, dar nu mai e valabil. Reînnoirea se face prin STISC.",
            ],
          },
          {
            t: "p",
            text: "Pentru semnarea pe site-uri, Semna răspunde pe aceeași adresă locală ca MoldSign Server. Pașii sunt în [ghidul pentru msign pe Mac](@guides/msign-mac), iar instalarea în [ghidul de instalare](@guides/install-mac).",
          },
        ],
      },
      {
        id: "pasi-urmatori",
        h: "Dacă mesajul rămâne",
        blocks: [
          {
            t: "list",
            items: [
              "Tokenul nu apare deloc: urmează [tokenul nu e detectat pe Mac](@troubleshooting/token-not-detected-mac).",
              "Tokenul apare, dar site-ul tot nu-l vede: urmează [MoldSign Server nu funcționează](@troubleshooting/moldsign-server-not-working).",
              "Certificatul apare, dar semnarea pe msign se oprește cu o eroare: vezi [Eroare necunoscută pe msign](@troubleshooting/msign-unknown-error).",
              "Ai încercat tot cu Semna și nu merge: copiază raportul din Setări, **Drivere** și deschide o problemă pe [GitHub](https://github.com/Byteet/semna/issues).",
            ],
          },
        ],
      },
    ],
    faq: [
      {
        q: "Mesajul înseamnă că certificatul meu a fost șters?",
        a: "De obicei nu. Mesajul spune doar că programul n-a găsit un certificat pe care să-l poată folosi. Cel mai des, tokenul nu e văzut sau driverul lipsește.",
      },
      {
        q: "Am instalat driverul, dar mesajul rămâne. De ce?",
        a: "Driverul poate fi pentru alt model de token sau poate fi făcut doar pentru Intel. În Semna, Setări, Drivere vezi pentru fiecare driver dacă e pregătit sau dacă nu are versiune pentru Apple Silicon.",
      },
      {
        q: "Semna include driverele pentru tokenuri?",
        a: "Nu. Instalezi driverul de la producătorul tokenului, din sursa oficială. Pagina cu driverele de pe acest site îți arată care e driverul pentru modelul tău.",
      },
      {
        q: "Poate Semna să reînnoiască un certificat expirat?",
        a: "Nu. Semna te avertizează înainte de expirare și te trimite la STISC, care face reînnoirea.",
      },
    ],
    howTo: true,
  },
  ru: {
    slug: "sertifikat-ne-najden",
    title: "Сертификат не найден на Mac: «Nu s-a găsit niciun certificat!»",
    metaTitle: "Сертификат не найден на Mac: причины и решения",
    description:
      "Видите «Nu s-a găsit niciun certificat!» при подписи на Mac? Причины: токен не виден, нет драйвера, нет версии для Apple Silicon, истёк сертификат. Что делать.",
    lede:
      "Это сообщение появляется, когда программа, которая должна подписать, не находит на токене ни одного подходящего сертификата. Чаще всего с токеном всё в порядке, просто Mac его не видит или нет драйвера.",
    sections: [
      {
        id: "chto-oznachaet",
        h: "Что означает «Nu s-a găsit niciun certificat!»",
        blocks: [
          { t: "error", text: ERROR_TEXT },
          {
            t: "p",
            text: "Сообщение показывается на румынском. Перевод: «Сертификат не найден! Проверьте, вставили ли вы карту или токен…».",
          },
          {
            t: "p",
            text: "Обычно вы видите его, когда подписываете на сайте вроде msign.gov.md или в MoldSign. Программа искала ваш сертификат через драйвер токена и ничего не получила. Это не значит, что сертификат пропал с токена. Это значит, что не хватает одного звена между токеном и программой.",
          },
          {
            t: "p",
            text: "У одного и того же сообщения очень разные причины, поэтому проверяйте их по очереди, начиная с самой простой.",
          },
        ],
      },
      {
        id: "prichiny",
        h: "Частые причины на Mac",
        blocks: [
          {
            t: "list",
            items: [
              "**Токен не вставлен или Mac его не видит.** Из-за переходников USB-C, хабов и док-станций токен может вообще не появиться. На ноутбуках с Apple Silicon macOS может спросить разрешение на подключение нового аксессуара. Подробнее в статье [токен не виден на Mac](@troubleshooting/token-not-detected-mac).",
              "**Нет драйвера или он не тот.** У каждой модели токена свой драйвер от производителя. Драйвер для другой модели ваш токен не увидит. Список по моделям есть на странице [драйверов](@drivers).",
              "**У драйвера нет версии для Apple Silicon.** На Mac с чипом M нативная программа не может загрузить драйвер, собранный только для Intel. Токен вставлен, драйвер установлен, а сертификата всё равно нет.",
              "**Кардридер.** Если сертификат на карте в считывателе, считыватель должен распознаваться macOS, а карта должна быть вставлена правильно.",
              "**Срок сертификата истёк.** Просроченный сертификат больше не создаёт действительных подписей, и некоторые программы вообще не предлагают его для подписи.",
              "**MoldSign Server не запущен.** На сайтах подпись идёт через локальную службу. Если она не запускается или не видит токен, сайт не получает сертификата. См. [MoldSign Server не работает](@troubleshooting/moldsign-server-not-working).",
            ],
          },
        ],
      },
      {
        id: "chto-proverit",
        h: "Что проверить, по порядку",
        blocks: [
          {
            t: "steps",
            items: [
              "Выньте токен и вставьте снова, прямо в Mac или через простой переходник USB-C, без хаба. Если macOS спрашивает, разрешить ли подключение аксессуара, разрешите.",
              "Уточните модель токена и проверьте, что для неё установлен драйвер из официального источника производителя. Страница [драйверов](@drivers) показывает, какой драйвер нужен каждой модели.",
              "Проверьте, есть ли у драйвера версия для Apple Silicon. В Semna это видно в настройках, раздел **Драйверы**, для каждого найденного драйвера.",
              "Проверьте срок действия сертификата. В Semna он указан на карточке в панели токена (нажмите кнопку токена на панели инструментов), в строке **Действителен до**.",
              "Если вы подписываете на сайте, проверьте, что работает локальная служба: MoldSign Server или Semna с включённой подписью на сайтах.",
              "Обновите страницу сайта и попробуйте снова.",
            ],
          },
        ],
      },
      {
        id: "chto-pokazyvaet-semna",
        h: "Что показывает Semna вместо этого сообщения",
        blocks: [
          {
            t: "p",
            text: "Semna не сводит все причины к одному сообщению. Она говорит, какого звена не хватает:",
          },
          {
            t: "list",
            items: [
              "**«Подключите токен»** с текстом «Вставьте USB-токен или кардридер. Semna найдёт его за несколько секунд.» Mac не видит ни одного токена. Кнопка **Проверить драйверы** открывает настройки драйверов.",
              "**«Драйверы токенов не найдены»**: на Mac не установлено ни одного драйвера. Semna не содержит драйверов, поэтому установите драйвер производителя вашего токена.",
              "**«Нет версии для Apple Silicon (x86_64). Этот драйвер работает, когда Semna запущена на Mac с Intel.»** Драйвер есть, но собран только для Intel. На Mac с Apple Silicon нужна новая версия от производителя.",
              "**«На этом токене нет сертификатов.»** Токен виден, драйвер работает, но сертификата на токене нет. В этом случае обращайтесь в STISC.",
              "**«Срок сертификата истёк, он больше не создаёт действительных подписей.»** Сертификат на месте, но больше не действителен. Продление делает STISC.",
            ],
          },
          {
            t: "p",
            text: "Для подписи на сайтах Semna отвечает по тому же локальному адресу, что и MoldSign Server. Шаги описаны в [инструкции для msign на Mac](@guides/msign-mac), установка в [инструкции по установке](@guides/install-mac).",
          },
        ],
      },
      {
        id: "dalshe",
        h: "Если сообщение не исчезает",
        blocks: [
          {
            t: "list",
            items: [
              "Токен вообще не появляется: см. [токен не виден на Mac](@troubleshooting/token-not-detected-mac).",
              "Токен виден, но сайт его не находит: см. [MoldSign Server не работает](@troubleshooting/moldsign-server-not-working).",
              "Сертификат виден, но подпись на msign обрывается ошибкой: см. [неизвестная ошибка на msign](@troubleshooting/msign-unknown-error).",
              "Вы всё проверили в Semna, а не работает: скопируйте отчёт в настройках, раздел **Драйверы**, и создайте обращение на [GitHub](https://github.com/Byteet/semna/issues).",
            ],
          },
        ],
      },
    ],
    faq: [
      {
        q: "Это сообщение значит, что мой сертификат удалён?",
        a: "Обычно нет. Сообщение говорит лишь о том, что программа не нашла сертификат, которым может воспользоваться. Чаще всего токен не виден или нет драйвера.",
      },
      {
        q: "Драйвер установлен, а сообщение остаётся. Почему?",
        a: "Драйвер может быть для другой модели токена или собран только для Intel. В Semna в настройках, раздел «Драйверы», видно для каждого драйвера, готов ли он и есть ли у него версия для Apple Silicon.",
      },
      {
        q: "Semna содержит драйверы для токенов?",
        a: "Нет. Драйвер устанавливается от производителя токена из официального источника. Страница драйверов на этом сайте показывает, какой драйвер нужен вашей модели.",
      },
      {
        q: "Может ли Semna продлить просроченный сертификат?",
        a: "Нет. Semna предупреждает заранее об окончании срока и направляет в STISC, где сертификат продлевают.",
      },
    ],
    howTo: true,
  },
  en: {
    slug: "no-certificate-found",
    title: "\"Nu s-a găsit niciun certificat!\" (no certificate found) on a Mac",
    metaTitle: "No certificate found on a Mac: causes and fixes",
    description:
      "Seeing \"Nu s-a găsit niciun certificat!\" when you sign on a Mac? Causes: token not seen, missing driver, no Apple Silicon version, expired certificate. Fixes.",
    lede:
      "This message appears when the program that should sign finds no usable certificate on your token. Most of the time the token is fine and the Mac simply can't see it, or the driver is missing.",
    sections: [
      {
        id: "what-it-means",
        h: "What \"Nu s-a găsit niciun certificat!\" means",
        blocks: [
          { t: "error", text: ERROR_TEXT },
          {
            t: "p",
            text: "The message is shown in Romanian. In English it reads: \"No certificate found! Check that you have inserted the card or token…\".",
          },
          {
            t: "p",
            text: "You usually see it when signing on a site such as msign.gov.md or in MoldSign. The program looked for your certificate through the token driver and got nothing back. That doesn't mean the certificate has gone from the token. It means a link between the token and the program is missing.",
          },
          {
            t: "p",
            text: "The same message covers very different causes, so check them one at a time, starting with the simplest.",
          },
        ],
      },
      {
        id: "causes",
        h: "Common causes on a Mac",
        blocks: [
          {
            t: "list",
            items: [
              "**The token isn't plugged in, or the Mac can't see it.** USB-C adapters, hubs and docks can keep the token from showing up at all. On Apple Silicon laptops, macOS may ask permission to connect a new accessory. More in [token not detected on a Mac](@troubleshooting/token-not-detected-mac).",
              "**The driver is missing or wrong.** Each token model has its manufacturer's driver. A driver for another model won't see your token. The list by model is on the [drivers](@drivers) page.",
              "**The driver has no Apple Silicon version.** On a Mac with an M chip, a native program can't load a driver built only for Intel. The token is plugged in and the driver installed, yet the certificate still doesn't appear.",
              "**The card reader.** If the certificate is on a card in a reader, macOS must recognise the reader and the card must be inserted correctly.",
              "**The certificate has expired.** An expired certificate can no longer create valid signatures, and some programs stop offering it for signing at all.",
              "**MoldSign Server isn't running.** On websites, signing goes through the local service. If it doesn't start or can't see the token, the site receives no certificate. See [MoldSign Server not working](@troubleshooting/moldsign-server-not-working).",
            ],
          },
        ],
      },
      {
        id: "what-to-check",
        h: "What to check, in this order",
        blocks: [
          {
            t: "steps",
            items: [
              "Unplug the token and plug it back in, straight into the Mac or through a simple USB-C adapter, without a hub. If macOS asks whether to allow the accessory to connect, allow it.",
              "Find out which token model you have and check that its driver is installed from the manufacturer's official source. The [drivers](@drivers) page shows which driver each model needs.",
              "Check that the driver has an Apple Silicon version. In Semna, Settings, **Drivers** shows this for every driver it finds.",
              "Check the certificate's expiry date. In Semna it is on the card in the token panel (click the token chip in the toolbar), next to **Valid until**.",
              "If you are signing on a website, check that the local service is running: MoldSign Server, or Semna with website signing turned on.",
              "Reload the site's page and try again.",
            ],
          },
        ],
      },
      {
        id: "what-semna-shows",
        h: "What Semna shows instead of this message",
        blocks: [
          {
            t: "p",
            text: "Semna doesn't use one message for every cause. It tells you which link is missing:",
          },
          {
            t: "list",
            items: [
              "**\"Connect your token\"**, with \"Plug in your USB token or card reader. Semna finds it within a few seconds.\" The Mac sees no token at all. The **Check drivers** button opens the driver settings.",
              "**\"No token drivers found\"**: no driver is installed on the Mac. Semna doesn't include drivers, so install the one from your token's manufacturer.",
              "**\"No Apple Silicon version (x86_64). This driver works when Semna runs on an Intel Mac.\"** The driver exists but is built only for Intel. On an Apple Silicon Mac you need a newer version from the manufacturer.",
              "**\"No certificates were found on this token.\"** The token is seen and the driver works, but the token holds no certificate. Contact STISC in that case.",
              "**\"This certificate has expired and can no longer create valid signatures.\"** The certificate is there but no longer valid. Renewal is done through STISC.",
            ],
          },
          {
            t: "p",
            text: "For website signing, Semna answers on the same local address as MoldSign Server. The steps are in the [msign on a Mac guide](@guides/msign-mac), and installation in the [install guide](@guides/install-mac).",
          },
        ],
      },
      {
        id: "next-steps",
        h: "If the message doesn't go away",
        blocks: [
          {
            t: "list",
            items: [
              "The token doesn't show up at all: follow [token not detected on a Mac](@troubleshooting/token-not-detected-mac).",
              "The token shows up but the site still can't see it: follow [MoldSign Server not working](@troubleshooting/moldsign-server-not-working).",
              "The certificate shows up but signing on msign stops with an error: see [unknown error on msign](@troubleshooting/msign-unknown-error).",
              "You tried everything with Semna and it still fails: copy the report from Settings, **Drivers** and open an issue on [GitHub](https://github.com/Byteet/semna/issues).",
            ],
          },
        ],
      },
    ],
    faq: [
      {
        q: "Does the message mean my certificate was deleted?",
        a: "Usually not. It only says the program found no certificate it could use. Most often the token isn't seen or the driver is missing.",
      },
      {
        q: "I installed the driver but the message stays. Why?",
        a: "The driver may be for another token model, or built only for Intel. In Semna, Settings, Drivers shows for each driver whether it is ready or has no Apple Silicon version.",
      },
      {
        q: "Does Semna include token drivers?",
        a: "No. You install the driver from the token's manufacturer, from its official source. The drivers page on this site shows which driver your model needs.",
      },
      {
        q: "Can Semna renew an expired certificate?",
        a: "No. Semna warns you before the certificate expires and points you to STISC, which does the renewal.",
      },
    ],
    howTo: true,
  },
};

export default article;
