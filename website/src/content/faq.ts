export type FaqItem = { id: string; q: string; a: string };
export type FaqGroup = { id: string; title: string; items: FaqItem[] };

export const faq: Record<
  "ro" | "ru" | "en",
  { title: string; metaTitle: string; description: string; lede: string; groups: FaqGroup[] }
> = {
  ro: {
    title: "Întrebări frecvente despre Semna",
    metaTitle: "Întrebări frecvente: Semna, tokenuri și semnătură pe Mac",
    description:
      "Răspunsuri despre Semna: e gratuită și open source, ce tokenuri merg pe Mac, valabilitatea semnăturii, semnarea pe site-uri, PIN, date personale și conexiuni.",
    lede:
      "Semna este o aplicație gratuită și open source pentru Mac, pe macOS 15 sau mai nou, cu Apple Silicon sau Intel, cu care semnezi și verifici documente folosind tokenul emis pentru MoldSign. Mai jos găsești răspunsuri scurte la ce ne întreabă oamenii cel mai des.",
    groups: [
      {
        id: "about",
        title: "Despre Semna",
        items: [
          {
            id: "free",
            q: "Semna este gratuită?",
            a: "Da. Semna este gratuită și open source, sub licența MIT. Codul sursă este public pe [GitHub](https://github.com/Byteet/semna) și nu trebuie să îți creezi niciun cont.",
          },
          {
            id: "official",
            q: "Este Semna o aplicație oficială STISC?",
            a: "Nu. Semna este o aplicație independentă, neafiliată la STISC. MoldSign este un nume care aparține proprietarului său și apare aici doar ca să spunem cu ce tokenuri și site-uri lucrează Semna.",
          },
          {
            id: "who-makes",
            q: "Cine face Semna?",
            a: "Semna este făcută de Byteet („BYTEET SYSTEMS” S.R.L., Chișinău), [byteet.md](https://byteet.md). Codul este public, deci oricine îl poate citi și propune modificări.",
          },
          {
            id: "intel",
            q: "Merge Semna pe un Mac cu procesor Intel?",
            a: "Da. Semna este o aplicație universală, cu cod nativ pentru Apple Silicon și pentru Intel. Pe un Mac cu Intel funcționează și tokenurile ACS ACOS5, de exemplu CryptoMate64, al căror driver există doar pentru Intel.",
          },
          {
            id: "macos-version",
            q: "Merge pe o versiune mai veche de macOS?",
            a: "Semna are nevoie de macOS 15 sau mai nou. Pe cel mai nou macOS folosește aspectul Liquid Glass al sistemului, iar pe versiunile mai vechi arată la fel de clar.",
          },
          {
            id: "updates",
            q: "Cum aflu că a apărut o versiune nouă?",
            a: "O dată pe zi, Semna întreabă semna.md care este cel mai nou număr de versiune și, dacă există una, îți arată butonul `Descarcă`. Nu se trimite nimic despre tine, tokenul sau documentele tale. Ca la orice vizită pe un site, Vercel, care găzduiește semna.md, vede adresa IP a cererii. Verificarea o oprești în Setări, la `General`, `Actualizări`.",
          },
          {
            id: "windows-linux",
            q: "Există Semna pentru Windows sau Linux?",
            a: "Încă nu. Versiunile pentru [Windows](@windows) și [Linux](@linux) vin în curând.",
          },
          {
            id: "report-bug",
            q: "Cum raportez o problemă?",
            a: "Deschide o problemă pe [GitHub](https://github.com/Byteet/semna/issues) și descrie ce ai făcut și ce ai văzut. Pentru un token, apasă `Copiază raportul` în Setări, la `Drivere`. Pentru un site, apasă `Copiază activitatea` în `Site-uri`. Citește textul înainte să-l publici și scoate ce nu vrei să fie public.",
          },
        ],
      },
      {
        id: "tokens",
        title: "Tokenuri și drivere",
        items: [
          {
            id: "which-tokens",
            q: "Ce tokenuri funcționează cu Semna?",
            a: "Tokenurile emise pentru MoldSign al căror producător oferă un driver pentru macOS. Semna caută driverele pentru Feitian ePass2003, SafeNet eToken și Thales IDPrime, bit4id și ACS CryptoMate64. Vezi [dispozitivele](@devices) pentru fiecare model și [driverele](@drivers) pentru sursele oficiale. Driverul pentru CryptoMate64 există doar pentru Intel, deci acest token funcționează pe un Mac cu Intel, nu și pe Apple Silicon.",
          },
          {
            id: "eid",
            q: "Funcționează cu buletinul electronic (eID)?",
            a: "Nu. Semna este făcută pentru tokenurile USB emise de STISC. Pentru buletinul electronic urmează instrucțiunile oficiale ale emitentului.",
          },
          {
            id: "moldsign-installed",
            q: "Pot păstra MoldSign instalat?",
            a: "Da. Semna nu șterge MoldSign. La semnarea fișierelor cele două aplicații nu se încurcă. La site-uri, doar o aplicație poate răspunde odată: când alegi `Înlocuiește MoldSign Server`, Semna oprește serviciul de fundal MoldSign, iar MoldSign Desktop nu mai funcționează până apeși `Restaurează MoldSign Server`. Semna poate folosi și driverele din dosarul MoldSign.",
          },
          {
            id: "pin-storage",
            q: "Semna îmi salvează codul PIN?",
            a: "Implicit, nu. PIN-ul ajunge doar la token și îl introduci la fiecare semnare. Dacă vrei, în fereastra PIN bifezi `Ține minte PIN-ul pentru acest token`: PIN-ul rămâne doar în Keychain-ul acestui Mac, se deschide cu Touch ID sau cu parola de login și nu este trimis nicăieri. Un PIN pe care tokenul îl respinge este șters imediat. PIN-urile salvate le ștergi oricând din Setări, fila `PIN`. Un lot de PDF-uri se semnează cu o singură introducere a PIN-ului.",
          },
          {
            id: "open-on-token",
            q: "Se poate deschide Semna singură când conectez tokenul?",
            a: "Da, dacă vrei. În Setări, la `General`, `Pornire`, pornește `Deschide Semna când conectați un token sau un cititor de carduri`. Un mic asistent pornește odată cu Mac-ul, așteaptă tokenul aproape fără să consume resurse și nu face nimic altceva. Opțiunea este dezactivată implicit.",
          },
          {
            id: "forgot-pin",
            q: "Am uitat PIN-ul sau PUK-ul este blocat. Ce fac?",
            a: "Un PIN uitat nu poate fi citit de pe token, dar poți seta unul nou cu PUK-ul: apasă cipul tokenului din bara de instrumente și, în panoul tokenului, apasă `Deblochează cu PUK`. Același buton ajută când PIN-ul s-a blocat după prea multe încercări greșite. Semna te avertizează când mai ai puține încercări. Dacă și PUK-ul este blocat, doar STISC te mai poate ajuta cu acest token.",
          },
          {
            id: "renewal",
            q: "Pot reînnoi certificatul din Semna?",
            a: "Nu, reînnoirea se face prin STISC. Semna te avertizează când certificatul se apropie de expirare și îți oferă butonul `Scrieți la STISC`. Reînnoirea din MoldSign șterge cheile de pe token înainte de a genera altele noi, lucru care nu poate fi testat în siguranță, de aceea Semna nu o face.",
          },
        ],
      },
      {
        id: "signing",
        title: "Semnare și verificare",
        items: [
          {
            id: "legal-validity",
            q: "Semnăturile făcute cu Semna sunt valabile juridic?",
            a: "Valoarea juridică a semnăturii vine din certificatul calificat pe care STISC l-a emis pe tokenul tău, nu din aplicație. Semna creează semnături standard PAdES, XAdES și CAdES cu cheia de pe token. Semna nu este prestator de servicii de încredere și nu emite certificate. În Republica Moldova, serviciile de încredere sunt reglementate de Legea nr. 124/2022 privind identificarea electronică și serviciile de încredere.",
          },
          {
            id: "formats",
            q: "Ce formate de semnătură face Semna?",
            a: "Un PDF primește semnătură PAdES în interiorul fișierului. Orice alt fișier primește o semnătură XAdES (XML), separată sau cu fișierele incluse, ori CAdES (.p7s sau .p7m). Poți adăuga o marcă temporală, care dovedește momentul semnării și după expirarea certificatului.",
          },
          {
            id: "visible-stamp",
            q: "De ce ștampila vizibilă arată neutru și o pot schimba?",
            a: "Ștampila este doar un semn vizual: documentul este semnat prin semnătura criptografică din PDF. Semna este independentă, deci ștampila ei nu poartă însemnele STISC sau MoldSign. Arată `Semnat electronic de`, numele tău, data, motivul și locația alese și emitentul certificatului. O activezi cu `Afișează ștampila pe pagină`, o plasezi cu un clic sau prin tragere, iar motivul și locația implicite le setezi în Setări.",
          },
          {
            id: "offline-verify",
            q: "Pot verifica o semnătură fără internet? Ce fac cu fișierele de peste 15 MB?",
            a: "Da. Verificarea rulează pe Mac: integritatea fișierului, lista de încredere din Moldova inclusă în aplicație și mărcile temporale. Verificarea online a revocării este opțională, cu `Verifică revocarea online la verificare`. Verificarea online MSign are o limită de 15 MB pe fișier, iar Semna nu are altă limită decât memoria Mac-ului, pentru că procesează fișierele în memorie.",
          },
          {
            id: "finder-shortcuts",
            q: "Pot semna din Finder, din Shortcuts sau dintr-un link?",
            a: "Da. În Finder, clic dreapta pe un fișier, apoi `Acțiuni rapide` sau `Servicii`: `Semnează cu Semna` sau `Verifică cu Semna`. În Shortcuts ai acțiunile `Semnează cu Semna`, `Verifică semnăturile` și `Deschide istoricul semnăturilor`. Linkurile `semna://sign?file=…`, `semna://verify?file=…` și `semna://history` deschid ecranul potrivit. Niciuna dintre aceste căi nu semnează singură: verifici documentul în Semna și introduci PIN-ul.",
          },
          {
            id: "copies-spotlight",
            q: "Pot păstra o copie a fiecărui fișier semnat sau să-l găsesc în Spotlight?",
            a: "Da, ambele sunt opționale. În Setări, la `Semnare`, `Copie a fiecărui fișier semnat` pune o copie a fiecărui fișier semnat într-un dosar ales de tine. La `General`, `Afișează documentele semnate în Spotlight` adaugă în Spotlight doar numele fișierului, data semnării și formatul, iar indexul rămâne pe Mac.",
          },
        ],
      },
      {
        id: "websites",
        title: "Semnare pe site-uri",
        items: [
          {
            id: "which-sites",
            q: "Pe ce site-uri funcționează Semna?",
            a: "Semnarea în browser a fost testată pe msign.gov.md. Semna răspunde pe aceeași adresă locală pe care o folosesc și site-uri precum mpass.gov.md, e-Factura și maib business (`https://localhost.cts.md:18443`, iar business.maib.md folosește `http://localhost.cts.md:18480`), deci este gândită să meargă și cu ele, dar nu au fost testate. Dacă ceva nu merge, scrie-ne pe [GitHub](https://github.com/Byteet/semna/issues).",
          },
          {
            id: "allowed-sites",
            q: "Trebuie să adaug site-ul în Semna?",
            a: "Da, cu excepția msign.gov.md, care este în listă de la început. În `Site-uri` adaugi adresa https exactă a site-ului. Nu sunt acceptate metacaractere de tipul *.example.md și nici adrese http simple. Fiecare semnătură cere în continuare aprobarea ta într-o fereastră Semna și PIN-ul.",
          },
          {
            id: "replace-server",
            q: "Poate Semna să înlocuiască MoldSign Server?",
            a: "Pe Mac, da. În `Site-uri` activezi `Permite semnarea de pe site-uri` și apeși `Acordă încredere certificatului`, iar macOS îți cere parola. Dacă MoldSign Server rulează, Semna îți oferă `Înlocuiește MoldSign Server`, iar `Restaurează MoldSign Server` îl aduce înapoi. Semna nu are nevoie de Java.",
          },
        ],
      },
      {
        id: "privacy",
        title: "Confidențialitate și aspecte legale",
        items: [
          {
            id: "data-storage",
            q: "Semna îmi stochează datele?",
            a: "Nu. Totul rulează pe Mac-ul tău. Nu există conturi și nu există telemetrie. Semna păstrează local un istoric al semnăturilor, fără conținutul documentelor, pe care îl poți opri în Setări cu `Păstrează istoricul documentelor semnate`. Cererile site-urilor se înregistrează tot local și tot fără conținutul documentelor. Ce alegi tu rămâne tot pe Mac: PIN-urile salvate stau în Keychain, iar indexul Spotlight al documentelor semnate este local.",
          },
          {
            id: "network",
            q: "Ce conexiuni la rețea face Semna?",
            a: "Doar cele de care are nevoie: serverul de marcă temporală când adaugi o marcă temporală, serviciile OCSP și CRL din certificatele de pe lista de încredere când verifică revocarea, pictogramele site-urilor permise, descărcate direct de pe fiecare site, și o dată pe zi întrebarea către semna.md despre cea mai nouă versiune, pe care o poți opri. Legătura locală pentru site-uri ascultă pe 127.0.0.1 și primește conexiuni doar de pe acest Mac. Poți seta un proxy în Setări.",
          },
          {
            id: "stisc-terms",
            q: "Condițiile STISC spun că nu răspunde pentru alte aplicații. Ce înseamnă pentru mine?",
            a: "Condițiile STISC (punctul 10.4) spun că STISC nu răspunde pentru daunele cauzate de alte aplicații decât ale sale. Semna este o astfel de aplicație: independentă și neafiliată la STISC. Codul ei este public, deci oricine poate verifica ce face, și este oferită ca atare, sub licența MIT, fără garanții. Semnătura este făcută în continuare de tokenul tău, cu certificatul emis de STISC.",
          },
          {
            id: "cookies",
            q: "Site-ul semna.md folosește cookie-uri?",
            a: "Nu. semna.md nu setează cookie-uri și nu folosește instrumente de analiză. Detalii în [politica de confidențialitate](@privacy).",
          },
        ],
      },
    ],
  },
  ru: {
    title: "Частые вопросы о Semna",
    metaTitle: "Частые вопросы: Semna, токены и подпись на Mac",
    description:
      "Ответы о Semna: бесплатна и с открытым кодом, какие токены работают на Mac, юридическая сила подписи, подпись на сайтах, PIN-код, данные и сетевые соединения.",
    lede:
      "Semna это бесплатное приложение с открытым исходным кодом для Mac с macOS 15 и новее, на Apple Silicon или Intel, которое подписывает и проверяет документы токеном, выпущенным для MoldSign. Ниже короткие ответы на самые частые вопросы.",
    groups: [
      {
        id: "about",
        title: "О Semna",
        items: [
          {
            id: "free",
            q: "Semna бесплатна?",
            a: "Да. Semna бесплатна и распространяется с открытым исходным кодом по лицензии MIT. Код опубликован на [GitHub](https://github.com/Byteet/semna), создавать учётную запись не нужно.",
          },
          {
            id: "official",
            q: "Semna это официальное приложение STISC?",
            a: "Нет. Semna это независимое приложение, не связанное со STISC. MoldSign это название, которое принадлежит своему владельцу, и здесь оно упоминается только чтобы указать, с какими токенами и сайтами работает Semna.",
          },
          {
            id: "who-makes",
            q: "Кто делает Semna?",
            a: "Semna делает компания Byteet („BYTEET SYSTEMS” S.R.L., Кишинёв), [byteet.md](https://byteet.md). Код открыт, поэтому любой может его прочитать и предложить изменения.",
          },
          {
            id: "intel",
            q: "Работает ли Semna на Mac с процессором Intel?",
            a: "Да. Semna это универсальное приложение с нативным кодом для Apple Silicon и для Intel. На Mac с Intel работают и токены ACS ACOS5, например CryptoMate64, драйвер которых существует только для Intel.",
          },
          {
            id: "macos-version",
            q: "Работает ли Semna на старых версиях macOS?",
            a: "Semna нужна macOS 15 или новее. На новейшей macOS приложение использует системный стиль Liquid Glass, а на более старых версиях выглядит так же аккуратно.",
          },
          {
            id: "updates",
            q: "Как узнать, что вышла новая версия?",
            a: "Раз в день Semna узнаёт у semna.md номер новой версии и, если она есть, показывает кнопку `Скачать`. Ничего о вас, вашем токене или документах не передаётся. Как при любом посещении сайта, Vercel, где размещён semna.md, видит IP-адрес запроса. Проверку можно отключить в настройках, вкладка `Общие`, раздел `Обновления`.",
          },
          {
            id: "windows-linux",
            q: "Есть ли Semna для Windows или Linux?",
            a: "Пока нет. Версии для [Windows](@windows) и [Linux](@linux) скоро появятся.",
          },
          {
            id: "report-bug",
            q: "Как сообщить о проблеме?",
            a: "Создайте обращение на [GitHub](https://github.com/Byteet/semna/issues) и опишите, что вы делали и что увидели. Для проблемы с токеном нажмите `Скопировать отчёт` в настройках на вкладке `Драйверы`. Для проблемы с сайтом нажмите `Скопировать журнал` в разделе `Сайты`. Перед публикацией прочитайте текст и уберите то, что не хотите показывать.",
          },
        ],
      },
      {
        id: "tokens",
        title: "Токены и драйверы",
        items: [
          {
            id: "which-tokens",
            q: "Какие токены работают с Semna?",
            a: "Токены, выпущенные для MoldSign, если их производитель выпускает драйвер для macOS. Semna ищет драйверы для Feitian ePass2003, SafeNet eToken и Thales IDPrime, bit4id и ACS CryptoMate64. Смотрите [устройства](@devices) по каждой модели и [драйверы](@drivers) с официальными источниками. Драйвер CryptoMate64 существует только для Intel, поэтому этот токен работает на Mac с Intel, но не на Apple Silicon.",
          },
          {
            id: "eid",
            q: "Работает ли Semna с электронным удостоверением личности (eID)?",
            a: "Нет. Semna создана для USB-токенов, выпущенных STISC. Для электронного удостоверения личности следуйте официальным инструкциям его эмитента.",
          },
          {
            id: "moldsign-installed",
            q: "Можно ли оставить MoldSign установленным?",
            a: "Да. Semna не удаляет MoldSign. При подписи файлов приложения друг другу не мешают. Сайтам же может отвечать только одно приложение: когда вы выбираете `Заменить MoldSign Server`, Semna отключает фоновую службу MoldSign, и MoldSign Desktop не работает, пока вы не нажмёте `Восстановить MoldSign Server`. Semna также может использовать драйверы из папки MoldSign.",
          },
          {
            id: "pin-storage",
            q: "Сохраняет ли Semna мой PIN-код?",
            a: "По умолчанию нет. PIN передаётся только токену, и вы вводите его при каждой подписи. При желании в окне ввода PIN отметьте `Запомнить PIN для этого токена`: PIN хранится только в Связке ключей этого Mac, открывается по Touch ID или паролю входа и никуда не передаётся. PIN, который токен отклонил, сразу удаляется. Сохранённые PIN можно удалить в любой момент в настройках, вкладка `PIN`. Пакет PDF подписывается с одним вводом PIN-кода.",
          },
          {
            id: "open-on-token",
            q: "Может ли Semna открываться сама, когда я подключаю токен?",
            a: "Да, если хотите. В настройках, вкладка `Общие`, раздел `Запуск`, включите `Открывать Semna при подключении токена или кардридера`. Небольшой помощник запускается вместе с Mac, ждёт токен, почти не расходуя ресурсы, и больше ничего не делает. По умолчанию настройка выключена.",
          },
          {
            id: "forgot-pin",
            q: "Я забыл PIN-код или заблокирован PUK-код. Что делать?",
            a: "Забытый PIN нельзя прочитать с токена, но можно задать новый с помощью PUK-кода: нажмите кнопку токена на панели инструментов и в панели токена нажмите `Разблокировать PUK`. Та же кнопка помогает, когда PIN заблокирован после неверных попыток. Semna предупреждает, когда попыток остаётся мало. Если заблокирован и PUK-код, помочь с этим токеном может только STISC.",
          },
          {
            id: "renewal",
            q: "Можно ли продлить сертификат в Semna?",
            a: "Нет, продление выполняется через STISC. Semna предупреждает, когда срок сертификата подходит к концу, и даёт кнопку `Написать в STISC`. Продление в MoldSign удаляет ключи с токена перед созданием новых, это нельзя безопасно протестировать, поэтому Semna этого не делает.",
          },
        ],
      },
      {
        id: "signing",
        title: "Подпись и проверка",
        items: [
          {
            id: "legal-validity",
            q: "Имеют ли подписи, созданные в Semna, юридическую силу?",
            a: "Юридическая сила подписи определяется квалифицированным сертификатом, который STISC выпустил на ваш токен, а не приложением. Semna создаёт стандартные подписи PAdES, XAdES и CAdES ключом на токене. Semna не является поставщиком доверительных услуг и не выпускает сертификаты. В Республике Молдова доверительные услуги регулирует Закон № 124/2022 об электронной идентификации и доверительных услугах.",
          },
          {
            id: "formats",
            q: "Какие форматы подписи создаёт Semna?",
            a: "PDF получает подпись PAdES внутри файла. Любой другой файл получает подпись XAdES (XML), отдельную или вместе с файлами, либо CAdES (.p7s или .p7m). Можно добавить метку времени, которая подтверждает время подписи и после истечения сертификата.",
          },
          {
            id: "visible-stamp",
            q: "Почему видимый штамп нейтральный и можно ли его изменить?",
            a: "Штамп это только визуальная отметка: документ подписан криптографической подписью внутри PDF. Semna независима, поэтому на её штампе нет символики STISC или MoldSign. На нём написано `Подписано электронно`, ваше имя, дата, выбранные причина и место и издатель сертификата. Штамп включается переключателем `Показать штамп на странице` и размещается щелчком или перетаскиванием, а причину и место по умолчанию можно задать в настройках.",
          },
          {
            id: "offline-verify",
            q: "Можно ли проверить подпись без интернета? Что делать с файлами больше 15 МБ?",
            a: "Да. Проверка выполняется на Mac: целостность файла, встроенный в приложение молдавский список доверия и метки времени. Онлайн-проверка отзыва необязательна и включается параметром `Проверять отзыв онлайн при проверке`. У онлайн-проверки MSign ограничение 15 МБ на файл, а у Semna нет других ограничений, кроме памяти Mac, потому что файлы обрабатываются в памяти.",
          },
          {
            id: "finder-shortcuts",
            q: "Можно ли подписывать из Finder, из Команд или по ссылке?",
            a: "Да. В Finder щёлкните файл правой кнопкой, затем `Быстрые действия` или `Службы`: `Подписать в Semna` или `Проверить в Semna`. В приложении Команды (Shortcuts) есть действия для подписи, проверки подписей и открытия истории подписей. Ссылки `semna://sign?file=…`, `semna://verify?file=…` и `semna://history` открывают нужный экран. Ни один из этих путей не подписывает сам: вы проверяете документ в Semna и вводите PIN.",
          },
          {
            id: "copies-spotlight",
            q: "Можно ли сохранять копию каждого подписанного файла или искать его в Spotlight?",
            a: "Да, и то и другое по желанию. В настройках, вкладка `Подпись`, пункт `Копия каждого подписанного файла` кладёт копию каждого подписанного файла в выбранную вами папку. Во вкладке `Общие` пункт `Показывать подписанные документы в Spotlight` добавляет в Spotlight только имя файла, дату подписи и формат, индекс остаётся на Mac.",
          },
        ],
      },
      {
        id: "websites",
        title: "Подпись на сайтах",
        items: [
          {
            id: "which-sites",
            q: "На каких сайтах работает Semna?",
            a: "Подпись в браузере проверена на msign.gov.md. Semna отвечает по тому же локальному адресу, который используют такие сайты, как mpass.gov.md, e-Factura и maib business (`https://localhost.cts.md:18443`, а business.maib.md использует `http://localhost.cts.md:18480`), поэтому она рассчитана и на них, но там её не тестировали. Если что-то не работает, напишите нам на [GitHub](https://github.com/Byteet/semna/issues).",
          },
          {
            id: "allowed-sites",
            q: "Нужно ли добавлять сайт в Semna?",
            a: "Да, кроме msign.gov.md, который есть в списке с самого начала. В разделе `Сайты` добавьте точный https-адрес сайта. Шаблоны вида *.example.md и обычные http-адреса не принимаются. Каждая подпись всё равно требует вашего подтверждения в окне Semna и PIN-кода.",
          },
          {
            id: "replace-server",
            q: "Может ли Semna заменить MoldSign Server?",
            a: "На Mac да. В разделе `Сайты` включите `Разрешить подпись с сайтов` и нажмите `Доверять сертификату`, macOS запросит пароль. Если MoldSign Server запущен, Semna предложит `Заменить MoldSign Server`, а `Восстановить MoldSign Server` вернёт его обратно. Java для Semna не нужна.",
          },
        ],
      },
      {
        id: "privacy",
        title: "Конфиденциальность и правовые вопросы",
        items: [
          {
            id: "data-storage",
            q: "Хранит ли Semna мои данные?",
            a: "Нет. Всё работает на вашем Mac. Нет учётных записей и нет телеметрии. Semna хранит локально историю подписей без содержимого документов, её можно отключить в настройках пунктом `Вести историю подписанных документов`. Запросы сайтов тоже записываются локально и тоже без содержимого документов. То, что вы включаете сами, тоже остаётся на Mac: сохранённые PIN хранятся в Связке ключей, а индекс Spotlight подписанных документов локальный.",
          },
          {
            id: "network",
            q: "Какие сетевые соединения устанавливает Semna?",
            a: "Только нужные: сервер меток времени, когда вы добавляете метку времени, службы OCSP и CRL из сертификатов списка доверия при проверке отзыва, значки разрешённых сайтов, которые загружаются прямо с каждого сайта, и раз в день вопрос к semna.md о новой версии, его можно отключить. Локальная связь для сайтов слушает 127.0.0.1 и принимает соединения только с этого Mac. В настройках можно задать прокси.",
          },
          {
            id: "stisc-terms",
            q: "В условиях STISC сказано, что он не отвечает за другие приложения. Что это значит для меня?",
            a: "Условия STISC (пункт 10.4) говорят, что STISC не несёт ответственности за ущерб от приложений, кроме собственных. Semna как раз такое приложение: независимое и не связанное со STISC. Её код открыт, поэтому любой может проверить, что она делает, и она предоставляется как есть, по лицензии MIT, без гарантий. Подпись по-прежнему создаёт ваш токен с сертификатом, выпущенным STISC.",
          },
          {
            id: "cookies",
            q: "Использует ли сайт semna.md cookie?",
            a: "Нет. semna.md не устанавливает cookie и не использует аналитику. Подробности в [политике конфиденциальности](@privacy).",
          },
        ],
      },
    ],
  },
  en: {
    title: "Semna FAQ",
    metaTitle: "Semna FAQ: tokens, signing and privacy on a Mac",
    description:
      "Answers about Semna: free and open source, which tokens work on a Mac, legal validity of signatures, website signing, your PIN, your data and network traffic.",
    lede:
      "Semna is a free, open source app for Macs with macOS 15 or later, Apple Silicon or Intel, that signs and verifies documents with the token issued for MoldSign. Below are short answers to the questions people ask most.",
    groups: [
      {
        id: "about",
        title: "About Semna",
        items: [
          {
            id: "free",
            q: "Is Semna free?",
            a: "Yes. Semna is free and open source under the MIT license. The source code is public on [GitHub](https://github.com/Byteet/semna), and you do not need to create an account.",
          },
          {
            id: "official",
            q: "Is Semna an official STISC app?",
            a: "No. Semna is an independent app, not affiliated with STISC. MoldSign is a name that belongs to its owner and appears here only to say which tokens and websites Semna works with.",
          },
          {
            id: "who-makes",
            q: "Who makes Semna?",
            a: "Semna is made by Byteet („BYTEET SYSTEMS” S.R.L., Chișinău), [byteet.md](https://byteet.md). The code is public, so anyone can read it and suggest changes.",
          },
          {
            id: "intel",
            q: "Does Semna work on an Intel Mac?",
            a: "Yes. Semna is a universal app, with native code for Apple Silicon and for Intel. On an Intel Mac, ACS ACOS5 tokens such as the CryptoMate64 work too, since their driver exists for Intel only.",
          },
          {
            id: "macos-version",
            q: "Does it work on older versions of macOS?",
            a: "Semna needs macOS 15 or later. On the latest macOS it uses the system's Liquid Glass look, and on earlier versions it looks just as clean.",
          },
          {
            id: "updates",
            q: "How do I hear about a new version?",
            a: "Once a day Semna asks semna.md for the newest version number and, if there is one, shows a `Download` button. Nothing about you, your token or your documents is sent. As with any website visit, Vercel, which hosts semna.md, sees the request's IP address. Turn the check off in Settings under `General`, `Updates`.",
          },
          {
            id: "windows-linux",
            q: "Is there Semna for Windows or Linux?",
            a: "Not yet. Versions for [Windows](@windows) and [Linux](@linux) are coming soon.",
          },
          {
            id: "report-bug",
            q: "How do I report a bug?",
            a: "Open an issue on [GitHub](https://github.com/Byteet/semna/issues) and describe what you did and what you saw. For a token problem, click `Copy report` in Settings under `Drivers`. For a website problem, click `Copy activity` in `Websites`. Read the text before posting and remove anything you do not want public.",
          },
        ],
      },
      {
        id: "tokens",
        title: "Tokens and drivers",
        items: [
          {
            id: "which-tokens",
            q: "Which tokens work with Semna?",
            a: "Tokens issued for MoldSign whose manufacturer provides a macOS driver. Semna looks for drivers for the Feitian ePass2003, SafeNet eToken and Thales IDPrime, bit4id and ACS CryptoMate64. See [devices](@devices) for each model and [drivers](@drivers) for the official sources. The CryptoMate64 driver exists for Intel only, so that token works on an Intel Mac, not on Apple Silicon.",
          },
          {
            id: "eid",
            q: "Does it work with the electronic ID card (eID)?",
            a: "No. Semna is made for the USB tokens issued by STISC. For the electronic ID card, follow the official instructions from its issuer.",
          },
          {
            id: "moldsign-installed",
            q: "Can I keep MoldSign installed?",
            a: "Yes. Semna does not remove MoldSign. For signing files, the two apps do not get in each other's way. For websites only one app can answer at a time: when you choose `Replace MoldSign Server`, Semna switches off MoldSign's background service, and MoldSign Desktop does not work until you click `Restore MoldSign Server`. Semna can also use the drivers in MoldSign's folder.",
          },
          {
            id: "pin-storage",
            q: "Does Semna store my PIN?",
            a: "Not by default. Your PIN goes only to the token and you enter it each time you sign. If you like, tick `Remember PIN for this token` in the PIN window: the PIN then stays only in this Mac's Keychain, opens with Touch ID or your login password, and is never sent anywhere. A PIN the token rejects is deleted at once. Delete saved PINs at any time in Settings, `PIN` tab. A batch of PDFs is signed with one PIN entry.",
          },
          {
            id: "open-on-token",
            q: "Can Semna open by itself when I plug in my token?",
            a: "Yes, if you want. In Settings under `General`, `Startup`, turn on `Open Semna when a token or card reader is plugged in`. A small helper starts with your Mac, waits for the token using almost no resources, and does nothing else. It is off by default.",
          },
          {
            id: "forgot-pin",
            q: "I forgot my PIN, or my PUK is locked. What now?",
            a: "A forgotten PIN can't be read from the token, but you can set a new one with your PUK: click the token chip in the toolbar and, in the token panel, click `Unblock with PUK`. The same button helps when the PIN locked after too many wrong attempts. Semna warns you when few attempts are left. If the PUK is locked too, only STISC can help with that token.",
          },
          {
            id: "renewal",
            q: "Can I renew my certificate in Semna?",
            a: "No, renewal goes through STISC. Semna warns you when the certificate is close to expiring and gives you an `Email STISC` button. Renewal in MoldSign deletes the keys on the token before creating new ones, which cannot be tested safely, so Semna does not do it.",
          },
        ],
      },
      {
        id: "signing",
        title: "Signing and verifying",
        items: [
          {
            id: "legal-validity",
            q: "Are signatures made with Semna legally valid?",
            a: "The legal value of a signature comes from the qualified certificate STISC issued on your token, not from the app. Semna creates standard PAdES, XAdES and CAdES signatures with the key on your token. Semna is not a trust service provider and issues no certificates. In Moldova, trust services are governed by Law No. 124/2022 on electronic identification and trust services.",
          },
          {
            id: "formats",
            q: "Which signature formats does Semna create?",
            a: "A PDF gets a PAdES signature inside the file. Any other file gets an XAdES signature (XML), separate or with the files included, or CAdES (.p7s or .p7m). You can add a trusted timestamp, which proves when you signed even after the certificate expires.",
          },
          {
            id: "visible-stamp",
            q: "Why is the visible stamp neutral, and can I change it?",
            a: "The stamp is only a visual mark: the document is signed by the cryptographic signature inside the PDF. Semna is independent, so its stamp carries no STISC or MoldSign branding. It shows `Digitally signed by`, your name, the date, the reason and location you choose and the certificate issuer. You turn it on with `Show stamp on the page`, place it with a click or by dragging, and set the default reason and location in Settings.",
          },
          {
            id: "offline-verify",
            q: "Can I verify a signature offline? What about files over 15 MB?",
            a: "Yes. Verification runs on your Mac: file integrity, the Moldovan trust list built into the app, and timestamps. Online revocation checking is optional, with `Check revocation online when verifying`. MSign's online verification has a 15 MB limit per file, while Semna has no limit other than your Mac's memory, because it processes files in memory.",
          },
          {
            id: "finder-shortcuts",
            q: "Can I sign from Finder, from Shortcuts or from a link?",
            a: "Yes. In Finder, right-click a file, then `Quick Actions` or `Services`: `Sign with Semna` or `Verify with Semna`. The Shortcuts app has the actions `Sign with Semna`, `Verify signatures` and `Open signing history`. The links `semna://sign?file=…`, `semna://verify?file=…` and `semna://history` open the right screen. None of these sign by themselves: you review the document in Semna and enter your PIN.",
          },
          {
            id: "copies-spotlight",
            q: "Can I keep a copy of every signed file, or find it in Spotlight?",
            a: "Yes, both are optional. In Settings under `Signing`, `Copy of every signed file` puts a copy of every file Semna signs in a folder you choose. Under `General`, `Show signed documents in Spotlight` adds only the file name, the signing date and the format to Spotlight, and the index stays on your Mac.",
          },
        ],
      },
      {
        id: "websites",
        title: "Signing on websites",
        items: [
          {
            id: "which-sites",
            q: "Which websites does Semna work with?",
            a: "Browser signing was tested on msign.gov.md. Semna answers on the same local address that sites such as mpass.gov.md, e-Factura and maib business use (`https://localhost.cts.md:18443`, and business.maib.md uses `http://localhost.cts.md:18480`), so it is designed to work with them too, but they have not been tested. If something does not work, tell us on [GitHub](https://github.com/Byteet/semna/issues).",
          },
          {
            id: "allowed-sites",
            q: "Do I have to add the website in Semna?",
            a: "Yes, except msign.gov.md, which is on the list from the start. In `Websites`, add the site's exact https address. Wildcards such as *.example.md and plain http addresses are not accepted. Each signature still needs your approval in a Semna window and your PIN.",
          },
          {
            id: "replace-server",
            q: "Can Semna replace MoldSign Server?",
            a: "On a Mac, yes. In `Websites`, turn on `Allow signing from websites` and click `Trust certificate`, and macOS asks for your password. If MoldSign Server is running, Semna offers `Replace MoldSign Server`, and `Restore MoldSign Server` brings it back. Semna does not need Java.",
          },
        ],
      },
      {
        id: "privacy",
        title: "Privacy and legal",
        items: [
          {
            id: "data-storage",
            q: "Does Semna store my data?",
            a: "No. Everything runs on your Mac. There are no accounts and no telemetry. Semna keeps a local history of signatures, without document contents, which you can turn off in Settings with `Keep a history of signed documents`. Website requests are also logged locally, again without document contents. What you turn on yourself stays on your Mac too: saved PINs live in the Keychain, and the Spotlight index of signed documents is local.",
          },
          {
            id: "network",
            q: "What network connections does Semna make?",
            a: "Only what it needs: the timestamp server when you add a timestamp, the OCSP and CRL services named in trust-list certificates when it checks revocation, the icons of allowed websites, downloaded straight from each website, and once a day a question to semna.md about the newest version, which you can turn off. The local link for websites listens on 127.0.0.1 and accepts connections from this Mac only. You can set a proxy in Settings.",
          },
          {
            id: "stisc-terms",
            q: "STISC's terms say it is not responsible for other apps. What does that mean for me?",
            a: "STISC's terms (section 10.4) say STISC is not responsible for damage caused by applications other than its own. Semna is such an application: independent and not affiliated with STISC. Its code is public, so anyone can check what it does, and it is provided as is, under the MIT license, without warranty. The signature is still made by your token with the certificate STISC issued.",
          },
          {
            id: "cookies",
            q: "Does the semna.md website use cookies?",
            a: "No. semna.md sets no cookies and uses no analytics. Details are in the [privacy policy](@privacy).",
          },
        ],
      },
    ],
  },
};
