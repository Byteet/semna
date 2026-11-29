import type { ArticleSet } from "../../types";

const article: ArticleSet = {
  id: "e-factura-mac",
  updated: "2026-11-28",
  related: ["guides/msign-mac", "guides/install-mac", "troubleshooting/msign-unknown-error", "troubleshooting/moldsign-server-not-working", "security"],
  ro: {
    slug: "e-factura-mac",
    title: "e-Factura pe Mac: semnare cu token USB prin Semna",
    metaTitle: "e-Factura pe Mac: semnează facturi cu token USB",
    description:
      "Semnează în e-Factura cu tokenul USB de pe Mac: permiți în Semna adresa https exactă a site-ului și verifici în lista de activitate dacă cererea a ajuns.",
    lede:
      "Semna răspunde pe adresa locală unde site-urile caută MoldSign Server, deci e-Factura poate cere semnătura tokenului tău direct de pe Mac. Trebuie doar să permiți în Semna adresa exactă a site-ului e-Factura pe care semnezi și să aprobi fiecare semnătură cu codul PIN.",
    sections: [
      {
        id: "cum-functioneaza",
        h: "Cum semnezi în e-Factura cu tokenul pe Mac",
        blocks: [
          {
            t: "p",
            text: "Când semnezi o factură cu tokenul, pagina e-Factura trimite documentul la adresa locală `https://localhost.cts.md:18443`, unde de obicei răspunde MoldSign Server. Cu semnarea pe site-uri pornită, acolo răspunde Semna.",
          },
          {
            t: "p",
            text: "Semna deschide o fereastră cu numele site-ului și cu ce urmează să semnezi, iar semnătura se face doar după ce introduci codul PIN.",
          },
          {
            t: "note",
            tone: "info",
            text: "Semna este gândită să răspundă pe aceeași adresă locală pe care o folosesc site-uri precum e-Factura. Semnarea pe site-uri a fost testată pe msign.gov.md, nu încă pe e-Factura. Dacă ceva nu merge, spune-ne pe [GitHub](https://github.com/Byteet/semna/issues).",
          },
        ],
      },
      {
        id: "pregatire",
        h: "Pornește semnarea pe site-uri în Semna",
        blocks: [
          { t: "p", text: "Acești pași se fac o singură dată și sunt aceiași pentru toate site-urile." },
          {
            t: "steps",
            items: [
              "Instalează Semna și driverul tokenului de la producător. Vezi [instalarea pe Mac](@guides/install-mac) și pagina [Drivere](@drivers).",
              "Alege `Site-uri` în bara de instrumente și pornește `Permite semnarea de pe site-uri`.",
              "Dacă starea arată `Necesită aprobarea dvs. în macOS`, apasă `Acordă încredere certificatului` și introdu parola Mac-ului.",
              "Dacă starea arată `MoldSign Server folosește această conexiune`, apasă `Înlocuiește MoldSign Server`.",
              "Pornește `Pornește Semna la autentificare`, ca site-ul să găsească Semna oricând.",
            ],
          },
          { t: "p", text: "Explicațiile complete pentru fiecare pas sunt în ghidul [msign.gov.md pe Mac](@guides/msign-mac)." },
        ],
      },
      {
        id: "adresa-exacta",
        h: "Permite adresa https exactă a site-ului e-Factura",
        blocks: [
          {
            t: "p",
            text: "Semna permite din start doar msign.gov.md și compară adresa site-ului literă cu literă, așa că trebuie să adaugi exact adresa pe care semnezi.",
          },
          {
            t: "steps",
            items: [
              "Deschide în browser pagina e-Factura unde semnezi și uită-te în bara de adrese. Partea care contează este cea de la `https://` până la prima bară `/` de după numele site-ului.",
              "În Semna, la `Site-uri permise`, scrie acea adresă în câmpul de adresă și apasă `Adaugă`. Dacă scrii doar numele site-ului, Semna adaugă singură `https://` în față.",
              "Semna te întreabă dacă permiți site-ului să ceară semnături. Compară adresa cu cea din browser literă cu literă și apasă `Adaugă`.",
            ],
          },
          {
            t: "list",
            items: [
              "Sunt acceptate doar adrese https. O adresă http este refuzată, pentru că traficul http poate fi modificat pe drum.",
              "Metacaracterele precum `*.md` nu sunt permise. Dacă e-Factura folosește mai multe adrese, adaugi fiecare adresă separat.",
              "Meniul `Din lista MoldSign` conține `https://efactura.e-cont.md`. Alege-o doar dacă exact această adresă apare în bara browserului când semnezi.",
            ],
          },
          {
            t: "p",
            text: "Cea mai sigură cale de a afla adresa exactă: încearcă o dată să semnezi. Dacă site-ul nu era permis, Semna îl refuză și îl trece la `Site-uri blocate` cu adresa exactă trimisă de browser. Butonul `Permite` de lângă ea îl adaugă după aceeași confirmare.",
          },
        ],
      },
      {
        id: "semneaza-factura",
        h: "Semnează o factură în e-Factura cu tokenul USB",
        blocks: [
          { t: "p", text: "Cu adresa permisă, semnarea arată la fel ca pe msign.gov.md." },
          {
            t: "steps",
            items: [
              "Conectează tokenul și pornește semnarea în e-Factura, cu opțiunea pentru token.",
              "Prima dată, Semna te întreabă dacă site-ul poate citi certificatul. Apasă `Partajează certificatul`.",
              "În fereastra de aprobare verifică numele site-ului, formatul și dimensiunea. Pentru date care nu sunt PDF, Semna arată textul de semnat când îl poate afișa.",
              "Introdu codul PIN și apasă `Semnează și trimite site-ului`.",
            ],
          },
          {
            t: "p",
            text: "Semna face semnături PAdES și XAdES, inclusiv XAdES-T cu marcă temporală. Dacă un site cere un format pe care Semna nu îl poate face, cererea este refuzată, nu semnată într-o formă mai slabă, iar motivul apare în lista de activitate.",
          },
        ],
      },
      {
        id: "verifica-activitatea",
        h: "Verifică în Semna dacă cererea de la e-Factura a ajuns",
        blocks: [
          {
            t: "p",
            text: "În `Site-uri`, Semna notează fiecare cerere primită, cu site-ul, ora și rezultatul, fără conținutul documentului. Așa afli rapid unde s-a oprit semnarea.",
          },
          {
            t: "list",
            items: [
              "Site-ul apare la `Site-uri blocate`: cererea a ajuns, dar adresa nu era în listă sau diferă de cea adăugată. Folosește `Permite`.",
              "În `Activitatea site-urilor` apare `Așteaptă aprobarea dvs.`: fereastra de aprobare e deschisă, poate în spatele altor ferestre.",
              "Apare `Semnătură trimisă site-ului`: Semna și-a făcut partea, iar site-ul a preluat semnătura.",
              "Apare `Semnat, încă nepreluat de site`: semnătura e gata, dar site-ul nu a venit încă după ea.",
              "Apare `Cerere refuzată de Semna`, cu motivul alături, de exemplu `Site-ul a cerut un format de semnătură pe care Semna nu îl poate crea`.",
              "Nu apare nimic nicăieri: cererea nu a ajuns la Semna. Verifică dacă starea este `Activ, se așteaptă un site`.",
            ],
          },
          {
            t: "p",
            text: "Erorile pe care e-Factura le arată doar în pagina ei nu ajung la Semna. Le poți nota cu `Adaugă o eroare a site-ului`, iar dacă site-ul a confirmat semnătura, meniul contextual al cererii are `Site-ul a acceptat`.",
          },
        ],
      },
      {
        id: "raporteaza",
        h: "Dacă semnarea în e-Factura tot nu merge",
        blocks: [
          { t: "p", text: "Un raport bun ne ajută să facem Semna să meargă și pe acest site." },
          {
            t: "steps",
            items: [
              "În `Jurnal tehnic`, apasă `Copiază activitatea`. Raportul conține site-ul, rezultatul, formatul cererii și dimensiunea, fără conținutul documentelor și fără codul PIN.",
              "Citește raportul și scoate ce nu vrei să publici.",
              "Deschide o problemă pe [GitHub](https://github.com/Byteet/semna/issues) și lipește raportul, împreună cu mesajul de eroare din pagina e-Factura, copiat exact.",
            ],
          },
          { t: "p", text: "Dacă pe orice site apare „Eroare necunoscută”, verifică întâi data de expirare a certificatului. Vezi [Eroare necunoscută pe msign](@troubleshooting/msign-unknown-error)." },
        ],
      },
    ],
    faq: [
      {
        q: "Ce adresă trebuie să adaug în Semna pentru e-Factura?",
        a: "Adresa https exactă din bara browserului, de la `https://` până la prima bară de după numele site-ului. Dacă nu ești sigur, încearcă o dată să semnezi și folosește `Permite` la `Site-uri blocate`.",
      },
      {
        q: "Pot adăuga toate site-urile .md odată?",
        a: "Nu. Semna nu acceptă metacaractere, ca fiecare site care îți poate cere semnătura să fie ales de tine, adresă cu adresă.",
      },
      {
        q: "Semna păstrează facturile pe care le semnez?",
        a: "Nu. Lista de activitate păstrează site-ul, ora, rezultatul, formatul și o amprentă a documentului, fără conținutul lui.",
      },
      {
        q: "Este testată Semna pe e-Factura?",
        a: "Nu încă. Semnarea pe site-uri a fost testată pe msign.gov.md. Semna răspunde pe aceeași adresă locală și te rugăm să raportezi orice problemă pe GitHub.",
      },
    ],
    howTo: true,
  },
  ru: {
    slug: "e-factura-mac",
    title: "e-Factura на Mac: подпись USB-токеном через Semna",
    metaTitle: "e-Factura на Mac: как подписывать счета USB-токеном",
    description:
      "Подписывайте в e-Factura USB-токеном на Mac: разрешите в Semna точный https-адрес сайта и проверьте по журналу активности, дошёл ли запрос до Semna.",
    lede:
      "Semna отвечает по локальному адресу, на котором сайты ищут MoldSign Server, поэтому e-Factura может запрашивать подпись вашим токеном прямо на Mac. Нужно только разрешить в Semna точный адрес сайта e-Factura, на котором вы подписываете, и подтверждать каждую подпись PIN-кодом.",
    sections: [
      {
        id: "cum-functioneaza",
        h: "Как подписывать в e-Factura токеном на Mac",
        blocks: [
          {
            t: "p",
            text: "Когда вы подписываете счёт токеном, страница e-Factura отправляет документ на локальный адрес `https://localhost.cts.md:18443`, где обычно отвечает MoldSign Server. Если подпись на сайтах включена, там отвечает Semna.",
          },
          {
            t: "p",
            text: "Semna открывает окно с именем сайта и тем, что предстоит подписать, а подпись создаётся только после ввода PIN-кода.",
          },
          {
            t: "note",
            tone: "info",
            text: "Semna рассчитана на ответы по тому же локальному адресу, который используют сайты вроде e-Factura. Подпись на сайтах проверена на msign.gov.md, на e-Factura пока нет. Если что-то не работает, сообщите на [GitHub](https://github.com/Byteet/semna/issues).",
          },
        ],
      },
      {
        id: "pregatire",
        h: "Включите подпись на сайтах в Semna",
        blocks: [
          { t: "p", text: "Эти шаги выполняются один раз и одинаковы для всех сайтов." },
          {
            t: "steps",
            items: [
              "Установите Semna и драйвер токена от производителя. См. [установку на Mac](@guides/install-mac) и страницу [Драйверы](@drivers).",
              "Выберите `Сайты` на панели инструментов и включите `Разрешить подпись с сайтов`.",
              "Если состояние показывает `Нужно ваше подтверждение в macOS`, нажмите `Доверять сертификату` и введите пароль Mac.",
              "Если состояние показывает `MoldSign Server использует это соединение`, нажмите `Заменить MoldSign Server`.",
              "Включите `Запускать Semna при входе`, чтобы сайт всегда находил Semna.",
            ],
          },
          { t: "p", text: "Полные пояснения к каждому шагу есть в руководстве [msign.gov.md на Mac](@guides/msign-mac)." },
        ],
      },
      {
        id: "adresa-exacta",
        h: "Разрешите точный https-адрес сайта e-Factura",
        blocks: [
          {
            t: "p",
            text: "Изначально Semna разрешает только msign.gov.md и сравнивает адрес сайта побуквенно, поэтому добавить нужно именно тот адрес, на котором вы подписываете.",
          },
          {
            t: "steps",
            items: [
              "Откройте в браузере страницу e-Factura, где вы подписываете, и посмотрите на адресную строку. Важна часть от `https://` до первой косой черты `/` после имени сайта.",
              "В Semna, в блоке `Разрешённые сайты`, введите этот адрес в поле адреса и нажмите `Добавить`. Если ввести только имя сайта, Semna сама добавит `https://` в начало.",
              "Semna спросит, разрешить ли сайту запрашивать подписи. Сравните адрес с адресом в браузере побуквенно и нажмите `Добавить`.",
            ],
          },
          {
            t: "list",
            items: [
              "Принимаются только адреса https. Адрес http отклоняется, потому что трафик http можно изменить по пути.",
              "Шаблоны вроде `*.md` запрещены. Если e-Factura использует несколько адресов, добавьте каждый отдельно.",
              "В меню `Из списка MoldSign` есть `https://efactura.e-cont.md`. Выбирайте его, только если именно этот адрес стоит в адресной строке при подписи.",
            ],
          },
          {
            t: "p",
            text: "Самый надёжный способ узнать точный адрес: попробуйте один раз подписать. Если сайт не был разрешён, Semna отклонит запрос и внесёт сайт в блок `Заблокированные сайты` с точным адресом, который отправил браузер. Кнопка `Разрешить` рядом добавит его после того же подтверждения.",
          },
        ],
      },
      {
        id: "semneaza-factura",
        h: "Подпишите счёт в e-Factura USB-токеном",
        blocks: [
          { t: "p", text: "Когда адрес разрешён, подпись выглядит так же, как на msign.gov.md." },
          {
            t: "steps",
            items: [
              "Подключите токен и начните подпись в e-Factura, выбрав вариант с токеном.",
              "В первый раз Semna спросит, может ли сайт прочитать ваш сертификат. Нажмите `Передать сертификат`.",
              "В окне подтверждения проверьте имя сайта, формат и размер. Для данных, которые не являются PDF, Semna показывает текст для подписи, если может его отобразить.",
              "Введите PIN-код и нажмите `Подписать и отправить на сайт`.",
            ],
          },
          {
            t: "p",
            text: "Semna создаёт подписи PAdES и XAdES, включая XAdES-T с меткой времени. Если сайт запросит формат, который Semna не умеет создавать, запрос будет отклонён, а не подписан в более слабом виде, и причина появится в журнале активности.",
          },
        ],
      },
      {
        id: "verifica-activitatea",
        h: "Проверьте в Semna, дошёл ли запрос от e-Factura",
        blocks: [
          {
            t: "p",
            text: "В разделе `Сайты` Semna записывает каждый полученный запрос: сайт, время и результат, без содержимого документа. Так быстро видно, где остановилась подпись.",
          },
          {
            t: "list",
            items: [
              "Сайт в блоке `Заблокированные сайты`: запрос дошёл, но адреса не было в списке или он отличается от добавленного. Нажмите `Разрешить`.",
              "В `Активность сайтов` видно `Ждёт вашего подтверждения`: окно подтверждения открыто, возможно, за другими окнами.",
              "Видно `Подпись отправлена на сайт`: Semna свою часть сделала, сайт забрал подпись.",
              "Видно `Подписано, сайт ещё не забрал`: подпись готова, но сайт за ней ещё не пришёл.",
              "Видно `Запрос отклонён Semna` с причиной, например `Сайт запросил формат подписи, который Semna не умеет создавать`.",
              "Нигде ничего нет: запрос до Semna не дошёл. Проверьте, что состояние `Включено, ожидание сайта`.",
            ],
          },
          {
            t: "p",
            text: "Ошибки, которые e-Factura показывает только на своей странице, до Semna не доходят. Их можно записать кнопкой `Добавить ошибку сайта`, а если сайт подтвердил подпись, в контекстном меню запроса есть `Сайт принял`.",
          },
        ],
      },
      {
        id: "raporteaza",
        h: "Если подпись в e-Factura всё равно не работает",
        blocks: [
          { t: "p", text: "Хороший отчёт помогает нам заставить Semna работать и на этом сайте." },
          {
            t: "steps",
            items: [
              "В разделе `Технический журнал` нажмите `Скопировать журнал`. В отчёте есть сайт, результат, формат запроса и размер, но нет содержимого документов и PIN-кода.",
              "Прочитайте отчёт и уберите то, что не хотите публиковать.",
              "Создайте issue на [GitHub](https://github.com/Byteet/semna/issues) и вставьте отчёт вместе с точным текстом ошибки со страницы e-Factura.",
            ],
          },
          { t: "p", text: "Если на любом сайте появляется «Eroare necunoscută», сначала проверьте срок действия сертификата. См. [Eroare necunoscută на msign](@troubleshooting/msign-unknown-error)." },
        ],
      },
    ],
    faq: [
      {
        q: "Какой адрес добавить в Semna для e-Factura?",
        a: "Точный https-адрес из адресной строки браузера, от `https://` до первой косой черты после имени сайта. Если не уверены, попробуйте один раз подписать и нажмите `Разрешить` в блоке `Заблокированные сайты`.",
      },
      {
        q: "Можно ли разрешить все сайты .md сразу?",
        a: "Нет. Semna не принимает шаблоны, чтобы каждый сайт, который может запросить вашу подпись, вы выбирали сами, адрес за адресом.",
      },
      {
        q: "Хранит ли Semna подписанные счета?",
        a: "Нет. Журнал активности хранит сайт, время, результат, формат и отпечаток документа, но не его содержимое.",
      },
      {
        q: "Проверена ли Semna на e-Factura?",
        a: "Пока нет. Подпись на сайтах проверена на msign.gov.md. Semna отвечает по тому же локальному адресу, и мы просим сообщать о любых проблемах на GitHub.",
      },
    ],
    howTo: true,
  },
  en: {
    slug: "e-factura-mac",
    title: "e-Factura on a Mac: signing with a USB token through Semna",
    metaTitle: "e-Factura on a Mac: sign invoices with a USB token",
    description:
      "Sign in e-Factura with your USB token on a Mac: allow the site's exact https address in Semna and check the activity list to see whether a request arrived.",
    lede:
      "Semna answers on the local address where websites look for MoldSign Server, so e-Factura can ask for your token's signature straight on your Mac. You only need to allow the exact address of the e-Factura site you sign on, and approve each signature with your PIN.",
    sections: [
      {
        id: "cum-functioneaza",
        h: "How signing in e-Factura with a token works on a Mac",
        blocks: [
          {
            t: "p",
            text: "When you sign an invoice with your token, the e-Factura page sends the document to the local address `https://localhost.cts.md:18443`, where MoldSign Server usually answers. With website signing on, Semna answers there instead.",
          },
          {
            t: "p",
            text: "Semna opens a window with the site's name and what you are about to sign, and the signature is made only after you enter your PIN.",
          },
          {
            t: "note",
            tone: "info",
            text: "Semna is designed to answer on the same local address that sites such as e-Factura use. Website signing was tested on msign.gov.md, not yet on e-Factura. If something does not work, tell us on [GitHub](https://github.com/Byteet/semna/issues).",
          },
        ],
      },
      {
        id: "pregatire",
        h: "Turn on website signing in Semna",
        blocks: [
          { t: "p", text: "You do these steps once, and they are the same for every website." },
          {
            t: "steps",
            items: [
              "Install Semna and your token's driver from the manufacturer. See [installing on a Mac](@guides/install-mac) and the [Drivers](@drivers) page.",
              "Choose `Websites` in the toolbar and turn on `Allow signing from websites`.",
              "If the status reads `Needs your approval in macOS`, click `Trust certificate` and enter your Mac password.",
              "If the status reads `MoldSign Server is using this connection`, click `Replace MoldSign Server`.",
              "Turn on `Start Semna when I log in`, so the website can always find Semna.",
            ],
          },
          { t: "p", text: "Each step is explained in full in the [msign.gov.md on a Mac](@guides/msign-mac) guide." },
        ],
      },
      {
        id: "adresa-exacta",
        h: "Allow the exact https address of the e-Factura site",
        blocks: [
          {
            t: "p",
            text: "Out of the box Semna allows only msign.gov.md, and it compares a site's address letter by letter, so you have to add exactly the address you sign on.",
          },
          {
            t: "steps",
            items: [
              "Open the e-Factura page where you sign and look at the address bar. The part that matters runs from `https://` to the first `/` after the site name.",
              "In Semna, under `Allowed websites`, type that address in the address field and click `Add`. If you type only the site name, Semna puts `https://` in front by itself.",
              "Semna asks whether to allow the site to ask for signatures. Compare the address with the one in your browser letter by letter and click `Add`.",
            ],
          },
          {
            t: "list",
            items: [
              "Only https addresses are accepted. An http address is refused, because plain http traffic can be altered on the way.",
              "Wildcards such as `*.md` are not allowed. If e-Factura uses several addresses, add each one separately.",
              "The `From MoldSign's list` menu holds `https://efactura.e-cont.md`. Pick it only if exactly that address is in your browser's address bar when you sign.",
            ],
          },
          {
            t: "p",
            text: "The surest way to get the exact address: try to sign once. If the site was not allowed, Semna refuses it and lists it under `Blocked websites` with the exact address the browser sent. The `Allow` button next to it adds it after the same confirmation.",
          },
        ],
      },
      {
        id: "semneaza-factura",
        h: "Sign an invoice in e-Factura with your USB token",
        blocks: [
          { t: "p", text: "Once the address is allowed, signing looks the same as on msign.gov.md." },
          {
            t: "steps",
            items: [
              "Plug in the token and start signing in e-Factura, with the token option.",
              "The first time, Semna asks whether the site may read your certificate. Click `Share certificate`.",
              "In the approval window, check the site name, the format and the size. For data that is not a PDF, Semna shows the text to sign when it can display it.",
              "Enter your PIN and click `Sign and send to the website`.",
            ],
          },
          {
            t: "p",
            text: "Semna makes PAdES and XAdES signatures, including XAdES-T with a timestamp. If a website asks for a format Semna cannot make, the request is refused rather than signed in a weaker form, and the reason shows in the activity list.",
          },
        ],
      },
      {
        id: "verifica-activitatea",
        h: "Check in Semna whether the e-Factura request arrived",
        blocks: [
          {
            t: "p",
            text: "In `Websites`, Semna records every request it receives, with the site, the time and the outcome, and no document contents. That shows quickly where signing stopped.",
          },
          {
            t: "list",
            items: [
              "The site is under `Blocked websites`: the request arrived, but the address was not on the list or differs from the one you added. Use `Allow`.",
              "`Website activity` shows `Waiting for your approval`: the approval window is open, perhaps behind other windows.",
              "It shows `Signature sent to the website`: Semna did its part and the site collected the signature.",
              "It shows `Signed, not yet collected by the website`: the signature is ready, but the site has not come for it yet.",
              "It shows `Request refused by Semna` with a reason, such as `The website asked for a signature format Semna cannot make`.",
              "Nothing shows up anywhere: the request never reached Semna. Check that the status is `On, waiting for a website`.",
            ],
          },
          {
            t: "p",
            text: "Errors that e-Factura shows only on its own page never reach Semna. You can note them with `Add website error`, and if the site confirmed the signature, the request's context menu has `Website accepted it`.",
          },
        ],
      },
      {
        id: "raporteaza",
        h: "If signing in e-Factura still fails",
        blocks: [
          { t: "p", text: "A good report helps us make Semna work on this site too." },
          {
            t: "steps",
            items: [
              "Under `Technical log`, click `Copy activity`. The report holds the site, the outcome, the request format and the size, with no document contents and no PIN.",
              "Read the report and remove anything you don't want to publish.",
              "Open an issue on [GitHub](https://github.com/Byteet/semna/issues) and paste the report, together with the exact error text from the e-Factura page.",
            ],
          },
          { t: "p", text: "If any site shows \"Eroare necunoscută\", check your certificate's expiry date first. See [Unknown error on msign](@troubleshooting/msign-unknown-error)." },
        ],
      },
    ],
    faq: [
      {
        q: "Which address do I add to Semna for e-Factura?",
        a: "The exact https address from your browser's address bar, from `https://` to the first slash after the site name. If you are not sure, try to sign once and use `Allow` under `Blocked websites`.",
      },
      {
        q: "Can I allow all .md websites at once?",
        a: "No. Semna accepts no wildcards, so every site that can ask for your signature is one you chose, address by address.",
      },
      {
        q: "Does Semna keep the invoices I sign?",
        a: "No. The activity list keeps the site, the time, the outcome, the format and a fingerprint of the document, not its contents.",
      },
      {
        q: "Has Semna been tested on e-Factura?",
        a: "Not yet. Website signing was tested on msign.gov.md. Semna answers on the same local address, and we ask you to report any problem on GitHub.",
      },
    ],
    howTo: true,
  },
};

export default article;
