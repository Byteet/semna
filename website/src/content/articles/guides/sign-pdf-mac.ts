import type { ArticleSet } from "../../types";

const article: ArticleSet = {
  id: "sign-pdf-mac",
  updated: "2026-11-28",
  related: [
    "guides/verify-signature",
    "guides/install-mac",
    "guides/msign-mac",
    "troubleshooting/no-certificate-found",
  ],
  ro: {
    slug: "semnare-pdf-mac",
    title: "Semnare PDF pe Mac cu tokenul MoldSign",
    metaTitle: "Semnare electronică PDF pe Mac cu tokenul USB",
    description:
      "Cum semnezi un PDF pe Mac cu tokenul MoldSign în Semna: semnătură PAdES, marcă temporală, ștampilă vizibilă, mai multe semnături și semnare în lot cu un PIN.",
    lede:
      "Tragi PDF-ul în **Semnează**, alegi opțiunile, introduci PIN-ul tokenului și primești o copie semnată cu semnătură PAdES, păstrată în interiorul PDF-ului. Originalul rămâne neschimbat.",
    howTo: true,
    sections: [
      {
        id: "pasi-semnare-pdf",
        h: "Cum semnezi un PDF pe Mac cu tokenul",
        blocks: [
          { t: "shot", state: "03-sign-pdf", alt: "Semna cu un PDF pregătit de semnare: pagina cu ștampila în stânga, iar în dreapta certificatul, formatul PAdES, marca temporală, ștampila și butonul roșu Semnează." },
          {
            t: "p",
            text: "Semnătura PAdES se păstrează în PDF, deci documentul semnat se deschide în orice cititor PDF. Este formatul pe care MoldSign îl folosește pentru PDF-uri.",
          },
          {
            t: "steps",
            items: [
              "Conectează tokenul și deschide Semna. Dacă tokenul nu apare, vezi [instalarea pe Mac](@guides/install-mac).",
              "În bara de instrumente, alege **Semnează**.",
              "Trage PDF-ul pe pânza din stânga, unde scrie **Așezați documentele aici**, sau apasă **Alegeți fișiere…**. PDF-ul apare ca o foaie, cu previzualizarea paginii.",
              "Opțiunile sunt în coloana din dreapta. Dacă tokenul are mai multe certificate, alege-l pe cel cu care semnezi la **Certificat**.",
              "Lasă **Format** pe **PAdES** și setează marca temporală și ștampila, explicate mai jos.",
              "Apasă butonul roșu **Semnează** din josul coloanei din dreapta, alege numele și locul fișierului semnat, apoi introdu PIN-ul și apasă **Continuă**.",
              "Când apare **Semnat**, apasă **Arată în Finder** ca să găsești fișierul.",
            ],
          },
          {
            t: "p",
            text: "În timpul semnării, coloana din dreapta arată **Etapele semnării** pe rând: **Conectarea la token**, **Verificarea PIN-ului**, **Semnarea pe token**, **Marca temporală**, **Datele de validare pe termen lung** și **Salvarea fișierului semnat**. Dacă o etapă nu reușește, vezi exact unde s-a oprit.",
          },
          {
            t: "p",
            text: "Poți porni și din Finder: clic dreapta pe PDF, apoi **Acțiuni rapide** sau **Servicii**, **Semnează cu Semna**. Fișierul se deschide în Semna, gata de semnat, iar PIN-ul îl introduci tot acolo.",
          },
          {
            t: "p",
            text: "La **Format** poți alege și XAdES sau CAdES, dacă destinatarul cere un fișier de semnătură separat. Detalii în ghidurile despre [fișierele .xades](@guides/xades-file) și [fișierele .p7s](@guides/p7s-file).",
          },
          {
            t: "p",
            text: "Valabilitatea juridică a semnăturii vine din certificatul calificat emis de STISC pe tokenul tău, nu din Semna. Semna doar folosește tokenul ca să semneze.",
          },
        ],
      },
      {
        id: "marca-temporala",
        h: "Marca temporală de încredere: ce dovedește și când lipsește",
        blocks: [
          {
            t: "p",
            text: "Marca temporală dovedește când ai semnat, chiar și după ce certificatul expiră, și are nevoie de internet.",
          },
          {
            t: "p",
            text: "Opțiunea **Adaugă marcă temporală** este activă implicit. Semna cere marca de la serverul național de marcă temporală și o acceptă doar dacă se potrivește cu documentul și vine de la o autoritate din lista de încredere. Serverul se poate schimba în setări, la **Semnare**, **Server de marcă temporală**.",
          },
          {
            t: "p",
            text: "Dacă serverul nu răspunde, Semna nu salvează nimic și îți arată acest mesaj:",
          },
          {
            t: "error",
            text: "Nu s-a salvat nimic. Introduceți PIN-ul pentru a reîncerca sau semnați fără marcă temporală. Semnătura este făcută tot cu certificatul dvs., dar nu poate dovedi când ați semnat după expirarea certificatului.",
            source: "Semna",
          },
          {
            t: "p",
            text: "Poți apăsa **Încearcă din nou** sau **Semnează fără marcă temporală**. Dacă rețeaua ta folosește un proxy, îl setezi în setări, la **Semnare**, **Proxy**.",
          },
          {
            t: "p",
            text: "Cu marca temporală activă, PDF-urile primesc implicit și **Adaugă date de validare pe termen lung**, ca semnătura să poată fi verificată și peste ani. Dacă serviciile certificatului nu răspund, semnătura rămâne valabilă, doar că datele pe termen lung nu se adaugă, iar Semna îți spune asta.",
          },
        ],
      },
      {
        id: "stampila-vizibila",
        h: "Ștampila vizibilă pe pagina PDF",
        blocks: [
          {
            t: "p",
            text: "Semna poate adăuga pe pagină o ștampilă vizibilă și neutră, pe care o așezi unde vrei.",
          },
          {
            t: "list",
            items: [
              "Opțiunea **Afișează ștampila pe pagină** este activă implicit. Dacă o dezactivezi, semnătura rămâne în PDF, doar că nu se vede pe pagină.",
              "Faci clic sau tragi pe pagină ca să o plasezi. Derulezi documentul și o pui pe orice pagină.",
              "Ștampila arată „Semnat electronic de”, numele titularului, data și ora, motivul și locația, plus emitentul certificatului.",
              "Câmpurile **Motiv** și **Locație** le completezi la fiecare semnare. Valorile implicite sunt „Semnătură electronică” și „Moldova”, iar le schimbi în setări, la **Semnare**, **Motiv implicit** și **Locație implicită**.",
            ],
          },
        ],
      },
      {
        id: "mai-multe-semnaturi",
        h: "Mai multe semnături pe același PDF",
        blocks: [
          {
            t: "p",
            text: "Un PDF semnat deja poate primi încă o semnătură, iar semnăturile de dinainte rămân valabile.",
          },
          {
            t: "p",
            text: "Tragi PDF-ul semnat în **Semnează** și semnezi ca de obicei. Semna adaugă noua semnătură după cele existente, fără să le modifice. Dacă PDF-ul conține deja semnătura ta, Semna te avertizează: o a doua semnătură a ta poate fi refuzată de site-uri.",
          },
          {
            t: "p",
            text: "La verificare, semnăturile mai vechi arată nota că după ele au fost adăugate alte semnături. Este normal pentru un document semnat de mai multe persoane.",
          },
          {
            t: "list",
            items: [
              "Un PDF protejat cu parolă nu poate fi semnat. Elimini mai întâi protecția.",
              "Un PDF certificat care nu permite alte semnături este refuzat cu un mesaj clar.",
            ],
          },
        ],
      },
      {
        id: "semnare-lot",
        h: "Semnare în lot: mai multe PDF-uri cu un singur PIN",
        blocks: [
          { t: "shot", state: "04-sign-queued", alt: "Trei PDF-uri pe pânză, fiecare cu propria semnătură, și butonul Semnează 3 care le semnează cu o singură introducere a PIN-ului." },
          {
            t: "p",
            text: "Poți semna mai multe PDF-uri deodată, fiecare cu semnătura lui, introducând PIN-ul o singură dată.",
          },
          {
            t: "steps",
            items: [
              "Trage toate PDF-urile în **Semnează**, sau adaugă-le cu **Adaugă fișiere**.",
              "Lasă selectat **Fiecare PDF**. Varianta **O semnătură** creează un singur fișier XAdES pentru toate.",
              "Alege opțiunile. Ștampila vizibilă se pune în dreapta jos pe prima pagină a fiecărui fișier.",
              "Apasă **Semnează** cu numărul de fișiere, apoi alege dosarul în care se salvează PDF-urile semnate.",
              "Introdu PIN-ul o dată. La final, **Lot finalizat** arată rezultatul pentru fiecare fișier.",
            ],
          },
          {
            t: "p",
            text: "Fișierele existente nu sunt înlocuite niciodată. Fiecare copie semnată primește numele `nume-signed.pdf`, iar dacă acesta există deja, `nume-signed-2.pdf` și așa mai departe. Dacă apare o problemă cu tokenul sau PIN-ul, lotul se oprește în loc să o repete la fiecare fișier.",
          },
        ],
      },
      {
        id: "unde-se-salveaza",
        h: "Unde se salvează PDF-ul semnat",
        blocks: [
          {
            t: "p",
            text: "Semna salvează o copie nouă, iar fișierul original rămâne neschimbat.",
          },
          {
            t: "p",
            text: "La semnare se deschide fereastra de salvare, cu numele propus `nume-signed.pdf` în același dosar. Poți schimba numele și dosarul. Dacă alegi chiar fișierul original, Semna îți cere: „Alegeți alt nume. Fișierul original rămâne neschimbat.”",
          },
          {
            t: "p",
            text: "Dacă vrei o copie a fiecărui fișier semnat într-un singur loc, alege un dosar în setări, la **Semnare**, **Copie a fiecărui fișier semnat**. Originalele rămân unde sunt, iar un nume deja folosit primește un număr în loc să fie înlocuit.",
          },
          {
            t: "p",
            text: "Fiecare semnătură apare și în **Istoric**, un jurnal local cu documentele semnate pe acest Mac, fără conținutul lor. Ca să verifici rezultatul, deschide fișierul în **Verifică**, explicat în [ghidul de verificare](@guides/verify-signature).",
          },
        ],
      },
      {
        id: "algoritmi",
        h: "Algoritmi: SHA-256, SHA-384, SHA-512 și RSA-PSS",
        blocks: [
          {
            t: "p",
            text: "Implicit Semna semnează cu RSA SHA-256, varianta marcată ca recomandată.",
          },
          {
            t: "list",
            items: [
              "**RSA SHA-384** și **RSA SHA-512** sunt mai puternice, dar unii destinatari și programe mai vechi acceptă doar RSA SHA-256. Dacă documentul merge la o instituție, verifică înainte.",
              "**RSA-PSS** apare doar când tokenul raportează că îl acceptă.",
              "**SHA-1** nu se folosește niciodată pentru PDF-uri. La verificare, Semna citește și semnăturile SHA-1 mai vechi.",
            ],
          },
          {
            t: "p",
            text: "Algoritmul se alege la **Algoritm**, la fiecare semnare, iar cel implicit îl setezi în setări, la **Semnare**, **Algoritm implicit**.",
          },
        ],
      },
    ],
    faq: [
      {
        q: "PDF-ul semnat în Semna se deschide în Adobe Reader sau Preview?",
        a: "Da. Semnătura PAdES se păstrează în PDF, deci documentul se deschide în orice cititor PDF.",
      },
      {
        q: "Trebuie să adaug marca temporală?",
        a: "Nu e obligatoriu, dar este activă implicit. Fără ea, semnătura nu poate dovedi când ai semnat după expirarea certificatului.",
      },
      {
        q: "Pot semna 20 de PDF-uri deodată?",
        a: "Da. Le tragi pe toate în Semnează, introduci PIN-ul o dată și fiecare PDF primește propria semnătură. Fișierele existente nu sunt înlocuite.",
      },
      {
        q: "Semna modifică PDF-ul original?",
        a: "Nu. Semna salvează mereu o copie nouă, iar originalul rămâne neschimbat.",
      },
      {
        q: "Cum semnez un PDF pe msign.gov.md din Mac?",
        a: "Pentru semnarea pe site-uri, Semna trebuie să răspundă în locul MoldSign Server. Pașii sunt în [ghidul MSign pe Mac](@guides/msign-mac).",
      },
    ],
  },
  ru: {
    slug: "podpis-pdf-mac",
    title: "Подпись PDF на Mac токеном MoldSign",
    metaTitle: "Электронная подпись PDF на Mac с USB-токеном MoldSign",
    description:
      "Как подписать PDF на Mac токеном MoldSign в Semna: подпись PAdES, метка времени, видимый штамп, несколько подписей и пакетная подпись с одним вводом PIN.",
    lede:
      "Перетащите PDF в раздел **Подписать**, выберите параметры, введите PIN-код токена и получите подписанную копию с подписью PAdES внутри PDF. Исходный файл не меняется.",
    howTo: true,
    sections: [
      {
        id: "kak-podpisat-pdf",
        h: "Как подписать PDF на Mac токеном",
        blocks: [
          { t: "shot", state: "03-sign-pdf", alt: "Semna с PDF, готовым к подписи: страница со штампом слева, справа сертификат, формат PAdES, метка времени, штамп и красная кнопка подписи." },
          {
            t: "p",
            text: "Подпись PAdES хранится внутри PDF, поэтому подписанный документ открывается в любой программе для чтения PDF. Этот формат MoldSign использует для PDF.",
          },
          {
            t: "steps",
            items: [
              "Подключите токен и откройте Semna. Если токен не появляется, смотрите [установку на Mac](@guides/install-mac).",
              "На панели инструментов выберите **Подписать**.",
              "Перетащите PDF на полотно слева, где написано **Положите документы сюда**, или нажмите **Выбрать файлы…**. PDF появится как лист с превью страницы.",
              "Параметры находятся в колонке справа. Если на токене несколько сертификатов, выберите нужный в поле **Сертификат**.",
              "Оставьте **Формат** на **PAdES** и настройте метку времени и штамп, о них ниже.",
              "Нажмите красную кнопку **Подписать** внизу колонки справа, выберите имя и место для подписанного файла, затем введите PIN и нажмите **Продолжить**.",
              "Когда появится **Подписано**, нажмите **Показать в Finder**, чтобы найти файл.",
            ],
          },
          {
            t: "p",
            text: "Во время подписи колонка справа по очереди показывает **Этапы подписания**: **Подключение к токену**, **Проверка PIN**, **Подпись на токене**, **Метка времени**, **Данные долгосрочной проверки** и **Сохранение подписанного файла**. Если какой-то этап не удался, видно, где именно всё остановилось.",
          },
          {
            t: "p",
            text: "Начать можно и из Finder: щёлкните PDF правой кнопкой, затем **Быстрые действия** или **Службы**, **Подписать в Semna**. Файл откроется в Semna, готовый к подписи, а PIN вы введёте там же.",
          },
          {
            t: "p",
            text: "В поле **Формат** можно выбрать и XAdES или CAdES, если получатель просит отдельный файл подписи. Подробнее в руководствах о [файлах .xades](@guides/xades-file) и [файлах .p7s](@guides/p7s-file).",
          },
          {
            t: "p",
            text: "Юридическую силу подписи даёт квалифицированный сертификат, выданный STISC на вашем токене, а не Semna. Semna лишь использует токен для подписи.",
          },
        ],
      },
      {
        id: "metka-vremeni",
        h: "Доверенная метка времени: что она подтверждает",
        blocks: [
          {
            t: "p",
            text: "Метка времени подтверждает время подписи даже после истечения сертификата, и для неё нужен интернет.",
          },
          {
            t: "p",
            text: "Параметр **Добавить метку времени** включён по умолчанию. Semna запрашивает метку у национального сервера меток времени и принимает её, только если она соответствует документу и выдана службой из списка доверия. Сервер можно сменить в настройках, вкладка **Подпись**, поле **Сервер меток времени**.",
          },
          {
            t: "p",
            text: "Если сервер не отвечает, Semna ничего не сохраняет и показывает сообщение:",
          },
          {
            t: "error",
            text: "Ничего не сохранено. Введите PIN, чтобы повторить, или подпишите без метки времени. Подпись всё равно создаётся вашим сертификатом, но после его истечения не сможет подтвердить время подписания.",
            source: "Semna",
          },
          {
            t: "p",
            text: "Можно нажать **Повторить** или **Подписать без метки времени**. Если в вашей сети используется прокси, его задают в настройках, вкладка **Подпись**, раздел **Прокси**.",
          },
          {
            t: "p",
            text: "При включённой метке времени PDF по умолчанию получают и **Добавить данные долгосрочной проверки**, чтобы подпись можно было проверить и через годы. Если службы сертификата не отвечают, подпись остаётся действительной, просто долгосрочные данные не добавляются, и Semna об этом сообщает.",
          },
        ],
      },
      {
        id: "vidimyj-shtamp",
        h: "Видимый штамп на странице PDF",
        blocks: [
          {
            t: "p",
            text: "Semna может добавить на страницу нейтральный видимый штамп, который вы размещаете там, где нужно.",
          },
          {
            t: "list",
            items: [
              "Параметр **Показать штамп на странице** включён по умолчанию. Если его выключить, подпись остаётся в PDF, но на странице не видна.",
              "Нажмите или перетащите на странице, чтобы разместить штамп. Документ можно прокрутить и поставить штамп на любую страницу.",
              "На штампе указаны надпись Подписано электронно, имя владельца, дата и время, причина и место, а также издатель сертификата.",
              "Поля **Причина** и **Место** заполняются при каждой подписи. По умолчанию там Электронная подпись и Moldova, а изменить их можно в настройках, вкладка **Подпись**, поля **Причина по умолчанию** и **Место по умолчанию**.",
            ],
          },
        ],
      },
      {
        id: "neskolko-podpisej",
        h: "Несколько подписей в одном PDF",
        blocks: [
          {
            t: "p",
            text: "Уже подписанный PDF можно подписать ещё раз, и прежние подписи остаются действительными.",
          },
          {
            t: "p",
            text: "Перетащите подписанный PDF в **Подписать** и подпишите как обычно. Semna добавляет новую подпись после существующих, не меняя их. Если в PDF уже есть ваша подпись, Semna предупредит: вторую вашу подпись сайты могут отклонить.",
          },
          {
            t: "p",
            text: "При проверке у более ранних подписей будет примечание, что после них добавлены другие подписи. Для документа, который подписывают несколько человек, это нормально.",
          },
          {
            t: "list",
            items: [
              "PDF, защищённый паролем, подписать нельзя. Сначала снимите защиту.",
              "Сертифицированный PDF, который не допускает новых подписей, будет отклонён с понятным сообщением.",
            ],
          },
        ],
      },
      {
        id: "paketnaya-podpis",
        h: "Пакетная подпись: несколько PDF с одним вводом PIN",
        blocks: [
          { t: "shot", state: "04-sign-queued", alt: "Три PDF на полотне, у каждого своя подпись, и кнопка подписи трёх файлов с одним вводом PIN." },
          {
            t: "p",
            text: "Можно подписать сразу несколько PDF, каждый своей подписью, и ввести PIN-код только один раз.",
          },
          {
            t: "steps",
            items: [
              "Перетащите все PDF в **Подписать** или добавьте их кнопкой **Добавить файлы**.",
              "Оставьте выбранным **Каждый PDF**. Вариант **Одна подпись** создаёт один файл XAdES для всех.",
              "Выберите параметры. Видимый штамп размещается справа внизу на первой странице каждого файла.",
              "Нажмите **Подписать** с числом файлов и выберите папку для подписанных PDF.",
              "Введите PIN один раз. В конце экран **Пакет завершён** показывает результат по каждому файлу.",
            ],
          },
          {
            t: "p",
            text: "Существующие файлы никогда не заменяются. Каждая подписанная копия получает имя `имя-signed.pdf`, а если оно уже занято, `имя-signed-2.pdf` и так далее. Если возникает проблема с токеном или PIN-кодом, пакет останавливается, а не повторяет её на каждом файле.",
          },
        ],
      },
      {
        id: "gde-sohranyaetsya",
        h: "Где сохраняется подписанный PDF",
        blocks: [
          {
            t: "p",
            text: "Semna сохраняет новую копию, а исходный файл остаётся без изменений.",
          },
          {
            t: "p",
            text: "При подписи открывается окно сохранения с предложенным именем `имя-signed.pdf` в той же папке. Имя и папку можно изменить. Если выбрать сам исходный файл, Semna попросит: Выберите другое имя. Исходный файл не изменяется.",
          },
          {
            t: "p",
            text: "Если нужна копия каждого подписанного файла в одном месте, выберите папку в настройках, вкладка **Подпись**, пункт **Копия каждого подписанного файла**. Оригиналы остаются на месте, а если имя занято, к копии добавляется номер, ничего не перезаписывается.",
          },
          {
            t: "p",
            text: "Каждая подпись также попадает в **История**, локальный журнал подписанных на этом Mac документов без их содержимого. Чтобы проверить результат, откройте файл в разделе **Проверить**, как описано в [руководстве по проверке](@guides/verify-signature).",
          },
        ],
      },
      {
        id: "algoritmy",
        h: "Алгоритмы: SHA-256, SHA-384, SHA-512 и RSA-PSS",
        blocks: [
          {
            t: "p",
            text: "По умолчанию Semna подписывает алгоритмом RSA SHA-256, он отмечен как рекомендуемый.",
          },
          {
            t: "list",
            items: [
              "**RSA SHA-384** и **RSA SHA-512** надёжнее, но некоторые получатели и старые программы принимают только RSA SHA-256. Если документ идёт в учреждение, уточните заранее.",
              "**RSA-PSS** появляется, только если токен сообщает о его поддержке.",
              "**SHA-1** никогда не используется для PDF. При проверке Semna читает и старые подписи SHA-1.",
            ],
          },
          {
            t: "p",
            text: "Алгоритм выбирается в поле **Алгоритм** при каждой подписи, а алгоритм по умолчанию задаётся в настройках, вкладка **Подпись**, поле **Алгоритм по умолчанию**.",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Откроется ли подписанный в Semna PDF в Adobe Reader или Просмотре?",
        a: "Да. Подпись PAdES хранится внутри PDF, поэтому документ открывается в любой программе для чтения PDF.",
      },
      {
        q: "Обязательно ли добавлять метку времени?",
        a: "Нет, но она включена по умолчанию. Без неё подпись не сможет подтвердить время подписания после истечения сертификата.",
      },
      {
        q: "Можно ли подписать 20 PDF сразу?",
        a: "Да. Перетащите их все в раздел Подписать, введите PIN один раз, и каждый PDF получит свою подпись. Существующие файлы не заменяются.",
      },
      {
        q: "Меняет ли Semna исходный PDF?",
        a: "Нет. Semna всегда сохраняет новую копию, а исходный файл остаётся без изменений.",
      },
      {
        q: "Как подписать PDF на msign.gov.md с Mac?",
        a: "Для подписи на сайтах Semna должна отвечать вместо MoldSign Server. Шаги описаны в [руководстве по MSign на Mac](@guides/msign-mac).",
      },
    ],
  },
  en: {
    slug: "sign-pdf-mac",
    title: "Sign a PDF on a Mac with your MoldSign token",
    metaTitle: "Sign a PDF on a Mac with a Moldovan USB token",
    description:
      "How to sign a PDF on a Mac with your MoldSign token in Semna: PAdES signature, timestamp, visible stamp, multiple signatures and batch signing with one PIN.",
    lede:
      "Drop the PDF on **Sign**, pick your options, enter your token PIN and you get a signed copy with a PAdES signature stored inside the PDF. The original stays untouched.",
    howTo: true,
    sections: [
      {
        id: "sign-pdf-steps",
        h: "How to sign a PDF on a Mac with your token",
        blocks: [
          { t: "shot", state: "03-sign-pdf", alt: "Semna with a PDF ready to sign: the page with its stamp on the left, and on the right the certificate, the PAdES format, the timestamp, the stamp and the red Sign button." },
          {
            t: "p",
            text: "A PAdES signature is stored inside the PDF, so the signed document opens in any PDF reader. It is the format MoldSign uses for PDFs.",
          },
          {
            t: "steps",
            items: [
              "Plug in your token and open Semna. If the token does not appear, see [installing on a Mac](@guides/install-mac).",
              "In the toolbar, choose **Sign**.",
              "Drop the PDF on the cloth on the left, where it says **Lay the documents here**, or click **Choose files…**. The PDF appears as a sheet with a preview of its page.",
              "The options are in the column on the right. If the token holds several certificates, pick the one to sign with under **Certificate**.",
              "Leave **Format** on **PAdES** and set the timestamp and stamp, explained below.",
              "Click the red **Sign** button at the bottom of the right column, choose a name and location for the signed file, then enter your PIN and click **Continue**.",
              "When **Signed** appears, click **Show in Finder** to find the file.",
            ],
          },
          {
            t: "p",
            text: "While signing, the right column shows the **Signing steps** one by one: **Token connection**, **PIN check**, **Signature on the token**, **Trusted timestamp**, **Long-term validation data** and **Saving the signed file**. If a step fails, you see exactly where it stopped.",
          },
          {
            t: "p",
            text: "You can also start from Finder: right-click the PDF, then **Quick Actions** or **Services**, **Sign with Semna**. The file opens in Semna ready to sign, and you enter the PIN there.",
          },
          {
            t: "p",
            text: "Under **Format** you can also choose XAdES or CAdES if the recipient asks for a separate signature file. See the guides on [.xades files](@guides/xades-file) and [.p7s files](@guides/p7s-file).",
          },
          {
            t: "p",
            text: "The legal validity of the signature comes from the qualified certificate STISC issued on your token, not from Semna. Semna only uses the token to sign.",
          },
        ],
      },
      {
        id: "timestamp",
        h: "Trusted timestamp: what it proves and when it fails",
        blocks: [
          {
            t: "p",
            text: "A timestamp proves when you signed, even after the certificate expires, and it needs internet.",
          },
          {
            t: "p",
            text: "**Add a trusted timestamp** is on by default. Semna asks the national timestamp server for it and accepts it only if it matches the document and comes from an authority on the trust list. You can change the server in settings under **Signing**, **Timestamp server**.",
          },
          {
            t: "p",
            text: "If the server does not answer, Semna saves nothing and shows this message:",
          },
          {
            t: "error",
            text: "Nothing was saved. Enter your PIN to try again, or sign without a timestamp. The signature is still made with your certificate, but it cannot prove when you signed once the certificate expires.",
            source: "Semna",
          },
          {
            t: "p",
            text: "You can click **Try again** or **Sign without timestamp**. If your network uses a proxy, set it in settings under **Signing**, **Proxy**.",
          },
          {
            t: "p",
            text: "With the timestamp on, PDFs also get **Add long-term validation data** by default, so the signature can still be verified years from now. If the certificate services do not answer, the signature is still valid, the long-term data is just not added, and Semna tells you so.",
          },
        ],
      },
      {
        id: "visible-stamp",
        h: "The visible stamp on the PDF page",
        blocks: [
          {
            t: "p",
            text: "Semna can add a neutral visible stamp to the page, placed wherever you want.",
          },
          {
            t: "list",
            items: [
              "**Show stamp on the page** is on by default. If you turn it off, the signature is still in the PDF, it just is not visible on the page.",
              "Click or drag on the page to place it. Scroll the document to put it on any page.",
              "The stamp shows Digitally signed by, the holder's name, the date and time, the reason and location, and the certificate issuer.",
              "You fill in **Reason** and **Location** each time you sign. The defaults are Digital signature and Moldova, and you change them in settings under **Signing**, **Default reason** and **Default location**.",
            ],
          },
        ],
      },
      {
        id: "multiple-signatures",
        h: "Multiple signatures on one PDF",
        blocks: [
          {
            t: "p",
            text: "A PDF that is already signed can take another signature, and the earlier signatures stay valid.",
          },
          {
            t: "p",
            text: "Drop the signed PDF on **Sign** and sign as usual. Semna adds the new signature after the existing ones without changing them. If the PDF already carries your signature, Semna warns you, because websites may refuse a second signature from you.",
          },
          {
            t: "p",
            text: "When verifying, the earlier signatures show a note that further signatures were added after them. That is normal for a document signed by several people.",
          },
          {
            t: "list",
            items: [
              "A password protected PDF cannot be signed. Remove the protection first.",
              "A certified PDF that allows no further signatures is refused with a clear message.",
            ],
          },
        ],
      },
      {
        id: "batch-signing",
        h: "Batch signing: several PDFs with one PIN entry",
        blocks: [
          { t: "shot", state: "04-sign-queued", alt: "Three PDFs on the cloth, each getting its own signature, and the Sign 3 button that signs them with one PIN entry." },
          {
            t: "p",
            text: "You can sign several PDFs at once, each with its own signature, and enter your PIN only once.",
          },
          {
            t: "steps",
            items: [
              "Drop all the PDFs on **Sign**, or add them with **Add files**.",
              "Keep **Each PDF** selected. **One signature** instead creates a single XAdES file covering all of them.",
              "Pick your options. The visible stamp goes at the lower right of each first page.",
              "Click **Sign** with the file count, then choose the folder for the signed PDFs.",
              "Enter your PIN once. At the end, **Batch finished** shows the result for each file.",
            ],
          },
          {
            t: "p",
            text: "Existing files are never replaced. Each signed copy is named `name-signed.pdf`, or `name-signed-2.pdf` and so on if that name is taken. If there is a problem with the token or the PIN, the batch stops rather than repeating it on every file.",
          },
        ],
      },
      {
        id: "where-saved",
        h: "Where the signed PDF is saved",
        blocks: [
          {
            t: "p",
            text: "Semna saves a new copy and the original file stays untouched.",
          },
          {
            t: "p",
            text: "When you sign, a save window opens with `name-signed.pdf` suggested in the same folder. You can change the name and folder. If you pick the original file itself, Semna asks you to choose a different name, because the original file stays untouched.",
          },
          {
            t: "p",
            text: "If you want a copy of every signed file in one place, choose a folder in Settings under **Signing**, **Copy of every signed file**. The originals stay where they are, and a name already taken gets a number instead of being replaced.",
          },
          {
            t: "p",
            text: "Each signature also appears in **History**, a local log of documents signed on this Mac, without their contents. To check the result, open the file in **Verify**, as described in the [verification guide](@guides/verify-signature).",
          },
        ],
      },
      {
        id: "algorithms",
        h: "Algorithms: SHA-256, SHA-384, SHA-512 and RSA-PSS",
        blocks: [
          {
            t: "p",
            text: "By default Semna signs with RSA SHA-256, marked as recommended.",
          },
          {
            t: "list",
            items: [
              "**RSA SHA-384** and **RSA SHA-512** are stronger, but some recipients and older software only accept RSA SHA-256. Check first if the document goes to an institution.",
              "**RSA-PSS** appears only when the token reports support for it.",
              "**SHA-1** is never used to sign PDFs. When verifying, Semna still reads older SHA-1 signatures.",
            ],
          },
          {
            t: "p",
            text: "You pick the algorithm under **Algorithm** each time you sign, and set the default in settings under **Signing**, **Default algorithm**.",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Does a PDF signed in Semna open in Adobe Reader or Preview?",
        a: "Yes. The PAdES signature is stored inside the PDF, so the document opens in any PDF reader.",
      },
      {
        q: "Do I have to add a timestamp?",
        a: "No, but it is on by default. Without it, the signature cannot prove when you signed once the certificate expires.",
      },
      {
        q: "Can I sign 20 PDFs at once?",
        a: "Yes. Drop them all on Sign, enter your PIN once and each PDF gets its own signature. Existing files are never replaced.",
      },
      {
        q: "Does Semna change the original PDF?",
        a: "No. Semna always saves a new copy and the original stays untouched.",
      },
      {
        q: "How do I sign a PDF on msign.gov.md from a Mac?",
        a: "For website signing, Semna has to answer in place of MoldSign Server. The steps are in the [MSign on Mac guide](@guides/msign-mac).",
      },
    ],
  },
};

export default article;
