import type { ArticleSet } from "../../types";

const article: ArticleSet = {
  id: "install-mac",
  updated: "2026-11-28",
  related: [
    "guides/sign-pdf-mac",
    "guides/msign-mac",
    "troubleshooting/token-not-detected-mac",
    "guides/pin-puk",
  ],
  ro: {
    slug: "instalare-mac",
    title: "Instalare Semna pe Mac: de la descărcare la primul token conectat",
    metaTitle: "Cum instalezi Semna pe Mac pentru tokenul MoldSign",
    description:
      "Instalezi Semna pe un Mac cu macOS 15 sau mai nou, Apple Silicon sau Intel: descărcare, Gatekeeper, driverul tokenului USB, conectarea tokenului și MoldSign.",
    lede:
      "Semna se instalează ca orice aplicație Mac: o copiezi în Aplicații, o deschizi o dată prin Gatekeeper, instalezi driverul tokenului de la producător și conectezi tokenul. Mai jos ai pașii în ordine, plus ce faci dacă ai deja MoldSign.",
    howTo: true,
    sections: [
      {
        id: "cerinte",
        h: "Cerințe: macOS 15 sau mai nou, pe Apple Silicon sau Intel",
        blocks: [
          { t: "p", text: "Semna rulează pe macOS 15 sau mai nou, pe Mac-uri cu Apple Silicon și cu Intel. Este o aplicație universală, cu cod nativ pentru ambele procesoare." },
          {
            t: "p",
            text: "Aplicația nu are nevoie de Java și nici de Rosetta. Pe cel mai nou macOS folosește aspectul Liquid Glass al sistemului, iar pe versiunile mai vechi arată la fel de clar.",
          },
          {
            t: "list",
            items: [
              "**macOS 15 sau mai nou.** Versiunea o vezi în meniul Apple, la Despre acest Mac.",
              "**Un Mac cu Apple Silicon sau cu Intel.** Driverul tokenului trebuie să aibă varianta pentru procesorul Mac-ului tău.",
              "**Tokenul USB** emis pentru MoldSign de STISC, cu un certificat valabil. Semna acceptă doar chei RSA.",
              "**Driverul tokenului**, instalat de la producătorul lui. Semna nu include drivere.",
              "**Codul PIN** al tokenului.",
            ],
          },
        ],
      },
      {
        id: "descarcare",
        h: "Descarcă Semna pentru Mac de pe GitHub",
        blocks: [
          {
            t: "p",
            text: "Semna este gratuită și open source, sub licența MIT, și se publică pe GitHub la [github.com/Byteet/semna/releases](https://github.com/Byteet/semna/releases).",
          },
          {
            t: "note",
            tone: "caution",
            text: "Prima versiune notarizată de Apple nu a fost publicată încă. Până atunci, pagina de versiuni poate fi goală. Anunțul apare pe [pagina principală Semna](@home) și pe GitHub.",
          },
          {
            t: "p",
            text: "Dacă vrei să o folosești de acum, o poți compila din codul sursă. Ai nevoie de Xcode 26 sau mai nou. În dosarul proiectului rulezi în Terminal:",
          },
          { t: "code", text: "./scripts/build-app.sh" },
          {
            t: "p",
            text: "Scriptul produce aplicația în `build/Semna.app`. Restul detaliilor sunt în README-ul proiectului de pe GitHub.",
          },
          {
            t: "p",
            text: "Semna este un proiect independent, neafiliat la STISC. Codul este public, deci oricine îl poate verifica, iar aplicația este oferită ca atare.",
          },
        ],
      },
      {
        id: "gatekeeper",
        h: "Instalare pe Mac și prima deschidere prin Gatekeeper",
        blocks: [
          {
            t: "p",
            text: "La prima deschidere, macOS verifică aplicația și o poate bloca până îi dai voie din setările de securitate.",
          },
          {
            t: "steps",
            items: [
              "Deschide fișierul DMG descărcat și trage **Semna** în dosarul **Aplicații**.",
              "Deschide Semna din dosarul **Aplicații**.",
              "Dacă macOS spune că aplicația nu poate fi deschisă, închide mesajul.",
              "Deschide **Configurări sistem** (System Settings), apoi **Confidențialitate și securitate** (Privacy & Security).",
              "Derulează până la mesajul despre Semna și apasă **Deschide oricum** (Open Anyway). macOS îți poate cere parola contului.",
              "Deschide Semna din nou. De regulă, macOS nu mai întreabă la deschiderile următoare.",
            ],
          },
          {
            t: "p",
            text: "Dacă ai compilat Semna singur, aplicația este deja semnată pentru Mac-ul tău și o deschizi direct din `build/Semna.app` sau după ce o copiezi în **Aplicații**.",
          },
        ],
      },
      {
        id: "driver-token",
        h: "Instalează driverul tokenului USB pe Mac",
        blocks: [
          {
            t: "p",
            text: "Semna comunică cu tokenul prin driverul făcut de producătorul tokenului, iar acest driver îl instalezi tu, din sursa oficială.",
          },
          {
            t: "p",
            text: "Modelele de tokenuri și sursele oficiale de unde descarci driverul sunt pe pagina [Drivere](@drivers). Semna recunoaște driverele pentru:",
          },
          {
            t: "list",
            items: [
              "Feitian ePass2003 (biblioteca `libcastle`)",
              "SafeNet eToken, prin SafeNet Authentication Client (`libeTPkcs11`)",
              "Thales IDPrime",
              "bit4id (`libbit4xpki`)",
              "ACS ACOS5, de exemplu CryptoMate64 (`libacos5pkcs11`)",
            ],
          },
          {
            t: "p",
            text: "Semna caută driverele acolo unde le pun programele de instalare oficiale, deci de obicei nu trebuie să setezi nimic. Starea lor o vezi în setările Semna (Cmd+virgulă), la **Drivere**: **Pregătit** înseamnă că driverul a fost găsit și încărcat, **Negăsit** că nu este instalat.",
          },
          {
            t: "p",
            text: "Dacă Semna arată că un driver nu are versiune pentru Apple Silicon, acel driver funcționează doar pe un Mac cu Intel. Pe un Mac cu Apple Silicon verifică la producător dacă există o versiune mai nouă. Așa este, de exemplu, driverul ACS ACOS5 pentru CryptoMate64.",
          },
          {
            t: "note",
            tone: "caution",
            text: "Un driver rulează în interiorul Semna și vede PIN-ul pe care îl introduci. Instalează sau adaugă doar drivere de la producătorul tokenului.",
          },
        ],
      },
      {
        id: "conectare-token",
        h: "Conectează tokenul: Semna îl găsește în câteva secunde",
        blocks: [
          { t: "shot", state: "02-sign-notoken", alt: "Ecranul Semnează înainte de conectarea tokenului: în bara de instrumente scrie Niciun token, iar pe pânză apar Conectați tokenul și butonul Verifică driverele." },
          {
            t: "p",
            text: "Cu driverul instalat, introduci tokenul în Mac și Semna îl detectează singură, de obicei în câteva secunde.",
          },
          {
            t: "steps",
            items: [
              "Introdu tokenul USB, sau cititorul de carduri cu cardul, în Mac. Dacă Mac-ul are doar porturi USB-C și tokenul are mufă USB-A, folosește un adaptor.",
              "În dreapta barei de instrumente Semna, cipul tokenului arată numele tău și un punct verde. Apasă pe el.",
              "În panoul tokenului verifică numele titularului, certificatele și data de la **Valabil până la** de pe card.",
              "Tot acolo găsești **PIN și PUK**, cu **Schimbă PIN** și **Deblochează cu PUK**.",
            ],
          },
          {
            t: "p",
            text: "Dacă cipul arată **Niciun token** și panoul rămâne la **Conectați tokenul**, apasă **Verifică driverele** sau urmează ghidul [tokenul nu este detectat pe Mac](@troubleshooting/token-not-detected-mac).",
          },
          {
            t: "note",
            tone: "info",
            text: "PIN-ul ajunge doar la token. Implicit Semna nu îl ține minte, așa că îl introduci la fiecare semnare. Dacă vrei, în fereastra PIN bifezi **Ține minte PIN-ul pentru acest token**: PIN-ul rămâne doar în Keychain-ul acestui Mac, se deschide cu Touch ID sau cu parola de login și nu este trimis nicăieri.",
          },
        ],
      },
      {
        id: "moldsign-instalat",
        h: "Ai deja MoldSign pe Mac? Pot rămâne amândouă",
        blocks: [
          {
            t: "p",
            text: "Semna și MoldSign pot rămâne instalate pe același Mac, iar pentru semnarea și verificarea fișierelor le poți folosi pe oricare.",
          },
          {
            t: "p",
            text: "Diferența apare la site-uri. Site-uri precum msign.gov.md comunică cu aplicația locală prin adresa `https://localhost.cts.md:18443`, iar acolo poate răspunde o singură aplicație la un moment dat: MoldSign Server sau Semna.",
          },
          {
            t: "p",
            text: "Semnarea de pe site-uri este dezactivată implicit în Semna. Dacă vrei ca Semna să preia acest rol, activezi **Permite semnarea de pe site-uri** în **Site-uri**, iar butonul **Înlocuiește MoldSign Server** oprește serviciul MoldSign. Cât timp e înlocuit, nici MoldSign Desktop nu funcționează. Îl aduci înapoi oricând cu **Restaurează MoldSign Server**.",
          },
          {
            t: "p",
            text: "Pașii compleți pentru site-uri sunt în [ghidul MSign pe Mac](@guides/msign-mac).",
          },
        ],
      },
      {
        id: "setari-utile",
        h: "După instalare: actualizări, pornire cu tokenul, Finder și Shortcuts",
        blocks: [
          {
            t: "p",
            text: "Câteva opțiuni îți scurtează drumul. Toate sunt dezactivate implicit, în afară de verificarea actualizărilor, și le găsești în setările Semna (Cmd+virgulă).",
          },
          {
            t: "list",
            items: [
              "**Actualizări.** O dată pe zi, Semna întreabă semna.md care este cel mai nou număr de versiune. Nu se trimite nimic despre tine, tokenul sau documentele tale. O oprești la **General**, **Actualizări**, cu **Verifică automat dacă există actualizări**.",
              "**Deschide Semna când conectați un token sau un cititor de carduri.** La **General**, **Pornire**. Un mic asistent pornește odată cu Mac-ul, așteaptă tokenul și nu face nimic altceva. macOS îți poate cere să permiți Semna la Login Items.",
              "**Afișează documentele semnate în Spotlight.** La **General**. Se adaugă doar numele fișierului, data semnării și formatul, iar indexul rămâne pe Mac.",
              "**Copie a fiecărui fișier semnat.** La **Semnare**, alegi un dosar în care Semna pune o copie a fiecărui fișier semnat.",
            ],
          },
          {
            t: "p",
            text: "Fără să deschizi Semna, poți porni și din alte locuri. În Finder, clic dreapta pe un fișier, apoi **Acțiuni rapide** sau **Servicii**: **Semnează cu Semna** sau **Verifică cu Semna**. În aplicația Shortcuts ai acțiunile **Semnează cu Semna**, **Verifică semnăturile** și **Deschide istoricul semnăturilor**. Linkurile `semna://sign?file=…`, `semna://verify?file=…` și `semna://history` deschid ecranul potrivit. Niciuna dintre aceste căi nu semnează singură: verifici documentul în Semna și introduci PIN-ul.",
          },
        ],
      },
      {
        id: "limba",
        h: "Limba aplicației: română, rusă sau engleză",
        blocks: [
          {
            t: "p",
            text: "Semna pornește în limba sistemului dacă aceasta este româna sau rusa, altfel în engleză.",
          },
          {
            t: "p",
            text: "Schimbi limba oricând din setări, la **General**, **Limbă**, sau din pictograma Semna din bara de meniu, la **Limbă**. Textul se schimbă imediat, fără repornire, iar documentul la care lucrai rămâne deschis.",
          },
          {
            t: "p",
            text: "Gata de lucru? Continuă cu [semnarea unui PDF pe Mac](@guides/sign-pdf-mac).",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Semna este gratuită?",
        a: "Da. Semna este gratuită și open source, sub licența MIT, fără abonament.",
      },
      {
        q: "Funcționează pe un Mac cu procesor Intel?",
        a: "Da. Semna este universală și rulează pe macOS 15 sau mai nou, pe Mac-uri cu Intel și cu Apple Silicon.",
      },
      {
        q: "Trebuie să dezinstalez MoldSign?",
        a: "Nu. Cele două pot rămâne pe același Mac. Doar răspunsul către site-uri îl poate da o singură aplicație la un moment dat, iar Semna poate reporni MoldSign Server oricând cu Restaurează MoldSign Server.",
      },
      {
        q: "Semna include driverul tokenului?",
        a: "Nu. Instalezi driverul de la producătorul tokenului, din sursa oficială listată pe pagina Drivere, iar Semna îl găsește singură.",
      },
      {
        q: "De ce cere Semna PIN-ul la fiecare semnare?",
        a: "Pentru că implicit nu îl păstrează. PIN-ul ajunge doar la token. Dacă alegi Ține minte PIN-ul pentru acest token, el rămâne doar în Keychain-ul Mac-ului și îl folosești cu Touch ID.",
      },
    ],
  },
  ru: {
    slug: "ustanovka-mac",
    title: "Установка Semna на Mac: от загрузки до подключения токена",
    metaTitle: "Как установить Semna на Mac для токена MoldSign",
    description:
      "Установка Semna на Mac с macOS 15 и новее, Apple Silicon или Intel: загрузка, Gatekeeper, драйвер USB-токена, подключение токена и работа рядом с MoldSign.",
    lede:
      "Semna устанавливается как обычное приложение Mac: вы копируете его в папку **Программы**, один раз разрешаете запуск в Gatekeeper, ставите драйвер токена от производителя и подключаете токен. Ниже все шаги по порядку и что делать, если MoldSign уже установлен.",
    howTo: true,
    sections: [
      {
        id: "trebovaniya",
        h: "Требования: macOS 15 или новее, Apple Silicon или Intel",
        blocks: [
          { t: "p", text: "Semna работает на macOS 15 и новее, на Mac с Apple Silicon и с Intel. Это универсальное приложение с нативным кодом для обоих процессоров." },
          {
            t: "p",
            text: "Приложению не нужны ни Java, ни Rosetta. На новейшей macOS оно использует системный стиль Liquid Glass, а на более старых версиях выглядит так же аккуратно.",
          },
          {
            t: "list",
            items: [
              "**macOS 15 или новее.** Версию можно посмотреть в меню Apple, пункт **Об этом Mac**.",
              "**Mac с Apple Silicon или Intel.** У драйвера токена должна быть версия для процессора вашего Mac.",
              "**USB-токен**, выданный для MoldSign в STISC, с действующим сертификатом. Semna поддерживает только ключи RSA.",
              "**Драйвер токена** от его производителя. Semna драйверы не содержит.",
              "**PIN-код** токена.",
            ],
          },
        ],
      },
      {
        id: "zagruzka",
        h: "Скачать Semna для Mac с GitHub",
        blocks: [
          {
            t: "p",
            text: "Semna бесплатна, у неё открытый исходный код под лицензией MIT, а версии публикуются на GitHub: [github.com/Byteet/semna/releases](https://github.com/Byteet/semna/releases).",
          },
          {
            t: "note",
            tone: "caution",
            text: "Первая нотаризованная Apple версия ещё не вышла. До этого страница версий может быть пустой. Объявление появится на [главной странице Semna](@home) и на GitHub.",
          },
          {
            t: "p",
            text: "Если вы хотите пользоваться Semna уже сейчас, её можно собрать из исходного кода. Нужен Xcode 26 или новее. В папке проекта выполните в Терминале:",
          },
          { t: "code", text: "./scripts/build-app.sh" },
          {
            t: "p",
            text: "Скрипт собирает приложение в `build/Semna.app`. Подробности есть в README проекта на GitHub.",
          },
          {
            t: "p",
            text: "Semna является независимым проектом, не связанным со STISC. Код открыт, проверить его может любой, а приложение предоставляется как есть.",
          },
        ],
      },
      {
        id: "gatekeeper",
        h: "Установка на Mac и первый запуск через Gatekeeper",
        blocks: [
          {
            t: "p",
            text: "При первом запуске macOS проверяет приложение и может заблокировать его, пока вы не разрешите запуск в настройках безопасности.",
          },
          {
            t: "steps",
            items: [
              "Откройте скачанный файл DMG и перетащите **Semna** в папку **Программы**.",
              "Запустите Semna из папки **Программы**.",
              "Если macOS сообщает, что приложение нельзя открыть, закройте сообщение.",
              "Откройте **Системные настройки** (System Settings), затем **Конфиденциальность и безопасность** (Privacy & Security).",
              "Прокрутите до сообщения о Semna и нажмите кнопку разрешения запуска (Open Anyway). macOS может запросить пароль учётной записи.",
              "Снова откройте Semna. Обычно при следующих запусках macOS больше не спрашивает.",
            ],
          },
          {
            t: "p",
            text: "Если вы собрали Semna сами, приложение уже подписано для вашего Mac, и его можно открыть прямо из `build/Semna.app` или после копирования в **Программы**.",
          },
        ],
      },
      {
        id: "drajver-tokena",
        h: "Установите драйвер USB-токена на Mac",
        blocks: [
          {
            t: "p",
            text: "Semna работает с токеном через драйвер его производителя, и этот драйвер вы устанавливаете сами из официального источника.",
          },
          {
            t: "p",
            text: "Модели токенов и официальные источники драйверов перечислены на странице [Драйверы](@drivers). Semna распознаёт драйверы для:",
          },
          {
            t: "list",
            items: [
              "Feitian ePass2003 (библиотека `libcastle`)",
              "SafeNet eToken через SafeNet Authentication Client (`libeTPkcs11`)",
              "Thales IDPrime",
              "bit4id (`libbit4xpki`)",
              "ACS ACOS5, например CryptoMate64 (`libacos5pkcs11`)",
            ],
          },
          {
            t: "p",
            text: "Semna ищет драйверы там, куда их устанавливают официальные установщики, поэтому обычно ничего настраивать не нужно. Состояние драйверов видно в настройках Semna (Cmd+запятая) на вкладке **Драйверы**: **Готов** значит, что драйвер найден и загружен, **Не найден** значит, что он не установлен.",
          },
          {
            t: "p",
            text: "Если Semna сообщает, что у драйвера нет версии для Apple Silicon, этот драйвер работает только на Mac с Intel. На Mac с Apple Silicon уточните у производителя, есть ли более новая версия. Так обстоит дело, например, с драйвером ACS ACOS5 для CryptoMate64.",
          },
          {
            t: "note",
            tone: "caution",
            text: "Драйвер работает внутри Semna и видит вводимый PIN-код. Устанавливайте и добавляйте только драйверы от производителя токена.",
          },
        ],
      },
      {
        id: "podklyuchenie-tokena",
        h: "Подключите токен: Semna найдёт его за несколько секунд",
        blocks: [
          { t: "shot", state: "02-sign-notoken", alt: "Экран подписи до подключения токена: в панели инструментов написано, что токена нет, а на полотне видны приглашение подключить токен и кнопка проверки драйверов." },
          {
            t: "p",
            text: "Когда драйвер установлен, вы вставляете токен, и Semna сама его обнаруживает, обычно за несколько секунд.",
          },
          {
            t: "steps",
            items: [
              "Вставьте USB-токен или кардридер с картой в Mac. Если у Mac только порты USB-C, а у токена разъём USB-A, понадобится переходник.",
              "Справа на панели инструментов Semna кнопка токена показывает ваше имя и зелёную точку. Нажмите на неё.",
              "В панели токена проверьте имя владельца, сертификаты и дату **Действителен до** на карточке.",
              "Там же находится раздел **PIN и PUK** с кнопками **Сменить PIN** и **Разблокировать PUK**.",
            ],
          },
          {
            t: "p",
            text: "Если на кнопке написано **Нет токена**, а панель остаётся на **Подключите токен**, нажмите **Проверить драйверы** или откройте руководство [токен не определяется на Mac](@troubleshooting/token-not-detected-mac).",
          },
          {
            t: "note",
            tone: "info",
            text: "PIN передаётся только токену. По умолчанию Semna его не запоминает, поэтому вы вводите его при каждой подписи. При желании в окне ввода PIN отметьте **Запомнить PIN для этого токена**: PIN хранится только в Связке ключей этого Mac, открывается по Touch ID или паролю входа и никуда не передаётся.",
          },
        ],
      },
      {
        id: "moldsign-ustanovlen",
        h: "MoldSign уже установлен на Mac? Они могут работать рядом",
        blocks: [
          {
            t: "p",
            text: "Semna и MoldSign могут оставаться на одном Mac, и для подписи и проверки файлов можно пользоваться любым из них.",
          },
          {
            t: "p",
            text: "Разница появляется на сайтах. Такие сайты, как msign.gov.md, обращаются к локальному приложению по адресу `https://localhost.cts.md:18443`, и отвечать там может только одно приложение: MoldSign Server или Semna.",
          },
          {
            t: "p",
            text: "Подпись с сайтов в Semna по умолчанию выключена. Чтобы эту роль взяла Semna, включите **Разрешить подпись с сайтов** в разделе **Сайты**, а кнопка **Заменить MoldSign Server** остановит службу MoldSign. Пока служба заменена, MoldSign Desktop тоже не работает. Вернуть её можно в любой момент кнопкой **Восстановить MoldSign Server**.",
          },
          {
            t: "p",
            text: "Полная инструкция для сайтов есть в [руководстве по MSign на Mac](@guides/msign-mac).",
          },
        ],
      },
      {
        id: "poleznye-nastrojki",
        h: "После установки: обновления, запуск по токену, Finder и Команды",
        blocks: [
          {
            t: "p",
            text: "Несколько настроек сокращают путь. Все они выключены по умолчанию, кроме проверки обновлений, и находятся в настройках Semna (Cmd и запятая).",
          },
          {
            t: "list",
            items: [
              "**Обновления.** Раз в день Semna узнаёт у semna.md номер новой версии. Ничего о вас, вашем токене или документах не передаётся. Отключается во вкладке **Общие**, раздел **Обновления**, пункт **Автоматически проверять обновления**.",
              "**Открывать Semna при подключении токена или кардридера.** Вкладка **Общие**, раздел **Запуск**. Небольшой помощник запускается вместе с Mac, ждёт токен и больше ничего не делает. macOS может попросить разрешить Semna в Login Items.",
              "**Показывать подписанные документы в Spotlight.** Вкладка **Общие**. Добавляются только имя файла, дата подписи и формат, индекс остаётся на Mac.",
              "**Копия каждого подписанного файла.** Во вкладке **Подпись** вы выбираете папку, куда Semna кладёт копию каждого подписанного файла.",
            ],
          },
          {
            t: "p",
            text: "Начать можно и не открывая Semna. В Finder щёлкните файл правой кнопкой, затем **Быстрые действия** или **Службы**: **Подписать в Semna** или **Проверить в Semna**. В приложении Команды (Shortcuts) есть действия для подписи, проверки подписей и открытия истории подписей. Ссылки `semna://sign?file=…`, `semna://verify?file=…` и `semna://history` открывают нужный экран. Ни один из этих путей не подписывает сам: вы проверяете документ в Semna и вводите PIN.",
          },
        ],
      },
      {
        id: "yazyk",
        h: "Язык приложения: румынский, русский или английский",
        blocks: [
          {
            t: "p",
            text: "Semna запускается на языке системы, если это румынский или русский, в остальных случаях на английском.",
          },
          {
            t: "p",
            text: "Язык можно сменить в любой момент в настройках, вкладка **Общие**, пункт **Язык**, или через значок Semna в строке меню, пункт **Язык**. Текст меняется сразу, без перезапуска, а открытый документ остаётся на месте.",
          },
          {
            t: "p",
            text: "Всё готово? Переходите к [подписи PDF на Mac](@guides/sign-pdf-mac).",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Semna бесплатна?",
        a: "Да. Semna бесплатна, с открытым исходным кодом под лицензией MIT и без подписки.",
      },
      {
        q: "Работает ли Semna на Mac с процессором Intel?",
        a: "Да. Semna универсальная и работает на macOS 15 и новее, на Mac с Intel и с Apple Silicon.",
      },
      {
        q: "Нужно ли удалять MoldSign?",
        a: "Нет. Оба приложения могут оставаться на одном Mac. Отвечать сайтам может только одно из них, а MoldSign Server всегда можно вернуть кнопкой **Восстановить MoldSign Server**.",
      },
      {
        q: "Есть ли в Semna драйвер токена?",
        a: "Нет. Драйвер устанавливается от производителя токена из официального источника со страницы **Драйверы**, а Semna находит его сама.",
      },
      {
        q: "Почему Semna спрашивает PIN-код при каждой подписи?",
        a: "Потому что по умолчанию не хранит его. PIN передаётся только токену. Если отметить «Запомнить PIN для этого токена», он хранится только в Связке ключей Mac и подставляется по Touch ID.",
      },
    ],
  },
  en: {
    slug: "install-mac",
    title: "Install Semna on a Mac: from download to your first token",
    metaTitle: "How to install Semna on a Mac for a MoldSign token",
    description:
      "Install Semna on a Mac with macOS 15 or later, Apple Silicon or Intel: download, Gatekeeper, the USB token driver, plugging in the token, and keeping MoldSign.",
    lede:
      "Semna installs like any Mac app: copy it to Applications, allow it once through Gatekeeper, install your token driver from the manufacturer and plug in the token. Here are the steps in order, plus what to do if MoldSign is already installed.",
    howTo: true,
    sections: [
      {
        id: "requirements",
        h: "Requirements: macOS 15 or later, on Apple Silicon or Intel",
        blocks: [
          { t: "p", text: "Semna runs on macOS 15 or later, on Apple Silicon and Intel Macs. It is a universal app, with native code for both processors." },
          {
            t: "p",
            text: "It needs neither Java nor Rosetta. On the latest macOS it uses the system's Liquid Glass look, and on earlier versions it looks just as clean.",
          },
          {
            t: "list",
            items: [
              "**macOS 15 or later.** You can check in the Apple menu, About This Mac.",
              "**An Apple Silicon or Intel Mac.** Your token's driver needs a version for your Mac's processor.",
              "**Your USB token** issued for MoldSign by STISC, with a valid certificate. Semna supports RSA keys only.",
              "**The token driver**, installed from its manufacturer. Semna does not include drivers.",
              "**Your token PIN.**",
            ],
          },
        ],
      },
      {
        id: "download",
        h: "Download Semna for Mac from GitHub",
        blocks: [
          {
            t: "p",
            text: "Semna is free and open source under the MIT licence, and releases are published on GitHub at [github.com/Byteet/semna/releases](https://github.com/Byteet/semna/releases).",
          },
          {
            t: "note",
            tone: "caution",
            text: "The first release notarized by Apple is not out yet, so the releases page may still be empty. It will be announced on the [Semna home page](@home) and on GitHub.",
          },
          {
            t: "p",
            text: "If you want to use Semna now, you can build it from source. You need Xcode 26 or later. In the project folder, run this in Terminal:",
          },
          { t: "code", text: "./scripts/build-app.sh" },
          {
            t: "p",
            text: "The script produces the app at `build/Semna.app`. The project README on GitHub has the rest of the details.",
          },
          {
            t: "p",
            text: "Semna is an independent project, not affiliated with STISC. The code is public so anyone can inspect it, and the app is provided as is.",
          },
        ],
      },
      {
        id: "gatekeeper",
        h: "Install on the Mac and open it through Gatekeeper",
        blocks: [
          {
            t: "p",
            text: "The first time you open Semna, macOS checks the app and may block it until you allow it in the security settings.",
          },
          {
            t: "steps",
            items: [
              "Open the downloaded DMG and drag **Semna** to the **Applications** folder.",
              "Open Semna from **Applications**.",
              "If macOS says the app cannot be opened, close the message.",
              "Open **System Settings**, then **Privacy & Security**.",
              "Scroll to the message about Semna and click **Open Anyway**. macOS may ask for your account password.",
              "Open Semna again. macOS usually does not ask again after this.",
            ],
          },
          {
            t: "p",
            text: "If you built Semna yourself, the app is already signed for your Mac and opens directly from `build/Semna.app` or after you copy it to **Applications**.",
          },
        ],
      },
      {
        id: "token-driver",
        h: "Install the USB token driver on your Mac",
        blocks: [
          {
            t: "p",
            text: "Semna talks to your token through the driver made by the token's manufacturer, and you install that driver yourself from the official source.",
          },
          {
            t: "p",
            text: "The token models and their official driver sources are listed on the [Drivers](@drivers) page. Semna recognises drivers for:",
          },
          {
            t: "list",
            items: [
              "Feitian ePass2003 (the `libcastle` library)",
              "SafeNet eToken, through SafeNet Authentication Client (`libeTPkcs11`)",
              "Thales IDPrime",
              "bit4id (`libbit4xpki`)",
              "ACS ACOS5, for example CryptoMate64 (`libacos5pkcs11`)",
            ],
          },
          {
            t: "p",
            text: "Semna looks where the official installers put the drivers, so you usually do not need to set anything. You can see their status in Semna's settings (Cmd+comma) under **Drivers**: **Ready** means the driver was found and loaded, **Not found** means it is not installed.",
          },
          {
            t: "p",
            text: "If Semna reports that a driver has no Apple Silicon version, that driver works only on an Intel Mac. On an Apple Silicon Mac, check with the manufacturer for a newer version. That is the case, for example, with the ACS ACOS5 driver for the CryptoMate64.",
          },
          {
            t: "note",
            tone: "caution",
            text: "A driver runs inside Semna and sees the PIN you type. Only install or add drivers from your token's manufacturer.",
          },
        ],
      },
      {
        id: "connect-token",
        h: "Plug in the token: Semna finds it within a few seconds",
        blocks: [
          { t: "shot", state: "02-sign-notoken", alt: "The Sign screen before the token is connected: the toolbar says No token, and the cloth shows Connect your token with a Check drivers button." },
          {
            t: "p",
            text: "With the driver installed, plug in the token and Semna detects it by itself, usually within a few seconds.",
          },
          {
            t: "steps",
            items: [
              "Plug the USB token, or the card reader with the card, into your Mac. If your Mac only has USB-C ports and the token has a USB-A plug, use an adapter.",
              "On the right of Semna's toolbar, the token chip shows your name and a green dot. Click it.",
              "In the token panel, check the holder's name, the certificates and the **Valid until** date on the card.",
              "The same panel has **PIN and PUK**, with **Change PIN** and **Unblock with PUK**.",
            ],
          },
          {
            t: "p",
            text: "If the chip reads **No token** and the panel stays on **Connect your token**, click **Check drivers** or follow [token not detected on Mac](@troubleshooting/token-not-detected-mac).",
          },
          {
            t: "note",
            tone: "info",
            text: "Your PIN goes only to the token. By default Semna does not remember it, so you enter it each time you sign. If you like, tick **Remember PIN for this token** in the PIN window: the PIN stays only in this Mac's Keychain, opens with Touch ID or your login password, and is never sent anywhere.",
          },
        ],
      },
      {
        id: "moldsign-installed",
        h: "MoldSign already on your Mac? Both can stay",
        blocks: [
          {
            t: "p",
            text: "Semna and MoldSign can stay installed on the same Mac, and you can use either of them to sign and verify files.",
          },
          {
            t: "p",
            text: "The difference is websites. Sites such as msign.gov.md talk to the local app at `https://localhost.cts.md:18443`, and only one app can answer there at a time: MoldSign Server or Semna.",
          },
          {
            t: "p",
            text: "Website signing is off by default in Semna. If you want Semna to take over, turn on **Allow signing from websites** under **Websites**, and the **Replace MoldSign Server** button stops MoldSign's service. While it is replaced, MoldSign Desktop does not work either. You can bring it back at any time with **Restore MoldSign Server**.",
          },
          {
            t: "p",
            text: "The full steps for websites are in the [MSign on Mac guide](@guides/msign-mac).",
          },
        ],
      },
      {
        id: "useful-settings",
        h: "After installing: updates, opening on token, Finder and Shortcuts",
        blocks: [
          {
            t: "p",
            text: "A few options save you steps. All are off by default except the update check, and they live in Semna's settings (Cmd+comma).",
          },
          {
            t: "list",
            items: [
              "**Updates.** Once a day Semna asks semna.md for the newest version number. Nothing about you, your token or your documents is sent. Turn it off under **General**, **Updates**, with **Check for updates automatically**.",
              "**Open Semna when a token or card reader is plugged in.** Under **General**, **Startup**. A small helper starts with your Mac, waits for the token and does nothing else. macOS may ask you to allow Semna in Login Items.",
              "**Show signed documents in Spotlight.** Under **General**. Only the file name, the signing date and the format are added, and the index stays on your Mac.",
              "**Copy of every signed file.** Under **Signing**, choose a folder where Semna puts a copy of every file it signs.",
            ],
          },
          {
            t: "p",
            text: "You can also start without opening Semna. In Finder, right-click a file, then **Quick Actions** or **Services**: **Sign with Semna** or **Verify with Semna**. The Shortcuts app has the actions **Sign with Semna**, **Verify signatures** and **Open signing history**. The links `semna://sign?file=…`, `semna://verify?file=…` and `semna://history` open the right screen. None of these sign by themselves: you review the document in Semna and enter your PIN.",
          },
        ],
      },
      {
        id: "language",
        h: "App language: Romanian, Russian or English",
        blocks: [
          {
            t: "p",
            text: "Semna starts in your system language if it is Romanian or Russian, and in English otherwise.",
          },
          {
            t: "p",
            text: "You can change it at any time in settings under **General**, **Language**, or from the Semna icon in the menu bar, under **Language**. The text changes straight away, without a restart, and the document you were working on stays open.",
          },
          {
            t: "p",
            text: "Ready? Continue with [signing a PDF on a Mac](@guides/sign-pdf-mac).",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Is Semna free?",
        a: "Yes. Semna is free and open source under the MIT licence, with no subscription.",
      },
      {
        q: "Does it work on an Intel Mac?",
        a: "Yes. Semna is universal and runs on macOS 15 or later, on Intel and Apple Silicon Macs.",
      },
      {
        q: "Do I have to uninstall MoldSign?",
        a: "No. Both can stay on the same Mac. Only one app can answer websites at a time, and Semna can bring MoldSign Server back at any time with Restore MoldSign Server.",
      },
      {
        q: "Does Semna include the token driver?",
        a: "No. You install the driver from the token's manufacturer, from the official source listed on the Drivers page, and Semna finds it by itself.",
      },
      {
        q: "Why does Semna ask for my PIN every time I sign?",
        a: "Because by default it doesn't keep it. Your PIN goes only to the token. If you choose Remember PIN for this token, it stays only in your Mac's Keychain and you use it with Touch ID.",
      },
    ],
  },
};

export default article;
