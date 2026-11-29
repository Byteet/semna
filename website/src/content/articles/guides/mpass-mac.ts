import type { ArticleSet } from "../../types";

const article: ArticleSet = {
  id: "mpass-mac",
  updated: "2026-11-28",
  related: ["guides/msign-mac", "guides/install-mac", "guides/pin-puk", "troubleshooting/moldsign-server-not-working", "security"],
  ro: {
    slug: "mpass-mac",
    title: "Cum intri pe mpass.gov.md cu token USB pe Mac",
    metaTitle: "Autentificare pe mpass.gov.md cu token USB pe Mac",
    description:
      "Intră pe mpass.gov.md cu tokenul USB de pe Mac: adaugi MPass în lista Semna, aprobi cu codul PIN și afli de ce apare un avertisment SHA-1 la autentificare.",
    lede:
      "La autentificarea cu tokenul, mpass.gov.md cere programului local să semneze câteva date scurte, iar Semna poate răspunde în locul MoldSign Server. Adaugi mpass.gov.md în lista de site-uri permise, apoi aprobi intrarea în Semna cu codul PIN.",
    sections: [
      {
        id: "cum-functioneaza",
        h: "Cum funcționează intrarea pe mpass.gov.md cu tokenul",
        blocks: [
          {
            t: "p",
            text: "Când alegi intrarea cu tokenul, pagina MPass trimite o cerere la adresa locală `https://localhost.cts.md:18443`, unde de obicei răspunde MoldSign Server. Semna răspunde pe aceeași adresă când semnarea pe site-uri este pornită.",
          },
          {
            t: "p",
            text: "Cererea conține date scurte, nu un document. Le semnezi cu certificatul de pe token, iar MPass verifică semnătura ca să te autentifice.",
          },
          {
            t: "note",
            tone: "info",
            text: "Semna este gândită pentru acest tip de autentificare. Semnarea pe site-uri a fost testată pe msign.gov.md, nu încă pe mpass.gov.md. Dacă ceva nu merge, spune-ne pe [GitHub](https://github.com/Byteet/semna/issues).",
          },
        ],
      },
      {
        id: "pregatire",
        h: "Pornește semnarea pe site-uri în Semna",
        blocks: [
          { t: "p", text: "Dacă semnezi deja pe msign.gov.md cu Semna, ai făcut acest pas și poți trece mai departe." },
          {
            t: "steps",
            items: [
              "Conectează tokenul și verifică în cipul tokenului din bara de instrumente că Semna îl vede, cu un certificat valabil.",
              "Alege `Site-uri` în bara de instrumente și pornește `Permite semnarea de pe site-uri`.",
              "Dacă ți se cere, apasă `Acordă încredere certificatului` și introdu parola Mac-ului.",
              "Dacă MoldSign Server ocupă adresa, apasă `Înlocuiește MoldSign Server`.",
            ],
          },
          { t: "p", text: "Fiecare stare și fiecare buton sunt explicate în ghidul [msign.gov.md pe Mac](@guides/msign-mac)." },
        ],
      },
      {
        id: "adauga-mpass",
        h: "Adaugă mpass.gov.md în lista de site-uri permise",
        blocks: [
          {
            t: "p",
            text: "La început Semna permite doar msign.gov.md, deci mpass.gov.md este refuzat până îl adaugi tu.",
          },
          {
            t: "steps",
            items: [
              "În `Site-uri`, la `Site-uri permise`, deschide meniul `Din lista MoldSign` și alege `https://mpass.gov.md`. Poți și să scrii `mpass.gov.md` în câmpul de adresă și să apeși `Adaugă`.",
              "Semna întreabă „Permiteți site-ului mpass.gov.md să ceară semnături?”. Verifică adresa literă cu literă și apasă `Adaugă`.",
              "Adresa `https://mpass.gov.md` apare în listă și rămâne acolo și după repornirea Semna.",
            ],
          },
          {
            t: "p",
            text: "Lista primește doar adrese https exacte, fără metacaractere. Dacă ai încercat deja intrarea și Semna a refuzat-o, adresa apare la `Site-uri blocate`, iar butonul `Permite` o adaugă direct.",
          },
        ],
      },
      {
        id: "intra-pe-mpass",
        h: "Intră pe mpass.gov.md cu tokenul USB",
        blocks: [
          { t: "p", text: "Cu site-ul permis, intrarea durează câteva secunde și are nevoie de codul PIN." },
          {
            t: "steps",
            items: [
              "Deschide mpass.gov.md în browser și alege intrarea cu tokenul USB.",
              "Prima dată, Semna te întreabă dacă mpass.gov.md poate citi certificatul. Apasă `Partajează certificatul`. Semna întreabă o singură dată pentru acest site.",
              "Se deschide fereastra „mpass.gov.md vă cere să semnați”. La `Document` scrie `Date`, iar Semna explică faptul că sunt date scurte, folosite adesea pentru confirmarea unei autentificări.",
              "Introdu codul PIN și apasă `Semnează și trimite site-ului`. MPass primește semnătura și te autentifică.",
            ],
          },
          {
            t: "p",
            text: "Dacă nu ai pornit tu intrarea pe MPass chiar atunci, apasă `Anulează`. Fereastra se închide singură după 10 minute, iar Semna acceptă o singură cerere odată.",
          },
        ],
      },
      {
        id: "sha-1",
        h: "De ce apare un avertisment despre SHA-1 la autentificarea MPass",
        blocks: [
          {
            t: "p",
            text: "MPass cere la autentificare algoritmul mai vechi SHA-1, iar Semna îl acceptă doar într-un caz strict delimitat.",
          },
          {
            t: "list",
            items: [
              "Doar când site-ul cere explicit SHA-1.",
              "Doar pentru o cerere de cel mult 4 KB care nu este un PDF, cum sunt datele de autentificare.",
              "PDF-urile, datele mai lungi și tot ce semnezi în ecranul `Semnează` folosesc mereu SHA-256 sau mai puternic.",
            ],
          },
          { t: "p", text: "Când se aplică excepția, fereastra de aprobare afișează:" },
          {
            t: "error",
            text: "Acest site solicită algoritmul mai vechi SHA-1, așa cum permite MoldSign. Semna îl acceptă doar pentru cereri scurte de autentificare ca aceasta și niciodată pentru documente.",
            source: "Semna",
          },
          {
            t: "p",
            text: "SHA-1 nu este folosit pentru documente pentru că se pot fabrica două conținuturi diferite cu aceeași amprentă. Mai multe pe pagina [Securitate](@security).",
          },
        ],
      },
      {
        id: "daca-nu-merge",
        h: "Dacă intrarea pe mpass.gov.md cu tokenul nu merge",
        blocks: [
          { t: "p", text: "Uită-te întâi în `Site-uri`, unde Semna arată ce a primit." },
          {
            t: "list",
            items: [
              "mpass.gov.md apare la `Site-uri blocate`: cererea a ajuns, dar site-ul nu era permis. Apasă `Permite`.",
              "În `Activitatea site-urilor` vezi `PIN incorect`: ai greșit codul PIN. Atenție la numărul de încercări rămase, despre care afli mai multe în [PIN și PUK](@guides/pin-puk).",
              "Vezi `Certificatul cerut nu este pe token`: site-ul a cerut alt certificat decât cel de pe tokenul conectat.",
              "Nu apare nimic: cererea nu a ajuns la Semna. Verifică dacă starea este `Activ, se așteaptă un site`.",
              "Eroarea apare doar în pagina MPass: ea nu ajunge la Semna. O poți nota cu `Adaugă o eroare a site-ului`.",
            ],
          },
          {
            t: "p",
            text: "Dacă problema rămâne, apasă `Copiază activitatea` în `Jurnal tehnic` și deschide o problemă pe [GitHub](https://github.com/Byteet/semna/issues). Raportul nu conține codul PIN. Citește-l înainte să-l publici.",
          },
        ],
      },
    ],
    faq: [
      {
        q: "De ce mpass.gov.md nu este permis din start?",
        a: "Semna pornește doar cu msign.gov.md în listă, ca fiecare alt site să fie alegerea ta. mpass.gov.md se adaugă din meniul `Din lista MoldSign`.",
      },
      {
        q: "Este periculos că Semna folosește SHA-1 pentru MPass?",
        a: "Semna folosește SHA-1 doar când site-ul îl cere explicit, pentru date de cel mult 4 KB care nu sunt PDF, și îți spune asta în fereastra de aprobare. Documentele se semnează mereu cu SHA-256 sau mai puternic.",
      },
      {
        q: "Ce vede MPass din certificatul meu?",
        a: "După ce accepți partajarea, site-ul vede numele tău și celelalte date din certificat, inclusiv un eventual număr de identificare. Fără aprobarea ta și codul PIN nu poate semna nimic.",
      },
      {
        q: "Trebuie să adaug mpass.gov.md de fiecare dată?",
        a: "Nu. Lista de site-uri permise rămâne salvată între porniri, până scoți adresa din listă.",
      },
    ],
    howTo: true,
  },
  ru: {
    slug: "mpass-mac",
    title: "Как войти на mpass.gov.md с USB-токеном на Mac",
    metaTitle: "Как войти на mpass.gov.md с USB-токеном на Mac",
    description:
      "Вход на mpass.gov.md с USB-токеном на Mac: добавьте MPass в список Semna, подтвердите PIN-кодом и узнайте, почему при входе появляется предупреждение о SHA-1.",
    lede:
      "При входе с токеном mpass.gov.md просит локальную программу подписать короткие данные, и Semna может отвечать вместо MoldSign Server. Добавьте mpass.gov.md в список разрешённых сайтов и подтверждайте вход в Semna PIN-кодом.",
    sections: [
      {
        id: "cum-functioneaza",
        h: "Как работает вход на mpass.gov.md с токеном",
        blocks: [
          {
            t: "p",
            text: "Когда вы выбираете вход с токеном, страница MPass отправляет запрос на локальный адрес `https://localhost.cts.md:18443`, где обычно отвечает MoldSign Server. Semna отвечает на том же адресе, если подпись на сайтах включена.",
          },
          {
            t: "p",
            text: "В запросе короткие данные, а не документ. Вы подписываете их сертификатом на токене, а MPass проверяет подпись и впускает вас.",
          },
          {
            t: "note",
            tone: "info",
            text: "Semna рассчитана на такой вход. Подпись на сайтах проверена на msign.gov.md, на mpass.gov.md пока нет. Если что-то не работает, сообщите на [GitHub](https://github.com/Byteet/semna/issues).",
          },
        ],
      },
      {
        id: "pregatire",
        h: "Включите подпись на сайтах в Semna",
        blocks: [
          { t: "p", text: "Если вы уже подписываете на msign.gov.md через Semna, этот шаг сделан и его можно пропустить." },
          {
            t: "steps",
            items: [
              "Подключите токен и проверьте по кнопке токена на панели инструментов, что Semna его видит и сертификат действителен.",
              "Выберите `Сайты` на панели инструментов и включите `Разрешить подпись с сайтов`.",
              "Если потребуется, нажмите `Доверять сертификату` и введите пароль Mac.",
              "Если адрес занят MoldSign Server, нажмите `Заменить MoldSign Server`.",
            ],
          },
          { t: "p", text: "Каждое состояние и каждая кнопка объяснены в руководстве [msign.gov.md на Mac](@guides/msign-mac)." },
        ],
      },
      {
        id: "adauga-mpass",
        h: "Добавьте mpass.gov.md в список разрешённых сайтов",
        blocks: [
          {
            t: "p",
            text: "Изначально Semna разрешает только msign.gov.md, поэтому mpass.gov.md отклоняется, пока вы его не добавите.",
          },
          {
            t: "steps",
            items: [
              "В разделе `Сайты`, в блоке `Разрешённые сайты`, откройте меню `Из списка MoldSign` и выберите `https://mpass.gov.md`. Можно и ввести `mpass.gov.md` в поле адреса и нажать `Добавить`.",
              "Semna спросит «Разрешить сайту mpass.gov.md запрашивать подписи?». Проверьте адрес побуквенно и нажмите `Добавить`.",
              "Адрес `https://mpass.gov.md` появится в списке и сохранится после перезапуска Semna.",
            ],
          },
          {
            t: "p",
            text: "Список принимает только точные адреса https, без шаблонов. Если вы уже пробовали войти и Semna отклонила запрос, адрес появится в блоке `Заблокированные сайты`, и кнопка `Разрешить` сразу его добавит.",
          },
        ],
      },
      {
        id: "intra-pe-mpass",
        h: "Войдите на mpass.gov.md с USB-токеном",
        blocks: [
          { t: "p", text: "Когда сайт разрешён, вход занимает несколько секунд и требует PIN-кода." },
          {
            t: "steps",
            items: [
              "Откройте mpass.gov.md в браузере и выберите вход с USB-токеном.",
              "В первый раз Semna спросит, может ли mpass.gov.md прочитать ваш сертификат. Нажмите `Передать сертификат`. Для этого сайта Semna спрашивает один раз.",
              "Откроется окно «mpass.gov.md просит вас подписать». В строке `Документ` указано `Данные`, а Semna поясняет, что это короткие данные, которые сайты часто используют для подтверждения входа.",
              "Введите PIN-код и нажмите `Подписать и отправить на сайт`. MPass получит подпись и впустит вас.",
            ],
          },
          {
            t: "p",
            text: "Если вы не начинали вход на MPass прямо сейчас, нажмите `Отмена`. Окно закрывается само через 10 минут, а Semna принимает только один запрос за раз.",
          },
        ],
      },
      {
        id: "sha-1",
        h: "Почему при входе в MPass появляется предупреждение о SHA-1",
        blocks: [
          {
            t: "p",
            text: "При входе MPass запрашивает устаревший алгоритм SHA-1, и Semna принимает его только в строго ограниченном случае.",
          },
          {
            t: "list",
            items: [
              "Только когда сайт прямо запрашивает SHA-1.",
              "Только для запроса не больше 4 КБ, который не является PDF, как данные для входа.",
              "PDF, более длинные данные и всё, что вы подписываете на экране `Подписать`, всегда используют SHA-256 или сильнее.",
            ],
          },
          { t: "p", text: "Когда действует исключение, окно подтверждения показывает:" },
          {
            t: "error",
            text: "Этот сайт запрашивает устаревший алгоритм SHA-1, как допускает MoldSign. Semna принимает его только для коротких запросов на вход, как этот, и никогда для документов.",
            source: "Semna",
          },
          {
            t: "p",
            text: "SHA-1 не используется для документов, потому что можно изготовить два разных содержимых с одинаковым отпечатком. Подробнее на странице [Безопасность](@security).",
          },
        ],
      },
      {
        id: "daca-nu-merge",
        h: "Если вход на mpass.gov.md с токеном не работает",
        blocks: [
          { t: "p", text: "Сначала загляните в раздел `Сайты`, где Semna показывает, что она получила." },
          {
            t: "list",
            items: [
              "mpass.gov.md в блоке `Заблокированные сайты`: запрос дошёл, но сайт не был разрешён. Нажмите `Разрешить`.",
              "В `Активность сайтов` видно `Неверный PIN`: PIN-код введён с ошибкой. Следите за числом оставшихся попыток, подробнее в статье [PIN и PUK](@guides/pin-puk).",
              "Видно `Запрошенного сертификата нет на токене`: сайт запросил не тот сертификат, что на подключённом токене.",
              "Ничего не появилось: запрос до Semna не дошёл. Проверьте, что состояние `Включено, ожидание сайта`.",
              "Ошибка видна только на странице MPass: до Semna она не доходит. Её можно записать кнопкой `Добавить ошибку сайта`.",
            ],
          },
          {
            t: "p",
            text: "Если проблема остаётся, нажмите `Скопировать журнал` в разделе `Технический журнал` и создайте issue на [GitHub](https://github.com/Byteet/semna/issues). PIN-кода в отчёте нет. Прочитайте его перед публикацией.",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Почему mpass.gov.md не разрешён сразу?",
        a: "Semna начинает только с msign.gov.md в списке, чтобы каждый другой сайт был вашим выбором. mpass.gov.md добавляется из меню `Из списка MoldSign`.",
      },
      {
        q: "Опасно ли, что Semna использует SHA-1 для MPass?",
        a: "Semna использует SHA-1, только когда сайт прямо его запрашивает, для данных не больше 4 КБ, которые не являются PDF, и сообщает об этом в окне подтверждения. Документы всегда подписываются SHA-256 или сильнее.",
      },
      {
        q: "Что MPass видит из моего сертификата?",
        a: "После того как вы разрешите передачу, сайт видит ваше имя и другие данные сертификата, включая идентификационный номер, если он там есть. Без вашего подтверждения и PIN-кода он ничего не может подписать.",
      },
      {
        q: "Нужно ли добавлять mpass.gov.md каждый раз?",
        a: "Нет. Список разрешённых сайтов сохраняется между запусками, пока вы не удалите адрес.",
      },
    ],
    howTo: true,
  },
  en: {
    slug: "mpass-mac",
    title: "How to sign in to mpass.gov.md with a USB token on a Mac",
    metaTitle: "Sign in to mpass.gov.md with a USB token on a Mac",
    description:
      "Sign in to mpass.gov.md with your USB token on a Mac: add MPass to Semna's allowed list, approve with your PIN, and see why a SHA-1 notice appears at sign-in.",
    lede:
      "When you sign in with a token, mpass.gov.md asks a local program to sign a short piece of data, and Semna can answer in place of MoldSign Server. Add mpass.gov.md to the allowed websites, then approve the sign-in in Semna with your PIN.",
    sections: [
      {
        id: "cum-functioneaza",
        h: "How signing in to mpass.gov.md with a token works",
        blocks: [
          {
            t: "p",
            text: "When you choose token sign-in, the MPass page sends a request to the local address `https://localhost.cts.md:18443`, where MoldSign Server usually answers. Semna answers on the same address when website signing is on.",
          },
          {
            t: "p",
            text: "The request holds a short piece of data, not a document. You sign it with the certificate on your token, and MPass checks the signature to let you in.",
          },
          {
            t: "note",
            tone: "info",
            text: "Semna is designed for this kind of sign-in. Website signing was tested on msign.gov.md, not yet on mpass.gov.md. If something does not work, tell us on [GitHub](https://github.com/Byteet/semna/issues).",
          },
        ],
      },
      {
        id: "pregatire",
        h: "Turn on website signing in Semna",
        blocks: [
          { t: "p", text: "If you already sign on msign.gov.md with Semna, this is done and you can skip ahead." },
          {
            t: "steps",
            items: [
              "Plug in the token and check in the token chip in the toolbar that Semna sees it, with a valid certificate.",
              "Choose `Websites` in the toolbar and turn on `Allow signing from websites`.",
              "If asked, click `Trust certificate` and enter your Mac password.",
              "If MoldSign Server holds the address, click `Replace MoldSign Server`.",
            ],
          },
          { t: "p", text: "Each status and button is explained in the [msign.gov.md on a Mac](@guides/msign-mac) guide." },
        ],
      },
      {
        id: "adauga-mpass",
        h: "Add mpass.gov.md to the allowed websites",
        blocks: [
          {
            t: "p",
            text: "Out of the box Semna allows only msign.gov.md, so mpass.gov.md is refused until you add it.",
          },
          {
            t: "steps",
            items: [
              "In `Websites`, under `Allowed websites`, open the `From MoldSign's list` menu and choose `https://mpass.gov.md`. You can also type `mpass.gov.md` in the address field and click `Add`.",
              "Semna asks \"Allow mpass.gov.md to ask for signatures?\". Check the address letter by letter and click `Add`.",
              "`https://mpass.gov.md` appears in the list and stays there after Semna restarts.",
            ],
          },
          {
            t: "p",
            text: "The list takes exact https addresses only, with no wildcards. If you already tried to sign in and Semna refused it, the address appears under `Blocked websites`, and the `Allow` button adds it directly.",
          },
        ],
      },
      {
        id: "intra-pe-mpass",
        h: "Sign in to mpass.gov.md with your USB token",
        blocks: [
          { t: "p", text: "With the site allowed, signing in takes a few seconds and needs your PIN." },
          {
            t: "steps",
            items: [
              "Open mpass.gov.md in your browser and choose sign-in with the USB token.",
              "The first time, Semna asks whether mpass.gov.md may read your certificate. Click `Share certificate`. Semna asks once for this site.",
              "The window \"mpass.gov.md asks you to sign\" opens. Next to `Document` it says `Data`, and Semna explains that this is a short piece of data that websites often use to confirm a sign-in.",
              "Enter your PIN and click `Sign and send to the website`. MPass receives the signature and lets you in.",
            ],
          },
          {
            t: "p",
            text: "If you did not start an MPass sign-in just now, click `Cancel`. The window closes by itself after 10 minutes, and Semna takes one request at a time.",
          },
        ],
      },
      {
        id: "sha-1",
        h: "Why a SHA-1 notice appears when you sign in to MPass",
        blocks: [
          {
            t: "p",
            text: "MPass asks for the older SHA-1 algorithm at sign-in, and Semna accepts it only in one narrow case.",
          },
          {
            t: "list",
            items: [
              "Only when the website explicitly asks for SHA-1.",
              "Only for a request of 4 KB or less that is not a PDF, such as sign-in data.",
              "PDFs, longer data and everything you sign on the `Sign` screen always use SHA-256 or stronger.",
            ],
          },
          { t: "p", text: "When the exception applies, the approval window shows:" },
          {
            t: "error",
            text: "This website asks for the older SHA-1 algorithm, as MoldSign allows. Semna only accepts it for short sign-in requests like this one, and never for documents.",
            source: "Semna",
          },
          {
            t: "p",
            text: "SHA-1 is never used for documents because two different contents with the same fingerprint can be manufactured. More on the [Security](@security) page.",
          },
        ],
      },
      {
        id: "daca-nu-merge",
        h: "If signing in to mpass.gov.md with a token fails",
        blocks: [
          { t: "p", text: "Look in `Websites` first, where Semna shows what it received." },
          {
            t: "list",
            items: [
              "mpass.gov.md is under `Blocked websites`: the request arrived but the site was not allowed. Click `Allow`.",
              "`Website activity` shows `Incorrect PIN`: the PIN was wrong. Watch the attempts left, and see [PIN and PUK](@guides/pin-puk).",
              "It shows `The requested certificate is not on the token`: the site asked for a different certificate than the one on the plugged-in token.",
              "Nothing shows up: the request never reached Semna. Check that the status is `On, waiting for a website`.",
              "The error appears only on the MPass page: it never reaches Semna. You can note it with `Add website error`.",
            ],
          },
          {
            t: "p",
            text: "If the problem stays, click `Copy activity` under `Technical log` and open an issue on [GitHub](https://github.com/Byteet/semna/issues). The report holds no PIN. Read it before you post it.",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Why is mpass.gov.md not allowed from the start?",
        a: "Semna starts with only msign.gov.md on the list, so every other site is your choice. You add mpass.gov.md from the `From MoldSign's list` menu.",
      },
      {
        q: "Is it risky that Semna uses SHA-1 for MPass?",
        a: "Semna uses SHA-1 only when a website explicitly asks for it, on data of 4 KB or less that is not a PDF, and says so in the approval window. Documents are always signed with SHA-256 or stronger.",
      },
      {
        q: "What does MPass see from my certificate?",
        a: "Once you agree to share, the site sees your name and the other details in your certificate, including any ID number it holds. It cannot sign anything without your approval and PIN.",
      },
      {
        q: "Do I have to add mpass.gov.md every time?",
        a: "No. The allowed websites list is saved between launches until you remove the address.",
      },
    ],
    howTo: true,
  },
};

export default article;
