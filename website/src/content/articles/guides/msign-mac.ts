import type { ArticleSet } from "../../types";

const article: ArticleSet = {
  id: "msign-mac",
  updated: "2026-11-28",
  related: [
    "guides/install-mac",
    "troubleshooting/moldsign-server-not-working",
    "troubleshooting/msign-unknown-error",
    "guides/mpass-mac",
    "security",
  ],
  ro: {
    slug: "msign-mac",
    title: "Cum semnezi pe msign.gov.md cu token USB pe Mac",
    metaTitle: "Cum semnezi pe msign.gov.md cu token USB pe Mac",
    description:
      "Pornește semnarea pe site-uri în Semna, acordă încredere certificatului local, înlocuiește MoldSign Server și semnează pe msign.gov.md cu tokenul pe Mac.",
    lede:
      "Semna răspunde pe adresa locală pe care msign.gov.md o caută pentru MoldSign Server, deci poți semna pe msign cu tokenul USB direct de pe Mac-ul tău. Pornești o singură dată semnarea pe site-uri, apoi aprobi fiecare semnătură în Semna cu codul PIN.",
    sections: [
      {
        id: "inainte",
        h: "Ce îți trebuie ca să semnezi pe msign.gov.md de pe Mac",
        blocks: [
          { t: "p", text: "Verifică aceste lucruri înainte de primul document, ca să nu cauți problema în locul greșit." },
          {
            t: "list",
            items: [
              "Un Mac cu macOS 15 sau mai nou, cu Apple Silicon sau Intel, cu Semna instalată. Vezi [instalarea Semna pe Mac](@guides/install-mac).",
              "Driverul tokenului, instalat din sursa oficială a producătorului. Semna nu include drivere, iar pagina [Drivere](@drivers) arată ce driver îți trebuie.",
              "Tokenul conectat și vizibil în cipul tokenului din bara de instrumente Semna, cu un certificat care nu a expirat. Un certificat expirat este cel mai des cauza mesajului „Eroare necunoscută” pe msign.",
              "msign.gov.md este deja în lista de site-uri permise. Nu trebuie să adaugi nimic pentru el.",
            ],
          },
          {
            t: "note",
            tone: "info",
            text: "Semnarea pe site-uri a fost testată pe msign.gov.md. Nu este o integrare oficială STISC, iar valabilitatea juridică a semnăturii vine din certificatul calificat emis de STISC de pe token, nu din Semna.",
          },
        ],
      },
      {
        id: "porneste-semnarea",
        h: "Pornește semnarea pe site-uri în Semna",
        blocks: [
          { t: "p", text: "Funcția este oprită la instalare, ca niciun site să nu poată ajunge la Semna fără acordul tău." },
          {
            t: "steps",
            items: [
              "Deschide Semna și alege `Site-uri` în bara de instrumente.",
              "Pornește comutatorul `Permite semnarea de pe site-uri`.",
              "Uită-te la starea de sub comutator. `Activ, se așteaptă un site` înseamnă că Semna e gata. Dacă vezi `Necesită aprobarea dvs. în macOS` sau `MoldSign Server folosește această conexiune`, urmează pașii din secțiunile de mai jos.",
            ],
          },
          {
            t: "p",
            text: "În `Site-uri`, fiecare site permis apare cu pictograma lui. Pictogramele sunt descărcate direct de pe fiecare site, niciodată printr-un alt serviciu, și sunt păstrate pe Mac.",
          },
        ],
      },
      {
        id: "certificat-local",
        h: "Acordă încredere certificatului local al Semna",
        blocks: [
          {
            t: "p",
            text: "Browserul vorbește cu Semna prin https pe `https://localhost.cts.md:18443`, o adresă care duce la propriul tău Mac, și trebuie să aibă încredere în certificatul pe care Semna îl creează pentru ea.",
          },
          {
            t: "steps",
            items: [
              "Când starea arată `Necesită aprobarea dvs. în macOS`, apasă `Acordă încredere certificatului`.",
              "macOS îți cere parola contului. Introdu-o ca să confirmi.",
              "Starea trece la `Activ, se așteaptă un site`.",
            ],
          },
          {
            t: "p",
            text: "Certificatul este valabil doar pentru `localhost.cts.md` și nu este o autoritate de certificare, deci nu poate garanta pentru niciun alt site. Cheia lui este creată pe Mac-ul tău și nu poate fi exportată. Dacă vrei să-l scoți, butonul `Elimină certificatul` din secțiunea `Jurnal tehnic` șterge certificatul, încrederea și cheia. Detaliile sunt pe pagina [Securitate](@security).",
          },
        ],
      },
      {
        id: "moldsign-server",
        h: "Dacă MoldSign Server rulează pe Mac",
        blocks: [
          {
            t: "p",
            text: "Pe aceeași adresă poate răspunde o singură aplicație, așa că Semna și MoldSign Server nu pot funcționa în același timp.",
          },
          {
            t: "steps",
            items: [
              "Dacă starea arată `MoldSign Server folosește această conexiune`, apasă `Înlocuiește MoldSign Server`.",
              "Semna oprește elementul de pornire al MoldSign Server și îl mută deoparte. Nu șterge nimic, MoldSign rămâne instalat.",
              "Dacă apare mesajul `MoldSign Server încă rulează. Închideți-l din pictograma din bara de meniu, apoi reîncercați.`, închide MoldSign Server din pictograma lui din bara de meniu și apasă din nou butonul.",
            ],
          },
          {
            t: "note",
            tone: "caution",
            text: "Cât timp serviciul MoldSign este oprit, MoldSign Desktop nu mai funcționează. Ca să-l folosești din nou, apasă `Restaurează MoldSign Server` în `Site-uri`. Butonul pune serviciul înapoi și oprește semnarea pe site-uri în Semna.",
          },
          { t: "p", text: "Dacă MoldSign Server nu pornea deloc pe Mac-ul tău, vezi [MoldSign Server nu funcționează pe Mac](@troubleshooting/moldsign-server-not-working)." },
        ],
      },
      {
        id: "pornire-la-autentificare",
        h: "Pornește Semna la autentificare",
        blocks: [
          { t: "p", text: "Site-urile pot ajunge la Semna doar cât aplicația rulează, așa că merită s-o pornești odată cu Mac-ul." },
          {
            t: "steps",
            items: [
              "În `Site-uri`, pornește `Pornește Semna la autentificare`.",
              "Când închizi fereastra, Semna rămâne în bara de meniu și continuă să răspundă site-urilor permise.",
            ],
          },
        ],
      },
      {
        id: "semneaza-pe-msign",
        h: "Semnează un document pe msign.gov.md cu tokenul",
        blocks: [
          { t: "p", text: "De aici procesul arată ca pe Windows, doar că aprobarea și codul PIN se fac în fereastra Semna." },
          {
            t: "steps",
            items: [
              "Conectează tokenul și deschide msign.gov.md în browser.",
              "Alege semnarea cu tokenul USB, opțiunea pe care o foloseai cu MoldSign.",
              "Prima dată, Semna te întreabă dacă msign.gov.md poate citi certificatul. Apasă `Partajează certificatul`. Semna întreabă o singură dată pentru fiecare site, iar partajarea se oprește oricând din `Site-uri` cu `Oprește partajarea`.",
              "Se deschide fereastra Semna cu titlul „msign.gov.md vă cere să semnați”. Vezi documentul PDF, formatul, dimensiunea, certificatul și amprenta SHA-256. Verifică că este documentul pe care l-ai pornit chiar tu.",
              "Introdu codul PIN al tokenului și apasă `Semnează și trimite site-ului`.",
              "Semna trimite semnătura înapoi doar către msign.gov.md, iar msign continuă procesul în pagina lui.",
            ],
          },
          {
            t: "list",
            items: [
              "Semna acceptă o singură cerere odată. O a doua cerere venită cât prima așteaptă este refuzată.",
              "O cerere fără răspuns se închide după 10 minute. Fereastra arată cât timp a mai rămas, iar site-ul poate înceta să aștepte mai devreme.",
              "Implicit, codul PIN nu este ținut minte și îl introduci la fiecare semnătură. Dacă bifezi `Ține minte PIN-ul pentru acest token`, data viitoare îl folosești cu Touch ID. PIN-ul salvat rămâne doar în Keychain-ul Mac-ului.",
              "Implicit, PDF-urile semnate pentru site-uri nu primesc ștampilă vizibilă, la fel ca la MoldSign. Dacă vrei una, pornește `Afișează o ștampilă pe PDF-urile semnate pentru site-uri` în `Site-uri`, secțiunea `Ștampilă`. O așezi apoi în fereastra de aprobare, înainte de PIN, iar Semna ține minte locul pentru fiecare site.",
              "Dacă serverul de marcă temporală nu răspunde, fereastra îți oferă `Semnează fără marcă temporală`. Semnătura se face tot cu certificatul tău, dar nu mai poate dovedi momentul semnării după ce certificatul expiră.",
              "Dacă ai semnat deja acel document, Semna te avertizează înainte, pentru că de obicei site-urile refuză a doua semnătură a aceleiași persoane.",
            ],
          },
        ],
      },
      {
        id: "daca-nu-merge",
        h: "Dacă semnarea pe msign.gov.md nu pornește",
        blocks: [
          { t: "p", text: "Semna îți arată ce a primit de la site, așa că începe cu lista din `Site-uri`." },
          {
            t: "list",
            items: [
              "Starea trebuie să fie `Activ, se așteaptă un site`. Dacă nu e, reia pașii de mai sus.",
              "Lista `Activitatea site-urilor` arată fiecare cerere și rezultatul ei, de exemplu `Semnătură trimisă site-ului` sau `PIN incorect`. Dacă lista rămâne goală când apeși pe msign, cererea nu a ajuns la Semna.",
              "Erorile afișate doar în pagina msign nu ajung la Semna. Le poți nota cu `Adaugă o eroare a site-ului`, ca să le ai lângă celelalte cereri.",
              "Pentru „Eroare necunoscută”, verifică întâi data de expirare a certificatului în panoul tokenului (apasă cipul tokenului din bara de instrumente). Vezi [Eroare necunoscută pe msign](@troubleshooting/msign-unknown-error).",
            ],
          },
          {
            t: "p",
            text: "Dacă tot nu merge, apasă `Copiază activitatea` în `Jurnal tehnic` și deschide o problemă pe [GitHub](https://github.com/Byteet/semna/issues). Raportul conține site-ul, rezultatul și formatul cererii, fără conținutul documentelor. Citește-l înainte să-l publici.",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Trebuie să dezinstalez MoldSign ca să semnez pe msign cu Semna?",
        a: "Nu. Semna doar oprește elementul de pornire al MoldSign Server și îl mută deoparte. Butonul `Restaurează MoldSign Server` îl pune înapoi exact cum era.",
      },
      {
        q: "Semna îmi ține minte codul PIN?",
        a: "Doar dacă alegi. Implicit PIN-ul se cere la fiecare semnătură. Cu `Ține minte PIN-ul pentru acest token`, rămâne în Keychain-ul Mac-ului și îl folosești cu Touch ID.",
      },
      {
        q: "De ce îmi cere macOS parola când pornesc semnarea pe site-uri?",
        a: "Ca browserul să aibă încredere în certificatul local al Semna. Acel certificat este valabil doar pentru localhost.cts.md și nu poate garanta pentru alt site.",
      },
      {
        q: "Merge și pe un Mac cu procesor Intel?",
        a: "Da. Semna este o aplicație universală și rulează pe macOS 15 sau mai nou, pe Mac-uri cu Intel și cu Apple Silicon. Driverul tokenului trebuie să aibă și el varianta pentru procesorul Mac-ului tău, iar Semna îți arată asta la `Drivere`.",
      },
      {
        q: "Semnătura făcută prin Semna este valabilă juridic?",
        a: "Valabilitatea vine din certificatul calificat emis de STISC, aflat pe tokenul tău. Semna doar folosește tokenul ca să facă semnătura și nu emite certificate.",
      },
    ],
    howTo: true,
  },
  ru: {
    slug: "msign-mac",
    title: "Как подписывать на msign.gov.md USB-токеном на Mac",
    metaTitle: "Как подписывать на msign.gov.md токеном на Mac",
    description:
      "Включите подпись на сайтах в Semna, доверьте локальный сертификат, замените MoldSign Server и подписывайте документы на msign.gov.md токеном на Mac.",
    lede:
      "Semna отвечает по тому локальному адресу, на котором msign.gov.md ищет MoldSign Server, поэтому подписывать на msign USB-токеном можно прямо с Mac. Подпись на сайтах включается один раз, а каждую подпись вы подтверждаете в Semna PIN-кодом.",
    sections: [
      {
        id: "inainte",
        h: "Что нужно для подписи на msign.gov.md с Mac",
        blocks: [
          { t: "p", text: "Проверьте эти пункты до первого документа, чтобы потом не искать проблему не там." },
          {
            t: "list",
            items: [
              "Mac с macOS 15 или новее, с Apple Silicon или Intel, на котором установлена Semna. См. [установку Semna на Mac](@guides/install-mac).",
              "Драйвер токена, установленный из официального источника производителя. Semna не содержит драйверов, нужный драйвер указан на странице [Драйверы](@drivers).",
              "Токен подключён и виден в кнопке токена на панели инструментов Semna, сертификат не просрочен. Просроченный сертификат чаще всего и вызывает «Eroare necunoscută» на msign.",
              "msign.gov.md уже есть в списке разрешённых сайтов. Добавлять его не нужно.",
            ],
          },
          {
            t: "note",
            tone: "info",
            text: "Подпись на сайтах проверена на msign.gov.md. Это не официальная интеграция STISC, а юридическую силу подписи даёт квалифицированный сертификат STISC на токене, а не Semna.",
          },
        ],
      },
      {
        id: "porneste-semnarea",
        h: "Включите подпись на сайтах в Semna",
        blocks: [
          { t: "p", text: "После установки функция выключена, поэтому ни один сайт не может обратиться к Semna без вашего согласия." },
          {
            t: "steps",
            items: [
              "Откройте Semna и выберите `Сайты` на панели инструментов.",
              "Включите переключатель `Разрешить подпись с сайтов`.",
              "Посмотрите на состояние под переключателем. `Включено, ожидание сайта` значит, что Semna готова. Если видите `Нужно ваше подтверждение в macOS` или `MoldSign Server использует это соединение`, выполните шаги из разделов ниже.",
            ],
          },
          {
            t: "p",
            text: "В разделе `Сайты` каждый разрешённый сайт показан со своим значком. Значки загружаются с самих сайтов, никогда через сторонние сервисы, и хранятся на этом Mac.",
          },
        ],
      },
      {
        id: "certificat-local",
        h: "Доверьте локальный сертификат Semna",
        blocks: [
          {
            t: "p",
            text: "Браузер обращается к Semna по https на `https://localhost.cts.md:18443`, адрес, который ведёт на ваш собственный Mac, и должен доверять сертификату, который Semna создаёт для этого адреса.",
          },
          {
            t: "steps",
            items: [
              "Когда состояние показывает `Нужно ваше подтверждение в macOS`, нажмите `Доверять сертификату`.",
              "macOS запросит пароль учётной записи. Введите его для подтверждения.",
              "Состояние сменится на `Включено, ожидание сайта`.",
            ],
          },
          {
            t: "p",
            text: "Сертификат действует только для `localhost.cts.md` и не является центром сертификации, поэтому не может подтверждать никакой другой сайт. Его ключ создаётся на вашем Mac и не может быть экспортирован. Кнопка `Удалить сертификат` в разделе `Технический журнал` удаляет сертификат, доверие к нему и ключ. Подробности на странице [Безопасность](@security).",
          },
        ],
      },
      {
        id: "moldsign-server",
        h: "Если на Mac работает MoldSign Server",
        blocks: [
          {
            t: "p",
            text: "По одному адресу может отвечать только одно приложение, поэтому Semna и MoldSign Server не работают одновременно.",
          },
          {
            t: "steps",
            items: [
              "Если состояние показывает `MoldSign Server использует это соединение`, нажмите `Заменить MoldSign Server`.",
              "Semna останавливает элемент автозапуска MoldSign Server и переносит его в сторону. Ничего не удаляется, MoldSign остаётся установленным.",
              "Если появится сообщение `MoldSign Server всё ещё работает. Закройте его через значок в строке меню и повторите.`, закройте MoldSign Server через его значок в строке меню и нажмите кнопку ещё раз.",
            ],
          },
          {
            t: "note",
            tone: "caution",
            text: "Пока служба MoldSign отключена, MoldSign Desktop не работает. Чтобы снова им пользоваться, нажмите `Восстановить MoldSign Server` в разделе `Сайты`. Кнопка возвращает службу и выключает подпись на сайтах в Semna.",
          },
          { t: "p", text: "Если MoldSign Server вообще не запускался на вашем Mac, см. [MoldSign Server не работает на Mac](@troubleshooting/moldsign-server-not-working)." },
        ],
      },
      {
        id: "pornire-la-autentificare",
        h: "Запуск Semna при входе в систему",
        blocks: [
          { t: "p", text: "Сайты могут связаться с Semna, только пока приложение запущено, поэтому удобно запускать его вместе с Mac." },
          {
            t: "steps",
            items: [
              "В разделе `Сайты` включите `Запускать Semna при входе`.",
              "Если закрыть окно, Semna остаётся в строке меню и продолжает отвечать разрешённым сайтам.",
            ],
          },
        ],
      },
      {
        id: "semneaza-pe-msign",
        h: "Подпишите документ на msign.gov.md токеном",
        blocks: [
          { t: "p", text: "Дальше всё похоже на Windows, только подтверждение и PIN-код вводятся в окне Semna." },
          {
            t: "steps",
            items: [
              "Подключите токен и откройте msign.gov.md в браузере.",
              "Выберите подпись USB-токеном, тот вариант, которым вы пользовались с MoldSign.",
              "В первый раз Semna спросит, может ли msign.gov.md прочитать ваш сертификат. Нажмите `Передать сертификат`. Semna спрашивает один раз для каждого сайта, а прекратить передачу можно в разделе `Сайты` кнопкой `Прекратить передачу`.",
              "Откроется окно Semna с заголовком «msign.gov.md просит вас подписать». В нём видны PDF-документ, формат, размер, сертификат и отпечаток SHA-256. Убедитесь, что это тот документ, который вы сами начали подписывать.",
              "Введите PIN-код токена и нажмите `Подписать и отправить на сайт`.",
              "Semna возвращает подпись только msign.gov.md, и msign продолжает процесс на своей странице.",
            ],
          },
          {
            t: "list",
            items: [
              "Semna принимает только один запрос за раз. Второй запрос, пришедший, пока первый ждёт, отклоняется.",
              "Запрос без ответа закрывается через 10 минут. Окно показывает оставшееся время, а сайт может перестать ждать раньше.",
              "По умолчанию PIN-код не запоминается, его нужно вводить при каждой подписи. Если отметить `Запомнить PIN для этого токена`, в следующий раз можно использовать Touch ID. Сохранённый PIN хранится только в Связке ключей Mac.",
              "По умолчанию PDF, подписанные для сайтов, не получают видимого штампа, как и в MoldSign. Если он нужен, включите `Показывать штамп на PDF, подписанных для сайтов` в разделе `Сайты`, группа `Штамп`. Тогда штамп размещается в окне подтверждения перед вводом PIN, и Semna запоминает место для каждого сайта.",
              "Если сервер меток времени не отвечает, окно предложит `Подписать без метки времени`. Подпись всё равно делается вашим сертификатом, но после истечения сертификата уже не докажет момент подписания.",
              "Если вы уже подписали этот документ, Semna заранее предупредит, потому что сайты обычно отклоняют вторую подпись того же лица.",
            ],
          },
        ],
      },
      {
        id: "daca-nu-merge",
        h: "Если подпись на msign.gov.md не запускается",
        blocks: [
          { t: "p", text: "Semna показывает, что именно пришло от сайта, поэтому начните со списка в разделе `Сайты`." },
          {
            t: "list",
            items: [
              "Состояние должно быть `Включено, ожидание сайта`. Если нет, повторите шаги выше.",
              "Список `Активность сайтов` показывает каждый запрос и его результат, например `Подпись отправлена на сайт` или `Неверный PIN`. Если список пуст после нажатия кнопки на msign, запрос до Semna не дошёл.",
              "Ошибки, которые msign показывает только на своей странице, до Semna не доходят. Их можно записать кнопкой `Добавить ошибку сайта`, чтобы они были рядом с остальными запросами.",
              "При «Eroare necunoscută» сначала проверьте срок действия сертификата в панели токена (нажмите кнопку токена на панели инструментов). См. [Eroare necunoscută на msign](@troubleshooting/msign-unknown-error).",
            ],
          },
          {
            t: "p",
            text: "Если ничего не помогло, нажмите `Скопировать журнал` в разделе `Технический журнал` и создайте issue на [GitHub](https://github.com/Byteet/semna/issues). В отчёте есть сайт, результат и формат запроса, но нет содержимого документов. Прочитайте его перед публикацией.",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Нужно ли удалять MoldSign, чтобы подписывать на msign через Semna?",
        a: "Нет. Semna только останавливает элемент автозапуска MoldSign Server и переносит его в сторону. Кнопка `Восстановить MoldSign Server` возвращает всё как было.",
      },
      {
        q: "Semna запоминает PIN-код?",
        a: "Только если вы так решите. По умолчанию PIN запрашивается при каждой подписи. С `Запомнить PIN для этого токена` он хранится в Связке ключей Mac и подставляется по Touch ID.",
      },
      {
        q: "Почему macOS просит пароль при включении подписи на сайтах?",
        a: "Чтобы браузер доверял локальному сертификату Semna. Этот сертификат действует только для localhost.cts.md и не может подтверждать другие сайты.",
      },
      {
        q: "Работает ли это на Mac с процессором Intel?",
        a: "Да. Semna это универсальное приложение для macOS 15 и новее, оно работает на Mac с Intel и с Apple Silicon. Драйверу токена тоже нужна версия для процессора вашего Mac, Semna показывает это во вкладке `Драйверы`.",
      },
      {
        q: "Имеет ли подпись через Semna юридическую силу?",
        a: "Юридическую силу даёт квалифицированный сертификат STISC на вашем токене. Semna только использует токен для подписи и сертификаты не выдаёт.",
      },
    ],
    howTo: true,
  },
  en: {
    slug: "msign-mac",
    title: "How to sign on msign.gov.md with a USB token on a Mac",
    metaTitle: "Sign on msign.gov.md with a USB token on a Mac",
    description:
      "Turn on website signing in Semna, trust its local certificate, replace MoldSign Server and sign documents on msign.gov.md with your USB token on a Mac.",
    lede:
      "Semna answers on the local address where msign.gov.md looks for MoldSign Server, so you can sign on msign with your USB token straight from your Mac. You turn website signing on once, then approve each signature in Semna with your PIN.",
    sections: [
      {
        id: "inainte",
        h: "What you need to sign on msign.gov.md from a Mac",
        blocks: [
          { t: "p", text: "Check these before your first document, so you don't look for a problem in the wrong place later." },
          {
            t: "list",
            items: [
              "A Mac with macOS 15 or later, Apple Silicon or Intel, with Semna installed. See [installing Semna on a Mac](@guides/install-mac).",
              "Your token's driver, installed from the manufacturer's official source. Semna does not include drivers, and the [Drivers](@drivers) page shows which one you need.",
              "The token plugged in and visible in the token chip in Semna's toolbar, with a certificate that has not expired. An expired certificate is the most common cause of \"Eroare necunoscută\" on msign.",
              "msign.gov.md is already on the allowed websites list. You don't need to add it.",
            ],
          },
          {
            t: "note",
            tone: "info",
            text: "Website signing was tested on msign.gov.md. It is not an official STISC integration, and the legal validity of the signature comes from the qualified STISC certificate on your token, not from Semna.",
          },
        ],
      },
      {
        id: "porneste-semnarea",
        h: "Turn on website signing in Semna",
        blocks: [
          { t: "p", text: "It is off after installation, so no website can reach Semna until you agree." },
          {
            t: "steps",
            items: [
              "Open Semna and choose `Websites` in the toolbar.",
              "Turn on `Allow signing from websites`.",
              "Look at the status under the toggle. `On, waiting for a website` means Semna is ready. If you see `Needs your approval in macOS` or `MoldSign Server is using this connection`, follow the sections below.",
            ],
          },
          {
            t: "p",
            text: "In `Websites`, each allowed website shows with its own icon. Icons are downloaded from each website itself, never through another service, and kept on your Mac.",
          },
        ],
      },
      {
        id: "certificat-local",
        h: "Trust Semna's local certificate",
        blocks: [
          {
            t: "p",
            text: "Your browser talks to Semna over https on `https://localhost.cts.md:18443`, an address that leads to your own Mac, and it has to trust the certificate Semna creates for that address.",
          },
          {
            t: "steps",
            items: [
              "When the status reads `Needs your approval in macOS`, click `Trust certificate`.",
              "macOS asks for your account password. Enter it to confirm.",
              "The status changes to `On, waiting for a website`.",
            ],
          },
          {
            t: "p",
            text: "The certificate is valid only for `localhost.cts.md` and is not a certificate authority, so it cannot vouch for any other site. Its key is created on your Mac and cannot be exported. If you want it gone, `Remove certificate` under `Technical log` deletes the certificate, its trust and its key. More on the [Security](@security) page.",
          },
        ],
      },
      {
        id: "moldsign-server",
        h: "If MoldSign Server is running on your Mac",
        blocks: [
          {
            t: "p",
            text: "Only one app can answer on that address, so Semna and MoldSign Server cannot run at the same time.",
          },
          {
            t: "steps",
            items: [
              "If the status reads `MoldSign Server is using this connection`, click `Replace MoldSign Server`.",
              "Semna stops MoldSign Server's login item and moves it aside. Nothing is deleted and MoldSign stays installed.",
              "If you see `MoldSign Server is still running. Quit it from its menu bar icon, then try again.`, quit MoldSign Server from its menu bar icon and click the button again.",
            ],
          },
          {
            t: "note",
            tone: "caution",
            text: "While MoldSign's service is switched off, MoldSign Desktop does not work. To use it again, click `Restore MoldSign Server` in `Websites`. This brings the service back and turns website signing in Semna off.",
          },
          { t: "p", text: "If MoldSign Server never started on your Mac in the first place, see [MoldSign Server not working on a Mac](@troubleshooting/moldsign-server-not-working)." },
        ],
      },
      {
        id: "pornire-la-autentificare",
        h: "Start Semna when you log in",
        blocks: [
          { t: "p", text: "Websites can only reach Semna while it is running, so it helps to start it with your Mac." },
          {
            t: "steps",
            items: [
              "In `Websites`, turn on `Start Semna when I log in`.",
              "When you close the window, Semna stays in the menu bar and keeps answering allowed websites.",
            ],
          },
        ],
      },
      {
        id: "semneaza-pe-msign",
        h: "Sign a document on msign.gov.md with your token",
        blocks: [
          { t: "p", text: "From here it works much as on Windows, except that the approval and the PIN happen in a Semna window." },
          {
            t: "steps",
            items: [
              "Plug in the token and open msign.gov.md in your browser.",
              "Choose signing with the USB token, the option you used with MoldSign.",
              "The first time, Semna asks whether msign.gov.md may read your certificate. Click `Share certificate`. Semna asks once per website, and you can stop sharing at any time in `Websites` with `Stop sharing`.",
              "A Semna window titled \"msign.gov.md asks you to sign\" opens. It shows the PDF, the format, the size, the certificate and the SHA-256 fingerprint. Check that it is the document you started yourself.",
              "Enter your token PIN and click `Sign and send to the website`.",
              "Semna returns the signature only to msign.gov.md, and msign carries on in its own page.",
            ],
          },
          {
            t: "list",
            items: [
              "Semna handles one request at a time. A second request that arrives while the first is waiting is refused.",
              "An unanswered request closes after 10 minutes. The window shows the time left, and the website may stop waiting sooner.",
              "By default the PIN is not remembered, and you type it for every signature. If you tick `Remember PIN for this token`, you can use Touch ID next time. A saved PIN stays only in your Mac's Keychain.",
              "By default, PDFs signed for websites get no visible stamp, as with MoldSign. If you want one, turn on `Show a stamp on PDFs signed for websites` in `Websites`, under `Stamp`. You then place it in the approval window before the PIN, and Semna remembers the spot for each website.",
              "If the timestamp server does not answer, the window offers `Sign without timestamp`. The signature is still made with your certificate, but it cannot prove when you signed once the certificate expires.",
              "If you already signed that document, Semna warns you first, because websites usually refuse a second signature from the same person.",
            ],
          },
        ],
      },
      {
        id: "daca-nu-merge",
        h: "If signing on msign.gov.md does not start",
        blocks: [
          { t: "p", text: "Semna shows what it received from the website, so start with the lists in `Websites`." },
          {
            t: "list",
            items: [
              "The status should be `On, waiting for a website`. If not, go through the steps above again.",
              "The `Website activity` list shows each request and its outcome, such as `Signature sent to the website` or `Incorrect PIN`. If the list stays empty after you click on msign, the request never reached Semna.",
              "Errors that msign shows only on its own page never reach Semna. You can note them with `Add website error`, so they sit next to the other requests.",
              "For \"Eroare necunoscută\", check the certificate's expiry date in the token panel first (click the token chip in the toolbar). See [Unknown error on msign](@troubleshooting/msign-unknown-error).",
            ],
          },
          {
            t: "p",
            text: "If it still fails, click `Copy activity` under `Technical log` and open an issue on [GitHub](https://github.com/Byteet/semna/issues). The report holds the website, the outcome and the request format, with no document contents. Read it before you post it.",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Do I have to uninstall MoldSign to sign on msign with Semna?",
        a: "No. Semna only stops MoldSign Server's login item and moves it aside. `Restore MoldSign Server` puts it back exactly as it was.",
      },
      {
        q: "Does Semna remember my PIN?",
        a: "Only if you choose. By default the PIN is asked for every signature. With `Remember PIN for this token`, it stays in your Mac's Keychain and you use it with Touch ID.",
      },
      {
        q: "Why does macOS ask for my password when I turn on website signing?",
        a: "So that your browser trusts Semna's local certificate. That certificate is valid only for localhost.cts.md and cannot vouch for any other site.",
      },
      {
        q: "Does it work on an Intel Mac?",
        a: "Yes. Semna is a universal app for macOS 15 or later and runs on Intel and Apple Silicon Macs. The token's driver needs a version for your Mac's processor too, and Semna shows this under `Drivers`.",
      },
      {
        q: "Is a signature made through Semna legally valid?",
        a: "Validity comes from the qualified certificate issued by STISC on your token. Semna only uses the token to make the signature and issues no certificates.",
      },
    ],
    howTo: true,
  },
};

export default article;
