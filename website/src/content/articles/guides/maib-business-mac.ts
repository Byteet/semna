import type { ArticleSet } from "../../types";

const article: ArticleSet = {
  id: "maib-business-mac",
  updated: "2026-11-28",
  related: [
    "troubleshooting/moldsign-2-4-14",
    "guides/msign-mac",
    "troubleshooting/moldsign-server-not-working",
    "guides/install-mac",
    "security",
  ],
  ro: {
    slug: "maib-business-mac",
    title: "maib business: semnare cu cheia USB pe Mac",
    metaTitle: "maib business pe Mac: login și semnare cu cheia USB",
    description:
      "maib business pe Mac după oprirea SMS: Semna răspunde pe http://localhost.cts.md:18480, adresa folosită de business.maib.md. Adaugi site-ul și aprobi cu PIN.",
    lede:
      "business.maib.md caută MoldSign pe adresa locală `http://localhost.cts.md:18480`, iar Semna răspunde și pe ea. Pornești semnarea pe site-uri, adaugi site-ul maib în lista celor permise și aprobi fiecare cerere în Semna cu codul PIN al cheii USB.",
    sections: [
      {
        id: "ce-s-a-schimbat",
        h: "Ce s-a schimbat la maib business în 2026",
        blocks: [
          {
            t: "p",
            text: "maib business a încheiat autentificarea prin SMS pe 01.07.2026, iar pe 20.11.2026 a recomandat clienților să nu actualizeze MoldSign la versiunea 2.4.14.",
          },
          {
            t: "p",
            text: "Dacă intri în maib business cu cheia USB, adică tokenul de semnătură electronică, browserul are nevoie de un program pe Mac care să răspundă în locul MoldSign Server. Semna poate face asta, fără Java și fără MoldSign instalat. Despre versiunea 2.4.14 găsești detalii în [MoldSign 2.4.14](@troubleshooting/moldsign-2-4-14).",
          },
          {
            t: "note",
            tone: "info",
            text: "Semna este gândită să răspundă pe adresele locale pe care le folosește business.maib.md. Semnarea pe site-uri a fost testată pe msign.gov.md, nu încă pe maib business. Dacă ceva nu merge, spune-ne pe [GitHub](https://github.com/Byteet/semna/issues).",
          },
        ],
      },
      {
        id: "portul-18480",
        h: "Cum ajunge business.maib.md la Semna pe portul 18480",
        blocks: [
          {
            t: "p",
            text: "Majoritatea site-urilor folosesc adresa securizată `https://localhost.cts.md:18443`, dar business.maib.md folosește adresa simplă `http://localhost.cts.md:18480`, pe care MoldSign o deschide și ea.",
          },
          {
            t: "list",
            items: [
              "Când pornești semnarea pe site-uri, Semna ascultă pe ambele adrese.",
              "Adresa 18480 acceptă conexiuni doar de pe acest Mac. Nimic din rețea nu se poate conecta la ea.",
              "Se aplică aceleași reguli ca pe adresa securizată: lista de site-uri permise, verificarea numelui de gazdă, întrebarea despre partajarea certificatului și aprobarea cu cod PIN.",
              "Pe această adresă legătura dintre browser și Semna nu este criptată, dar nu iese din Mac-ul tău.",
            ],
          },
          { t: "p", text: "Pagina [Securitate](@security) explică de ce există această excepție și ce protejează Semna." },
        ],
      },
      {
        id: "pregatire",
        h: "Pregătește Semna pentru maib business pe Mac",
        blocks: [
          { t: "p", text: "Pașii sunt aceiași ca pentru msign.gov.md și îi faci o singură dată." },
          {
            t: "steps",
            items: [
              "Instalează Semna și driverul cheii USB de la producător. Vezi [instalarea pe Mac](@guides/install-mac) și pagina [Drivere](@drivers).",
              "Deschide Semna, alege `Site-uri` în bara de instrumente și pornește `Permite semnarea de pe site-uri`.",
              "Dacă starea arată `Necesită aprobarea dvs. în macOS`, apasă `Acordă încredere certificatului` și introdu parola Mac-ului. Semna nu deschide nicio adresă, nici pe cea pentru maib, până nu faci acest pas.",
              "Dacă starea arată `MoldSign Server folosește această conexiune`, apasă `Înlocuiește MoldSign Server`. Semna oprește elementul de pornire al MoldSign Server și îl mută deoparte, iar MoldSign Desktop nu mai funcționează până apeși `Restaurează MoldSign Server`.",
              "Pornește `Pornește Semna la autentificare`, ca site-ul să găsească Semna și după repornirea Mac-ului.",
            ],
          },
          { t: "p", text: "Pașii explicați pe larg, cu ce înseamnă fiecare stare, sunt în ghidul [msign.gov.md pe Mac](@guides/msign-mac)." },
        ],
      },
      {
        id: "adauga-site",
        h: "Adaugă business.maib.md în lista de site-uri permise",
        blocks: [
          {
            t: "p",
            text: "La început doar msign.gov.md este permis, așa că Semna refuză business.maib.md până îl adaugi tu.",
          },
          {
            t: "steps",
            items: [
              "În `Site-uri`, la `Site-uri permise`, scrie `business.maib.md` în câmpul de adresă și apasă `Adaugă`. Semna îl transformă în `https://business.maib.md`.",
              "Semna întreabă „Permiteți site-ului business.maib.md să ceară semnături?”. Verifică adresa literă cu literă, apoi apasă `Adaugă`.",
              "Adresa apare în listă cu un lacăt. Din acel moment site-ul poate cere semnături, dar fiecare are nevoie de aprobarea ta și de codul PIN.",
            ],
          },
          {
            t: "p",
            text: "Chiar dacă business.maib.md vorbește cu Semna pe adresa http, în listă intră adresa https a paginii maib, pentru că pe aceea o trimite browserul. Lista nu acceptă adrese http și nici metacaractere precum `*.maib.md`.",
          },
          {
            t: "p",
            text: "Meniul `Din lista MoldSign` conține și `https://business-sso.maib.md`. Dacă bara browserului arată acea adresă când te autentifici, adaug-o și pe ea. Cea mai sigură cale: dacă Semna a refuzat deja site-ul, adresa lui exactă apare la `Site-uri blocate`, iar butonul `Permite` de lângă ea o adaugă după aceeași confirmare.",
          },
        ],
      },
      {
        id: "autentificare-semnare",
        h: "Autentificarea și semnarea în maib business cu tokenul",
        blocks: [
          { t: "p", text: "După ce site-ul este permis, intri în cont ca de obicei, iar Semna îți cere aprobarea." },
          {
            t: "steps",
            items: [
              "Conectează cheia USB și deschide business.maib.md în browser.",
              "Alege intrarea cu cheia USB.",
              "Prima dată, Semna te întreabă dacă site-ul poate citi certificatul. Apasă `Partajează certificatul`. Site-ul vede numele tău și celelalte date din certificat, dar nu poate semna nimic fără aprobarea ta.",
              "Se deschide fereastra Semna cu numele site-ului care cere semnătura. La autentificare vezi de obicei date scurte, nu un document, iar Semna spune asta.",
              "Introdu codul PIN și apasă `Semnează și trimite site-ului`.",
            ],
          },
          {
            t: "list",
            items: [
              "Semna răspunde la o singură cerere odată, iar o cerere fără răspuns se închide după 10 minute.",
              "Implicit, codul PIN nu este ținut minte și îl introduci la fiecare semnătură. Dacă bifezi `Ține minte PIN-ul pentru acest token`, data viitoare îl folosești cu Touch ID. PIN-ul salvat rămâne doar în Keychain-ul Mac-ului.",
              "Semnătura se întoarce doar la site-ul care a cerut-o.",
            ],
          },
        ],
      },
      {
        id: "port-ocupat",
        h: "Mesajul că portul 18480 este folosit de altă aplicație",
        blocks: [
          { t: "p", text: "Dacă altă aplicație ține deja adresa 18480, Semna răspunde pe adresa securizată, dar maib nu o poate găsi, iar în `Site-uri` apare:" },
          {
            t: "error",
            text: "Semna răspunde site-urilor pe adresa securizată, dar altă aplicație folosește a doua adresă MoldSign (portul 18480), deci site-urile care o folosesc, precum business.maib.md, nu pot ajunge la Semna.",
            source: "Semna",
          },
          {
            t: "steps",
            items: [
              "Închide MoldSign Server din pictograma lui din bara de meniu, dacă încă rulează, sau folosește `Înlocuiește MoldSign Server` când apare.",
              "Oprește și pornește din nou `Permite semnarea de pe site-uri`. Semna mai încearcă singură câteva secunde, apoi afișează mesajul dacă portul rămâne ocupat.",
              "Dacă mesajul rămâne, repornește Mac-ul și deschide doar Semna, apoi încearcă din nou.",
            ],
          },
        ],
      },
      {
        id: "verificare-raportare",
        h: "Cum vezi dacă cererea a ajuns și unde raportezi probleme",
        blocks: [
          { t: "p", text: "Semna notează fiecare cerere, așa că poți vedea dacă maib a ajuns până la ea." },
          {
            t: "list",
            items: [
              "Dacă business.maib.md apare la `Site-uri blocate`, cererea a ajuns, dar adresa nu era permisă. Folosește `Permite`.",
              "Lista `Activitatea site-urilor` arată cererile acceptate și rezultatul lor, de exemplu `Semnătură trimisă site-ului`, `PIN incorect` sau `Fără răspuns la timp`.",
              "Dacă nu apare nimic nicăieri, cererea nu a ajuns la Semna. Verifică starea și mesajul despre portul 18480.",
              "Erorile afișate doar în pagina maib nu ajung la Semna. Le poți nota cu `Adaugă o eroare a site-ului`.",
            ],
          },
          {
            t: "p",
            text: "Pentru un raport, apasă `Copiază activitatea` în `Jurnal tehnic` și deschide o problemă pe [GitHub](https://github.com/Byteet/semna/issues). Raportul nu conține documente sau codul PIN. Citește-l înainte să-l publici.",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Trebuie să actualizez MoldSign la 2.4.14 pentru maib business?",
        a: "Semna nu depinde de MoldSign și nici de versiunea lui, pentru că răspunde ea însăși în locul MoldSign Server. maib a recomandat pe 20.11.2026 să nu actualizezi MoldSign la 2.4.14.",
      },
      {
        q: "De ce maib folosește http și nu https?",
        a: "business.maib.md folosește adresa locală `http://localhost.cts.md:18480`, pe care o deschide și MoldSign. Semna o acceptă doar de pe acest Mac și aplică aceleași verificări ca pe adresa https.",
      },
      {
        q: "Pot folosi MoldSign Desktop în paralel cu Semna?",
        a: "Nu în același timp. Pe adresele locale poate răspunde o singură aplicație. `Restaurează MoldSign Server` pune MoldSign înapoi și oprește semnarea pe site-uri în Semna.",
      },
      {
        q: "Este sigur să adaug business.maib.md în listă?",
        a: "Site-ul poate vedea certificatul tău, inclusiv numele, când îl cere. Nu poate semna nimic fără aprobarea ta în fereastra Semna și fără codul PIN.",
      },
    ],
    howTo: true,
  },
  ru: {
    slug: "maib-business-mac",
    title: "maib business: подпись USB-ключом на Mac",
    metaTitle: "maib business на Mac: вход и подпись USB-ключом",
    description:
      "maib business на Mac после отмены SMS: Semna отвечает на http://localhost.cts.md:18480, адрес business.maib.md. Добавьте сайт и подтверждайте PIN-кодом.",
    lede:
      "business.maib.md ищет MoldSign по локальному адресу `http://localhost.cts.md:18480`, и Semna отвечает и на нём. Включите подпись на сайтах, добавьте сайт maib в список разрешённых и подтверждайте каждый запрос в Semna PIN-кодом USB-ключа.",
    sections: [
      {
        id: "ce-s-a-schimbat",
        h: "Что изменилось в maib business в 2026 году",
        blocks: [
          {
            t: "p",
            text: "maib business прекратил вход по SMS 01.07.2026, а 20.11.2026 посоветовал клиентам не обновлять MoldSign до версии 2.4.14.",
          },
          {
            t: "p",
            text: "Если вы входите в maib business с USB-ключом, то есть токеном электронной подписи, браузеру нужна программа на Mac, которая отвечает вместо MoldSign Server. Semna умеет это делать без Java и без установленного MoldSign. Подробнее о версии 2.4.14 в статье [MoldSign 2.4.14](@troubleshooting/moldsign-2-4-14).",
          },
          {
            t: "note",
            tone: "info",
            text: "Semna рассчитана на ответы по тем локальным адресам, которые использует business.maib.md. Подпись на сайтах проверена на msign.gov.md, на maib business пока нет. Если что-то не работает, сообщите на [GitHub](https://github.com/Byteet/semna/issues).",
          },
        ],
      },
      {
        id: "portul-18480",
        h: "Как business.maib.md связывается с Semna через порт 18480",
        blocks: [
          {
            t: "p",
            text: "Большинство сайтов используют защищённый адрес `https://localhost.cts.md:18443`, а business.maib.md использует простой адрес `http://localhost.cts.md:18480`, который открывает и MoldSign.",
          },
          {
            t: "list",
            items: [
              "Когда подпись на сайтах включена, Semna слушает оба адреса.",
              "Адрес 18480 принимает подключения только с этого Mac. Из сети к нему подключиться нельзя.",
              "Действуют те же правила, что и на защищённом адресе: список разрешённых сайтов, проверка имени хоста, вопрос о передаче сертификата и подтверждение PIN-кодом.",
              "На этом адресе связь между браузером и Semna не шифруется, но она не выходит за пределы вашего Mac.",
            ],
          },
          { t: "p", text: "На странице [Безопасность](@security) объяснено, зачем нужно это исключение и что защищает Semna." },
        ],
      },
      {
        id: "pregatire",
        h: "Подготовьте Semna для maib business на Mac",
        blocks: [
          { t: "p", text: "Шаги те же, что и для msign.gov.md, и выполняются один раз." },
          {
            t: "steps",
            items: [
              "Установите Semna и драйвер USB-ключа от производителя. См. [установку на Mac](@guides/install-mac) и страницу [Драйверы](@drivers).",
              "Откройте Semna, выберите `Сайты` на панели инструментов и включите `Разрешить подпись с сайтов`.",
              "Если состояние показывает `Нужно ваше подтверждение в macOS`, нажмите `Доверять сертификату` и введите пароль Mac. Пока этот шаг не сделан, Semna не открывает ни один адрес, в том числе адрес для maib.",
              "Если состояние показывает `MoldSign Server использует это соединение`, нажмите `Заменить MoldSign Server`. Semna останавливает элемент автозапуска MoldSign Server и переносит его в сторону, а MoldSign Desktop не работает, пока вы не нажмёте `Восстановить MoldSign Server`.",
              "Включите `Запускать Semna при входе`, чтобы сайт находил Semna и после перезагрузки Mac.",
            ],
          },
          { t: "p", text: "Подробно, с объяснением каждого состояния, шаги описаны в руководстве [msign.gov.md на Mac](@guides/msign-mac)." },
        ],
      },
      {
        id: "adauga-site",
        h: "Добавьте business.maib.md в список разрешённых сайтов",
        blocks: [
          {
            t: "p",
            text: "Изначально разрешён только msign.gov.md, поэтому Semna отклоняет business.maib.md, пока вы его не добавите.",
          },
          {
            t: "steps",
            items: [
              "В разделе `Сайты`, в блоке `Разрешённые сайты`, введите `business.maib.md` в поле адреса и нажмите `Добавить`. Semna превратит его в `https://business.maib.md`.",
              "Semna спросит «Разрешить сайту business.maib.md запрашивать подписи?». Проверьте адрес побуквенно и нажмите `Добавить`.",
              "Адрес появится в списке с замком. С этого момента сайт может запрашивать подписи, но каждая требует вашего подтверждения и PIN-кода.",
            ],
          },
          {
            t: "p",
            text: "Хотя business.maib.md обращается к Semna по адресу http, в список вносится https-адрес страницы maib, потому что именно его отправляет браузер. Список не принимает адреса http и шаблоны вроде `*.maib.md`.",
          },
          {
            t: "p",
            text: "В меню `Из списка MoldSign` есть и `https://business-sso.maib.md`. Если при входе в адресной строке браузера стоит этот адрес, добавьте и его. Самый надёжный способ: если Semna уже отклонила сайт, его точный адрес появится в блоке `Заблокированные сайты`, и кнопка `Разрешить` рядом добавит его после того же подтверждения.",
          },
        ],
      },
      {
        id: "autentificare-semnare",
        h: "Вход и подпись в maib business токеном",
        blocks: [
          { t: "p", text: "Когда сайт разрешён, вы входите в аккаунт как обычно, а Semna просит подтверждение." },
          {
            t: "steps",
            items: [
              "Подключите USB-ключ и откройте business.maib.md в браузере.",
              "Выберите вход с USB-ключом.",
              "В первый раз Semna спросит, может ли сайт прочитать ваш сертификат. Нажмите `Передать сертификат`. Сайт увидит ваше имя и другие данные сертификата, но ничего не сможет подписать без вашего подтверждения.",
              "Откроется окно Semna с именем сайта, который просит подпись. При входе обычно подписываются короткие данные, а не документ, и Semna об этом сообщает.",
              "Введите PIN-код и нажмите `Подписать и отправить на сайт`.",
            ],
          },
          {
            t: "list",
            items: [
              "Semna обрабатывает только один запрос за раз, а запрос без ответа закрывается через 10 минут.",
              "По умолчанию PIN-код не запоминается, его нужно вводить при каждой подписи. Если отметить `Запомнить PIN для этого токена`, в следующий раз можно использовать Touch ID. Сохранённый PIN хранится только в Связке ключей Mac.",
              "Подпись возвращается только тому сайту, который её запросил.",
            ],
          },
        ],
      },
      {
        id: "port-ocupat",
        h: "Сообщение о том, что порт 18480 занят другим приложением",
        blocks: [
          { t: "p", text: "Если адрес 18480 уже занят другим приложением, Semna отвечает по защищённому адресу, но maib её не находит, а в разделе `Сайты` появляется сообщение:" },
          {
            t: "error",
            text: "Semna отвечает сайтам по защищённому адресу, но второй адрес MoldSign (порт 18480) занят другим приложением, поэтому сайты, которые его используют, например business.maib.md, не могут связаться с Semna.",
            source: "Semna",
          },
          {
            t: "steps",
            items: [
              "Закройте MoldSign Server через его значок в строке меню, если он ещё работает, или нажмите `Заменить MoldSign Server`, когда кнопка появится.",
              "Выключите и снова включите `Разрешить подпись с сайтов`. Semna сама пробует ещё несколько секунд и показывает сообщение, если порт остаётся занят.",
              "Если сообщение не исчезает, перезагрузите Mac, откройте только Semna и попробуйте снова.",
            ],
          },
        ],
      },
      {
        id: "verificare-raportare",
        h: "Как проверить, дошёл ли запрос, и куда сообщить о проблеме",
        blocks: [
          { t: "p", text: "Semna записывает каждый запрос, поэтому видно, дошёл ли до неё maib." },
          {
            t: "list",
            items: [
              "Если business.maib.md появился в блоке `Заблокированные сайты`, запрос дошёл, но адрес не был разрешён. Нажмите `Разрешить`.",
              "Список `Активность сайтов` показывает принятые запросы и их результат, например `Подпись отправлена на сайт`, `Неверный PIN` или `Нет ответа вовремя`.",
              "Если нигде ничего нет, запрос до Semna не дошёл. Проверьте состояние и сообщение о порте 18480.",
              "Ошибки, которые maib показывает только на своей странице, до Semna не доходят. Их можно записать кнопкой `Добавить ошибку сайта`.",
            ],
          },
          {
            t: "p",
            text: "Для отчёта нажмите `Скопировать журнал` в разделе `Технический журнал` и создайте issue на [GitHub](https://github.com/Byteet/semna/issues). В отчёте нет документов и PIN-кода. Прочитайте его перед публикацией.",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Нужно ли обновлять MoldSign до 2.4.14 для maib business?",
        a: "Semna не зависит от MoldSign и его версии, потому что сама отвечает вместо MoldSign Server. 20.11.2026 maib посоветовал не обновлять MoldSign до 2.4.14.",
      },
      {
        q: "Почему maib использует http, а не https?",
        a: "business.maib.md использует локальный адрес `http://localhost.cts.md:18480`, который открывает и MoldSign. Semna принимает подключения на нём только с этого Mac и применяет те же проверки, что и на адресе https.",
      },
      {
        q: "Можно ли пользоваться MoldSign Desktop параллельно с Semna?",
        a: "Не одновременно. На локальных адресах может отвечать только одно приложение. `Восстановить MoldSign Server` возвращает MoldSign и выключает подпись на сайтах в Semna.",
      },
      {
        q: "Безопасно ли добавлять business.maib.md в список?",
        a: "Сайт может видеть ваш сертификат, включая имя, когда запрашивает его. Подписать что-либо без вашего подтверждения в окне Semna и без PIN-кода он не может.",
      },
    ],
    howTo: true,
  },
  en: {
    slug: "maib-business-mac",
    title: "maib business: signing with your USB key on a Mac",
    metaTitle: "maib business on a Mac: sign in and sign with a USB key",
    description:
      "maib business on a Mac after SMS login ended: Semna answers on http://localhost.cts.md:18480, the address business.maib.md uses. Allow it, approve with PIN.",
    lede:
      "business.maib.md looks for MoldSign on the local address `http://localhost.cts.md:18480`, and Semna answers there too. Turn on website signing, add the maib site to the allowed list, and approve each request in Semna with your USB key's PIN.",
    sections: [
      {
        id: "ce-s-a-schimbat",
        h: "What changed at maib business in 2026",
        blocks: [
          {
            t: "p",
            text: "maib business ended SMS login on 01.07.2026, and on 20.11.2026 advised clients not to update MoldSign to version 2.4.14.",
          },
          {
            t: "p",
            text: "If you sign in to maib business with a USB key, meaning your electronic signature token, your browser needs a program on the Mac that answers in place of MoldSign Server. Semna can do that, with no Java and no MoldSign installed. For more on version 2.4.14, see [MoldSign 2.4.14](@troubleshooting/moldsign-2-4-14).",
          },
          {
            t: "note",
            tone: "info",
            text: "Semna is designed to answer on the local addresses business.maib.md uses. Website signing was tested on msign.gov.md, not yet on maib business. If something does not work, tell us on [GitHub](https://github.com/Byteet/semna/issues).",
          },
        ],
      },
      {
        id: "portul-18480",
        h: "How business.maib.md reaches Semna on port 18480",
        blocks: [
          {
            t: "p",
            text: "Most websites use the secure address `https://localhost.cts.md:18443`, but business.maib.md uses the plain address `http://localhost.cts.md:18480`, which MoldSign also opens.",
          },
          {
            t: "list",
            items: [
              "When website signing is on, Semna listens on both addresses.",
              "The 18480 address accepts connections from this Mac only. Nothing on the network can connect to it.",
              "The same rules apply as on the secure address: the allowed websites list, the host name check, the question about sharing your certificate, and approval with your PIN.",
              "On this address the link between your browser and Semna is not encrypted, but it never leaves your Mac.",
            ],
          },
          { t: "p", text: "The [Security](@security) page explains why this exception exists and what Semna protects." },
        ],
      },
      {
        id: "pregatire",
        h: "Set up Semna for maib business on a Mac",
        blocks: [
          { t: "p", text: "The steps are the same as for msign.gov.md and you do them once." },
          {
            t: "steps",
            items: [
              "Install Semna and your USB key's driver from the manufacturer. See [installing on a Mac](@guides/install-mac) and the [Drivers](@drivers) page.",
              "Open Semna, choose `Websites` in the toolbar and turn on `Allow signing from websites`.",
              "If the status reads `Needs your approval in macOS`, click `Trust certificate` and enter your Mac password. Semna opens no address at all, including the one maib uses, until you do this.",
              "If the status reads `MoldSign Server is using this connection`, click `Replace MoldSign Server`. Semna stops MoldSign Server's login item and moves it aside, and MoldSign Desktop does not work until you click `Restore MoldSign Server`.",
              "Turn on `Start Semna when I log in`, so the website finds Semna after a restart too.",
            ],
          },
          { t: "p", text: "The same steps, with what each status means, are covered in detail in the [msign.gov.md on a Mac](@guides/msign-mac) guide." },
        ],
      },
      {
        id: "adauga-site",
        h: "Add business.maib.md to the allowed websites",
        blocks: [
          {
            t: "p",
            text: "Out of the box only msign.gov.md is allowed, so Semna refuses business.maib.md until you add it.",
          },
          {
            t: "steps",
            items: [
              "In `Websites`, under `Allowed websites`, type `business.maib.md` in the address field and click `Add`. Semna turns it into `https://business.maib.md`.",
              "Semna asks \"Allow business.maib.md to ask for signatures?\". Check the address letter by letter, then click `Add`.",
              "The address appears in the list with a lock. From then on the site can ask for signatures, but each one needs your approval and PIN.",
            ],
          },
          {
            t: "p",
            text: "Even though business.maib.md talks to Semna on the http address, the list takes the https address of the maib page, because that is what the browser sends. The list accepts no http addresses and no wildcards such as `*.maib.md`.",
          },
          {
            t: "p",
            text: "The `From MoldSign's list` menu also holds `https://business-sso.maib.md`. If your browser's address bar shows that address when you sign in, add it as well. The surest way: if Semna has already refused the site, its exact address appears under `Blocked websites`, and the `Allow` button next to it adds it after the same confirmation.",
          },
        ],
      },
      {
        id: "autentificare-semnare",
        h: "Signing in and signing in maib business with your token",
        blocks: [
          { t: "p", text: "Once the site is allowed, you sign in as usual and Semna asks for your approval." },
          {
            t: "steps",
            items: [
              "Plug in the USB key and open business.maib.md in your browser.",
              "Choose sign-in with the USB key.",
              "The first time, Semna asks whether the site may read your certificate. Click `Share certificate`. The site sees your name and the other details in the certificate, but it cannot sign anything without your approval.",
              "A Semna window opens with the name of the site asking for the signature. At sign-in you usually see a short piece of data rather than a document, and Semna says so.",
              "Enter your PIN and click `Sign and send to the website`.",
            ],
          },
          {
            t: "list",
            items: [
              "Semna handles one request at a time, and an unanswered request closes after 10 minutes.",
              "By default the PIN is not remembered, and you type it for every signature. If you tick `Remember PIN for this token`, you can use Touch ID next time. A saved PIN stays only in your Mac's Keychain.",
              "The signature goes back only to the site that asked for it.",
            ],
          },
        ],
      },
      {
        id: "port-ocupat",
        h: "The message that port 18480 is used by another app",
        blocks: [
          { t: "p", text: "If another app already holds the 18480 address, Semna answers on the secure address but maib cannot find it, and `Websites` shows:" },
          {
            t: "error",
            text: "Semna is answering websites on its secure address, but another app is using MoldSign's second address (port 18480), so sites that use it, such as business.maib.md, can't reach Semna.",
            source: "Semna",
          },
          {
            t: "steps",
            items: [
              "Quit MoldSign Server from its menu bar icon if it is still running, or use `Replace MoldSign Server` when it appears.",
              "Turn `Allow signing from websites` off and on again. Semna retries by itself for a few seconds, then shows the message if the port stays busy.",
              "If the message stays, restart your Mac, open only Semna and try again.",
            ],
          },
        ],
      },
      {
        id: "verificare-raportare",
        h: "How to see whether a request arrived, and where to report problems",
        blocks: [
          { t: "p", text: "Semna records each request, so you can see whether maib reached it." },
          {
            t: "list",
            items: [
              "If business.maib.md appears under `Blocked websites`, the request arrived but the address was not allowed. Use `Allow`.",
              "The `Website activity` list shows accepted requests and their outcome, such as `Signature sent to the website`, `Incorrect PIN` or `Not answered in time`.",
              "If nothing shows up anywhere, the request never reached Semna. Check the status and the port 18480 message.",
              "Errors that maib shows only on its own page never reach Semna. You can note them with `Add website error`.",
            ],
          },
          {
            t: "p",
            text: "For a report, click `Copy activity` under `Technical log` and open an issue on [GitHub](https://github.com/Byteet/semna/issues). The report holds no documents and no PIN. Read it before you post it.",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Do I need to update MoldSign to 2.4.14 for maib business?",
        a: "Semna does not depend on MoldSign or its version, because it answers in place of MoldSign Server itself. On 20.11.2026 maib advised not updating MoldSign to 2.4.14.",
      },
      {
        q: "Why does maib use http rather than https?",
        a: "business.maib.md uses the local address `http://localhost.cts.md:18480`, which MoldSign also opens. Semna accepts it from this Mac only and applies the same checks as on the https address.",
      },
      {
        q: "Can I use MoldSign Desktop alongside Semna?",
        a: "Not at the same time. Only one app can answer on the local addresses. `Restore MoldSign Server` brings MoldSign back and turns website signing in Semna off.",
      },
      {
        q: "Is it safe to add business.maib.md to the list?",
        a: "The site can see your certificate, including your name, when it asks. It cannot sign anything without your approval in the Semna window and your PIN.",
      },
    ],
    howTo: true,
  },
};

export default article;
