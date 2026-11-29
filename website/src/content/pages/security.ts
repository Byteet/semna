import type { ArticleSet } from "../types";

const article: ArticleSet = {
  id: "security",
  updated: "2026-11-28",
  related: ["guides/msign-mac", "guides/maib-business-mac", "guides/mpass-mac", "guides/e-factura-mac", "guides/install-mac"],
  ro: {
    slug: "securitate",
    title: "Cum funcționează semnarea pe site-uri și ce protejează Semna",
    metaTitle: "Securitate: cum protejează Semna semnarea pe site-uri",
    description:
      "Legătura locală dintre browser și Semna: certificat doar pentru localhost.cts.md, listă exactă de site-uri și aprobare cu PIN pentru fiecare semnătură.",
    lede:
      "Când semnezi pe un site precum msign.gov.md, browserul vorbește cu un program de pe Mac-ul tău, iar Semna poate fi acel program. Pagina explică pe înțeles ce verifică Semna la fiecare cerere, ce trafic de rețea face și unde sunt limitele ei, fără promisiuni de securitate absolută.",
    sections: [
      {
        id: "certificat-local",
        h: "Certificatul local al Semna, valabil doar pentru localhost.cts.md",
        blocks: [
          {
            t: "p",
            text: "Semnarea pe site-uri este oprită până o pornești din `Site-uri`. Atunci Semna răspunde pe `https://localhost.cts.md:18443`, adresa unde site-urile caută MoldSign Server, iar pentru https are nevoie de un certificat.",
          },
          {
            t: "list",
            items: [
              "Semna își creează propriul certificat, semnat de ea însăși, valabil doar pentru numele `localhost.cts.md`.",
              "Certificatul nu este o autoritate de certificare. Chiar dacă cineva i-ar fura cheia, nu ar putea da drept un alt site.",
              "Cheia este creată în Keychain ca neexportabilă, deci nu poate fi copiată din Mac.",
              "Cheia livrată de STISC împreună cu MoldSign pentru această adresă nu este folosită niciodată.",
              "macOS îți cere parola când acorzi încredere certificatului, iar încrederea este dată doar pentru conexiuni TLS.",
            ],
          },
          {
            t: "p",
            text: "Butonul `Elimină certificatul` din `Jurnal tehnic` șterge certificatul, încrederea acordată și cheia. Pașii de pornire sunt în ghidul [msign.gov.md pe Mac](@guides/msign-mac).",
          },
        ],
      },
      {
        id: "lista-site-uri",
        h: "Cine poate cere o semnătură: doar site-urile pe care le alegi tu",
        blocks: [
          { t: "p", text: "Semna verifică de unde vine fiecare conexiune și ce site a trimis-o, înainte să facă orice altceva." },
          {
            t: "list",
            items: [
              "Ascultă doar pe 127.0.0.1, deci acceptă conexiuni numai de pe acest Mac. Nimic din rețea nu se poate conecta.",
              "Pe adresa securizată folosește TLS 1.2 sau mai nou.",
              "Acceptă doar site-urile din lista `Site-uri permise`, comparate exact. La început lista conține doar `https://msign.gov.md`.",
              "Nu acceptă metacaractere precum `*.md` și nici adrese http, pentru că traficul http poate fi modificat pe drum. Nici adresele locale sau IP nu pot fi adăugate.",
              "Când adaugi un site, Semna îți cere să verifici adresa literă cu literă.",
              "Răspunsurile poartă permisiunea CORS doar pentru site-ul care a cerut, niciodată pentru oricine.",
              "Verifică numele de gazdă din fiecare cerere, ca o pagină să nu poată ajunge la Semna sub alt nume printr-un atac de tip DNS rebinding.",
              "Un site care vrea să citească certificatul tău primește mai întâi o întrebare de la Semna. Dacă refuzi, site-ul vede același răspuns ca atunci când nu există niciun certificat.",
            ],
          },
          {
            t: "p",
            text: "Site-urile refuzate apar la `Site-uri blocate`, cu numărul de încercări, ca să vezi cine a încercat să folosească Semna.",
          },
        ],
      },
      {
        id: "portul-18480",
        h: "Excepția: adresa http pe portul 18480",
        blocks: [
          {
            t: "p",
            text: "Ca MoldSign, Semna răspunde și pe adresa simplă `http://localhost.cts.md:18480`, pentru că unele site-uri, precum business.maib.md, folosesc doar această adresă.",
          },
          {
            t: "list",
            items: [
              "Și această adresă acceptă conexiuni doar de pe acest Mac.",
              "Se aplică aceleași reguli: lista exactă de site-uri https, verificarea numelui de gazdă, întrebarea despre partajarea certificatului și aprobarea cu cod PIN.",
              "Limita, spusă deschis: pe această adresă legătura dintre browser și Semna nu este criptată. Ea nu iese din Mac, dar nu are protecția TLS de pe adresa securizată.",
            ],
          },
          { t: "p", text: "Dacă altă aplicație ocupă portul, Semna afișează un mesaj în `Site-uri`. Detalii în ghidul [maib business pe Mac](@guides/maib-business-mac)." },
        ],
      },
      {
        id: "aprobare",
        h: "Fiecare semnătură cere aprobarea ta în Semna și codul PIN",
        blocks: [
          { t: "p", text: "Un site din listă poate doar cere o semnătură. Semnătura există numai după ce o aprobi tu." },
          {
            t: "list",
            items: [
              "Pentru fiecare semnătură se deschide o fereastră Semna cu numele site-ului și documentul: PDF-ul afișat, sau textul pentru alte date, plus formatul, dimensiunea și amprenta SHA-256.",
              "Implicit, codul PIN nu este ținut minte. Dacă alegi `Ține minte PIN-ul pentru acest token`, el rămâne doar în Keychain-ul Mac-ului, se deschide cu Touch ID sau cu parola de login și nu ajunge niciodată la site.",
              "Ștampila vizibilă pe PDF-urile semnate pentru site-uri este dezactivată implicit. Dacă o pornești, o așezi tu în fereastra de aprobare, înainte de PIN.",
              "O singură cerere odată, ca un site să nu te poată îngropa în ferestre. Celelalte sunt refuzate cât una așteaptă.",
              "O cerere fără răspuns se închide după 10 minute, ca o fereastră uitată să nu fie aprobată din greșeală mai târziu.",
              "Rezultatul stă doar în memorie, este returnat o singură dată și doar site-ului care l-a cerut.",
              "Câmpul `httpCallBackURL` din cerere este ignorat, deci semnătura nu poate fi trimisă la altă adresă.",
              "Formatele pe care Semna nu le poate face sunt refuzate, nu semnate într-o formă mai slabă.",
              "SHA-1 este folosit doar când un site îl cere explicit, pentru cel mult 4 KB care nu sunt PDF, cum face mpass.gov.md la autentificare. Fereastra spune asta. Vezi [MPass pe Mac](@guides/mpass-mac).",
            ],
          },
          {
            t: "p",
            text: "Semna ține un jurnal local al cererilor: site-ul, ora, rezultatul, formatul, dimensiunea și amprenta documentului, fără conținutul lui și fără codul PIN. Jurnalul rămâne pe Mac și îl poți șterge cu `Șterge activitatea`. Semna vede doar ce i se trimite, așa că o eroare afișată doar pe pagina unui site trebuie adăugată de mână.",
          },
        ],
      },
      {
        id: "trafic-retea",
        h: "Ce trafic de rețea face Semna",
        blocks: [
          { t: "p", text: "În afara adreselor locale, Semna iese în rețea doar pentru mărci temporale, verificarea revocării, pictogramele site-urilor permise și verificarea actualizărilor." },
          {
            t: "list",
            items: [
              "**Mărci temporale:** Semna încearcă întâi https. Serverul național servește doar portul 80, așa că revine la http. Un răspuns este acceptat doar dacă se potrivește cu amprenta documentului și cu un număr aleator, este semnat corect și vine de la o autoritate de marcare temporală din lista de încredere. Cineva din rețea poate bloca o marcă temporală sau poate vedea că a fost cerută, împreună cu amprenta documentului, dar nu o poate falsifica.",
              "**OCSP și CRL:** adresele vin doar din certificate care duc la lista de încredere, deci un fișier semnat nu poate face Mac-ul să contacteze o adresă aleasă de el.",
              "**Actualizări:** o dată pe zi, o cerere https către `semna.md/latest.json` aduce cel mai nou număr de versiune. Nu se trimite nimic despre tine, tokenul sau documentele tale. Vercel, care găzduiește semna.md, vede adresa IP, ca la orice vizită pe un site. Semna nu descarcă și nu instalează nimic singură, iar verificarea o oprești în Setări, la `General`, `Actualizări`.",
              "**Pictogramele site-urilor:** Semna descarcă pictograma fiecărui site permis direct de pe acel site, niciodată printr-un alt serviciu, și o păstrează pe Mac. Pentru site-urile blocate nu face nicio cerere.",
              "**Proxy:** îl setezi în Setări, altfel Semna urmează proxy-ul din macOS.",
            ],
          },
          {
            t: "p",
            text: "Tot ce vine prin http simplu este semnat de emitentul lui, iar Semna verifică acea semnătură înainte să folosească datele.",
          },
        ],
      },
      {
        id: "drivere",
        h: "Driverele tokenului rulează în Semna și văd codul PIN",
        blocks: [
          {
            t: "p",
            text: "Semna vorbește cu tokenul prin driverul producătorului. Driverul rulează în interiorul Semna și vede codurile PIN pe care le introduci, de aceea contează de unde vine.",
          },
          {
            t: "list",
            items: [
              "Instalează driverul doar din sursa oficială a producătorului. Pagina [Drivere](@drivers) arată ce driver îți trebuie.",
              "În Setări, `Adaugă un driver…` este pentru cazuri speciale. Adaugă doar drivere de la producătorul tokenului.",
              "Semna nu încarcă automat un driver dacă contul tău poate modifica fișierul sau un dosar de deasupra lui, pentru că alt program l-ar putea înlocui. Setările spun care cale a fost refuzată, iar dacă ai încredere în acel driver, îi alegi dosarul de mână.",
              "Semna construită din codul sursă rulează fără hardened runtime, pentru că verificarea bibliotecilor ar opri încărcarea driverelor producătorilor. O versiune distribuită are nevoie de Developer ID, notarizare și hardened runtime cu o excepție pentru drivere. Prima versiune notarizată nu este încă publicată.",
            ],
          },
        ],
      },
      {
        id: "pe-mac",
        h: "Ce rămâne pe Mac: PIN salvat, Spotlight, asistentul pentru token, linkuri",
        blocks: [
          { t: "p", text: "Câteva funcții opționale lucrează doar local. Toate sunt dezactivate implicit." },
          {
            t: "list",
            items: [
              "**PIN salvat.** Doar dacă alegi. Stă în Keychain-ul acestui Mac, se deschide cu Touch ID sau cu parola de login și nu este trimis nicăieri. Un PIN respins de token este șters imediat, iar Semna nu îl încearcă a doua oară.",
              "**Spotlight.** Cu `Afișează documentele semnate în Spotlight`, Semna adaugă în indexul local doar numele fișierului, data semnării și formatul. Când oprești opțiunea, le scoate din Spotlight.",
              "**Asistentul pentru token.** Cu `Deschide Semna când conectați un token sau un cititor de carduri`, un mic asistent pornește odată cu Mac-ul și așteaptă un dispozitiv USB. Nu folosește rețeaua, nu citește fișiere și nu face nimic altceva decât să deschidă Semna.",
              "**Finder, Shortcuts și linkurile semna://.** Doar deschid în Semna un ecran cu fișierele. Niciuna dintre aceste căi nu poate semna singură: semnătura cere în continuare verificarea ta în Semna și PIN-ul.",
            ],
          },
        ],
      },
      {
        id: "cod-deschis",
        h: "Cod deschis, limite cunoscute și raportarea problemelor de securitate",
        blocks: [
          {
            t: "p",
            text: "Semna este open source sub licența MIT. Oricine poate citi pe [GitHub](https://github.com/Byteet/semna) codul care face tot ce scrie pe această pagină, inclusiv regulile legăturii cu browserul.",
          },
          {
            t: "list",
            items: [
              "Semnarea pe site-uri a fost testată pe msign.gov.md și nu este o integrare oficială STISC.",
              "Un site pe care îl permiți și căruia îi partajezi certificatul vede numele tău și celelalte date din certificat, inclusiv un eventual număr de identificare.",
              "Validarea pe termen lung a fost testată cu o autoritate de certificare locală, nu încă cu serviciile OCSP și CRL din Moldova.",
              "Semna este independentă de STISC și este oferită ca atare. Valabilitatea juridică a semnăturii vine din certificatul calificat emis de STISC, nu din Semna.",
            ],
          },
          {
            t: "p",
            text: "Dacă găsești o problemă de securitate, raporteaz-o pe [GitHub](https://github.com/Byteet/semna/issues). Nu pune în raport coduri PIN, certificate sau documente.",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Poate un site să semneze ceva în numele meu fără să știu?",
        a: "Nu prin Semna. Fiecare semnătură deschide o fereastră Semna cu site-ul și documentul și se face doar după ce introduci codul PIN. Doar site-urile din lista ta pot cere.",
      },
      {
        q: "Semna îmi păstrează codul PIN sau documentele?",
        a: "Documentele, nu. Jurnalul local păstrează doar site-ul, rezultatul și o amprentă a documentului, fără conținutul lui. Codul PIN nu este ținut minte, decât dacă alegi tu să-l salvezi, iar atunci rămâne doar în Keychain-ul Mac-ului.",
      },
      {
        q: "De ce îmi cere macOS parola pentru certificatul Semna?",
        a: "Ca browserul să aibă încredere în conexiunea https către Semna. Certificatul este valabil doar pentru localhost.cts.md și nu poate garanta pentru alt site.",
      },
      {
        q: "Se poate conecta cineva din rețea la Semna?",
        a: "Nu. Ambele adrese locale ascultă doar pe 127.0.0.1 și acceptă conexiuni numai de pe acest Mac.",
      },
      {
        q: "Cum raportez o problemă de securitate?",
        a: "Pe GitHub, la [github.com/Byteet/semna/issues](https://github.com/Byteet/semna/issues). Descrie problema fără coduri PIN, certificate sau documente.",
      },
    ],
  },
  ru: {
    slug: "bezopasnost",
    title: "Как работает подпись на сайтах и что защищает Semna",
    metaTitle: "Безопасность: как Semna защищает подпись на сайтах",
    description:
      "Как устроена локальная связь браузера с Semna: сертификат только для localhost.cts.md, точный список сайтов, подтверждение PIN-кодом для каждой подписи.",
    lede:
      "Когда вы подписываете на сайте вроде msign.gov.md, браузер обращается к программе на вашем Mac, и этой программой может быть Semna. Здесь простыми словами описано, что Semna проверяет в каждом запросе, какой сетевой трафик она создаёт и где её ограничения, без обещаний абсолютной безопасности.",
    sections: [
      {
        id: "certificat-local",
        h: "Локальный сертификат Semna, действующий только для localhost.cts.md",
        blocks: [
          {
            t: "p",
            text: "Подпись на сайтах выключена, пока вы не включите её в разделе `Сайты`. Тогда Semna отвечает на `https://localhost.cts.md:18443`, адресе, где сайты ищут MoldSign Server, и для https ей нужен сертификат.",
          },
          {
            t: "list",
            items: [
              "Semna создаёт собственный самоподписанный сертификат, действующий только для имени `localhost.cts.md`.",
              "Этот сертификат не является центром сертификации. Даже если бы кто-то украл его ключ, он не смог бы выдать себя за другой сайт.",
              "Ключ создаётся в Связке ключей как неэкспортируемый, поэтому скопировать его с Mac нельзя.",
              "Ключ, который STISC поставляет вместе с MoldSign для этого адреса, никогда не используется.",
              "macOS запрашивает пароль, когда вы доверяете сертификату, и доверие выдаётся только для соединений TLS.",
            ],
          },
          {
            t: "p",
            text: "Кнопка `Удалить сертификат` в разделе `Технический журнал` удаляет сертификат, доверие к нему и ключ. Шаги включения описаны в руководстве [msign.gov.md на Mac](@guides/msign-mac).",
          },
        ],
      },
      {
        id: "lista-site-uri",
        h: "Кто может запросить подпись: только сайты, которые выбрали вы",
        blocks: [
          { t: "p", text: "Прежде чем что-либо делать, Semna проверяет, откуда пришло соединение и какой сайт его отправил." },
          {
            t: "list",
            items: [
              "Слушает только 127.0.0.1, поэтому принимает подключения только с этого Mac. Из сети подключиться нельзя.",
              "На защищённом адресе использует TLS 1.2 или новее.",
              "Принимает только сайты из блока `Разрешённые сайты` при точном совпадении. Изначально в списке только `https://msign.gov.md`.",
              "Не принимает шаблоны вроде `*.md` и адреса http, потому что трафик http можно изменить по пути. Локальные адреса и IP тоже нельзя добавить.",
              "При добавлении сайта Semna просит проверить адрес побуквенно.",
              "Разрешение CORS в ответах выдаётся только сайту, который сделал запрос, и никогда всем подряд.",
              "Проверяет имя хоста в каждом запросе, чтобы страница не могла добраться до Semna под другим именем с помощью атаки DNS rebinding.",
              "Сайт, который хочет прочитать ваш сертификат, сначала получает вопрос от Semna. Если вы откажете, сайт увидит такой же ответ, как будто сертификата нет.",
            ],
          },
          {
            t: "p",
            text: "Отклонённые сайты появляются в блоке `Заблокированные сайты` с числом попыток, чтобы вы видели, кто пытался обратиться к Semna.",
          },
        ],
      },
      {
        id: "portul-18480",
        h: "Исключение: адрес http на порту 18480",
        blocks: [
          {
            t: "p",
            text: "Как и MoldSign, Semna отвечает и на простом адресе `http://localhost.cts.md:18480`, потому что некоторые сайты, например business.maib.md, используют только его.",
          },
          {
            t: "list",
            items: [
              "Этот адрес тоже принимает подключения только с этого Mac.",
              "Действуют те же правила: точный список сайтов https, проверка имени хоста, вопрос о передаче сертификата и подтверждение PIN-кодом.",
              "Честно об ограничении: на этом адресе связь между браузером и Semna не шифруется. Она не выходит за пределы Mac, но у неё нет защиты TLS, как на защищённом адресе.",
            ],
          },
          { t: "p", text: "Если порт занят другим приложением, Semna показывает сообщение в разделе `Сайты`. Подробнее в руководстве [maib business на Mac](@guides/maib-business-mac)." },
        ],
      },
      {
        id: "aprobare",
        h: "Каждая подпись требует вашего подтверждения в Semna и PIN-кода",
        blocks: [
          { t: "p", text: "Сайт из списка может только попросить подпись. Подпись появляется лишь после вашего подтверждения." },
          {
            t: "list",
            items: [
              "Для каждой подписи открывается окно Semna с именем сайта и документом: показывается PDF или текст для других данных, а также формат, размер и отпечаток SHA-256.",
              "По умолчанию PIN-код не запоминается. Если выбрать `Запомнить PIN для этого токена`, он хранится только в Связке ключей Mac, открывается по Touch ID или паролю входа и никогда не попадает на сайт.",
              "Видимый штамп на PDF, подписанных для сайтов, по умолчанию выключен. Если его включить, вы сами размещаете его в окне подтверждения перед вводом PIN.",
              "Только один запрос за раз, чтобы сайт не мог завалить вас окнами. Пока один ждёт, остальные отклоняются.",
              "Запрос без ответа закрывается через 10 минут, чтобы забытое окно нельзя было случайно подтвердить позже.",
              "Результат хранится только в памяти, возвращается один раз и только сайту, который его запросил.",
              "Поле `httpCallBackURL` в запросе игнорируется, поэтому подпись нельзя отправить на другой адрес.",
              "Форматы, которые Semna не умеет создавать, отклоняются, а не подписываются в более слабом виде.",
              "SHA-1 используется, только когда сайт прямо его запрашивает, для данных не больше 4 КБ, которые не являются PDF, как делает mpass.gov.md при входе. Окно сообщает об этом. См. [MPass на Mac](@guides/mpass-mac).",
            ],
          },
          {
            t: "p",
            text: "Semna ведёт локальный журнал запросов: сайт, время, результат, формат, размер и отпечаток документа, без его содержимого и без PIN-кода. Журнал остаётся на Mac, очистить его можно кнопкой `Очистить активность`. Semna видит только то, что ей отправлено, поэтому ошибку, которую сайт показывает лишь на своей странице, нужно добавить вручную.",
          },
        ],
      },
      {
        id: "trafic-retea",
        h: "Какой сетевой трафик создаёт Semna",
        blocks: [
          { t: "p", text: "Помимо локальных адресов, Semna выходит в сеть только за метками времени, для проверки отзыва, за значками разрешённых сайтов и для проверки обновлений." },
          {
            t: "list",
            items: [
              "**Метки времени:** сначала Semna пробует https. Национальный сервер работает только на порту 80, поэтому она переходит на http. Ответ принимается, только если он совпадает с отпечатком документа и случайным числом, правильно подписан и пришёл от службы меток времени из доверенного списка. Кто-то в сети может заблокировать метку времени или увидеть, что она запрашивалась, вместе с отпечатком документа, но подделать её не может.",
              "**OCSP и CRL:** адреса берутся только из сертификатов, которые ведут к доверенному списку, поэтому подписанный файл не может заставить Mac обратиться по адресу на свой выбор.",
              "**Обновления:** раз в день запрос https к `semna.md/latest.json` получает номер новой версии. Ничего о вас, вашем токене или документах не передаётся. Vercel, где размещён semna.md, видит IP-адрес, как при любом посещении сайта. Semna ничего не скачивает и не устанавливает сама, а проверку можно отключить в настройках, вкладка `Общие`, раздел `Обновления`.",
              "**Значки сайтов:** Semna загружает значок каждого разрешённого сайта прямо с этого сайта, никогда через сторонние сервисы, и хранит его на Mac. К заблокированным сайтам запросов нет.",
              "**Прокси:** задаётся в настройках, иначе Semna использует прокси macOS.",
            ],
          },
          {
            t: "p",
            text: "Всё, что приходит по простому http, подписано его издателем, и Semna проверяет эту подпись, прежде чем использовать данные.",
          },
        ],
      },
      {
        id: "drivere",
        h: "Драйверы токена работают внутри Semna и видят PIN-код",
        blocks: [
          {
            t: "p",
            text: "Semna работает с токеном через драйвер производителя. Драйвер выполняется внутри Semna и видит вводимые PIN-коды, поэтому важно, откуда он взят.",
          },
          {
            t: "list",
            items: [
              "Устанавливайте драйвер только из официального источника производителя. Нужный драйвер указан на странице [Драйверы](@drivers).",
              "Кнопка `Добавить драйвер…` в настройках нужна для особых случаев. Добавляйте только драйверы от производителя токена.",
              "Semna не загружает драйвер автоматически, если ваша учётная запись может изменить файл или папку над ним, потому что другая программа могла бы его подменить. В настройках видно, какой путь отклонён, и если вы доверяете этому драйверу, его папку можно выбрать вручную.",
              "Semna, собранная из исходного кода, работает без hardened runtime, потому что проверка библиотек помешала бы загрузке драйверов производителей. Для распространяемой версии нужны Developer ID, нотаризация и hardened runtime с исключением для драйверов. Первая нотаризованная версия ещё не вышла.",
            ],
          },
        ],
      },
      {
        id: "na-mac",
        h: "Что остаётся на Mac: сохранённый PIN, Spotlight, помощник для токена, ссылки",
        blocks: [
          { t: "p", text: "Несколько необязательных функций работают только локально. Все они выключены по умолчанию." },
          {
            t: "list",
            items: [
              "**Сохранённый PIN.** Только если вы так решите. Хранится в Связке ключей этого Mac, открывается по Touch ID или паролю входа и никуда не передаётся. PIN, который токен отклонил, сразу удаляется, и Semna не пробует его второй раз.",
              "**Spotlight.** С пунктом `Показывать подписанные документы в Spotlight` Semna добавляет в локальный индекс только имя файла, дату подписи и формат. Если выключить пункт, они удаляются из Spotlight.",
              "**Помощник для токена.** С пунктом `Открывать Semna при подключении токена или кардридера` небольшой помощник запускается вместе с Mac и ждёт USB-устройство. Он не использует сеть, не читает файлы и ничего не делает, кроме открытия Semna.",
              "**Finder, Команды и ссылки semna://.** Они только открывают в Semna экран с файлами. Ни один из этих путей не может подписать сам: подпись по-прежнему требует вашей проверки в Semna и PIN-кода.",
            ],
          },
        ],
      },
      {
        id: "cod-deschis",
        h: "Открытый код, известные ограничения и сообщения о проблемах безопасности",
        blocks: [
          {
            t: "p",
            text: "Semna распространяется с открытым кодом под лицензией MIT. Любой может прочитать на [GitHub](https://github.com/Byteet/semna) код, который делает всё описанное на этой странице, включая правила связи с браузером.",
          },
          {
            t: "list",
            items: [
              "Подпись на сайтах проверена на msign.gov.md и не является официальной интеграцией STISC.",
              "Сайт, который вы разрешили и которому передали сертификат, видит ваше имя и другие данные сертификата, включая идентификационный номер, если он там есть.",
              "Долгосрочная проверка подписей испытана с локальным центром сертификации, но пока не с молдавскими службами OCSP и CRL.",
              "Semna не зависит от STISC и предоставляется как есть. Юридическую силу подписи даёт квалифицированный сертификат STISC, а не Semna.",
            ],
          },
          {
            t: "p",
            text: "Если вы нашли проблему безопасности, сообщите о ней на [GitHub](https://github.com/Byteet/semna/issues). Не прикладывайте к сообщению PIN-коды, сертификаты и документы.",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Может ли сайт подписать что-то от моего имени без моего ведома?",
        a: "Через Semna нет. Каждая подпись открывает окно Semna с сайтом и документом и создаётся только после ввода PIN-кода. Запрашивать могут только сайты из вашего списка.",
      },
      {
        q: "Хранит ли Semna мой PIN-код или документы?",
        a: "Документы нет. Локальный журнал хранит только сайт, результат и отпечаток документа, без его содержимого. PIN-код не запоминается, если вы сами не решите его сохранить, и тогда он хранится только в Связке ключей Mac.",
      },
      {
        q: "Зачем macOS просит пароль для сертификата Semna?",
        a: "Чтобы браузер доверял https-соединению с Semna. Сертификат действует только для localhost.cts.md и не может подтверждать другие сайты.",
      },
      {
        q: "Может ли кто-то из сети подключиться к Semna?",
        a: "Нет. Оба локальных адреса слушают только 127.0.0.1 и принимают подключения только с этого Mac.",
      },
      {
        q: "Как сообщить о проблеме безопасности?",
        a: "На GitHub, по адресу [github.com/Byteet/semna/issues](https://github.com/Byteet/semna/issues). Опишите проблему без PIN-кодов, сертификатов и документов.",
      },
    ],
  },
  en: {
    slug: "security",
    title: "How website signing works and what Semna protects",
    metaTitle: "Security: how Semna protects signing on websites",
    description:
      "How the local link between your browser and Semna works: a certificate only for localhost.cts.md, an exact website list, PIN approval for every signature.",
    lede:
      "When you sign on a website such as msign.gov.md, your browser talks to a program on your Mac, and Semna can be that program. This page explains in plain terms what Semna checks on every request, what network traffic it makes and where its limits are, with no promise of absolute security.",
    sections: [
      {
        id: "certificat-local",
        h: "Semna's local certificate, valid only for localhost.cts.md",
        blocks: [
          {
            t: "p",
            text: "Website signing stays off until you turn it on in `Websites`. Semna then answers on `https://localhost.cts.md:18443`, where websites look for MoldSign Server, and https needs a certificate.",
          },
          {
            t: "list",
            items: [
              "Semna creates its own self-signed certificate, valid only for the name `localhost.cts.md`.",
              "The certificate is not a certificate authority. Even if someone stole its key, they could not pose as any other site.",
              "The key is created in the keychain as non-extractable, so it cannot be copied off the Mac.",
              "The key STISC ships with MoldSign for this address is never used.",
              "macOS asks for your password when you trust the certificate, and the trust covers TLS connections only.",
            ],
          },
          {
            t: "p",
            text: "`Remove certificate` under `Technical log` deletes the certificate, its trust and its key. The setup steps are in the [msign.gov.md on a Mac](@guides/msign-mac) guide.",
          },
        ],
      },
      {
        id: "lista-site-uri",
        h: "Who can ask for a signature: only the websites you choose",
        blocks: [
          { t: "p", text: "Before doing anything else, Semna checks where each connection comes from and which website sent it." },
          {
            t: "list",
            items: [
              "It listens on 127.0.0.1 only, so it accepts connections from this Mac alone. Nothing on the network can connect.",
              "On the secure address it uses TLS 1.2 or later.",
              "It accepts only websites on the `Allowed websites` list, matched exactly. The list starts with `https://msign.gov.md` only.",
              "It accepts no wildcards such as `*.md` and no http addresses, because plain http can be altered on the way. Local names and IP addresses cannot be added either.",
              "When you add a site, Semna asks you to check the address letter by letter.",
              "Responses carry CORS permission only for the website that asked, never for everyone.",
              "It checks the host name on every request, so a page cannot reach Semna under another name through a DNS rebinding attack.",
              "A website that wants to read your certificate first gets a question from Semna. If you say no, the site sees the same answer as when there is no certificate at all.",
            ],
          },
          {
            t: "p",
            text: "Refused websites appear under `Blocked websites` with the number of attempts, so you can see who tried to use Semna.",
          },
        ],
      },
      {
        id: "portul-18480",
        h: "The exception: the http address on port 18480",
        blocks: [
          {
            t: "p",
            text: "Like MoldSign, Semna also answers on the plain address `http://localhost.cts.md:18480`, because some websites, such as business.maib.md, use only that one.",
          },
          {
            t: "list",
            items: [
              "This address also accepts connections from this Mac only.",
              "The same rules apply: the exact list of https websites, the host name check, the question about sharing your certificate, and approval with your PIN.",
              "The limit, stated plainly: on this address the link between your browser and Semna is not encrypted. It never leaves the Mac, but it lacks the TLS protection of the secure address.",
            ],
          },
          { t: "p", text: "If another app holds the port, Semna shows a message in `Websites`. Details in the [maib business on a Mac](@guides/maib-business-mac) guide." },
        ],
      },
      {
        id: "aprobare",
        h: "Every signature needs your approval in Semna and your PIN",
        blocks: [
          { t: "p", text: "A website on the list can only ask for a signature. The signature exists only once you approve it." },
          {
            t: "list",
            items: [
              "Each signature opens a Semna window with the website's name and the document: the PDF itself, or the text for other data, plus the format, the size and the SHA-256 fingerprint.",
              "By default the PIN is not remembered. If you choose `Remember PIN for this token`, it stays only in your Mac's Keychain, opens with Touch ID or your login password, and never reaches the website.",
              "The visible stamp on PDFs signed for websites is off by default. If you turn it on, you place it yourself in the approval window, before the PIN.",
              "One request at a time, so a website cannot bury you in prompts. Others are refused while one is waiting.",
              "An unanswered request closes after 10 minutes, so a forgotten window cannot be approved by accident later.",
              "The result stays in memory, is returned once, and only to the website that asked.",
              "The `httpCallBackURL` field in a request is ignored, so the signature cannot be sent to another address.",
              "Formats Semna cannot make are refused rather than signed in a weaker form.",
              "SHA-1 is used only when a website explicitly asks for it, on 4 KB or less that is not a PDF, as mpass.gov.md does at sign-in. The window says so. See [MPass on a Mac](@guides/mpass-mac).",
            ],
          },
          {
            t: "p",
            text: "Semna keeps a local log of requests: the website, the time, the outcome, the format, the size and the document's fingerprint, with no document contents and no PIN. The log stays on the Mac, and `Clear activity` erases it. Semna only sees what is sent to it, so an error shown only on a website's own page has to be added by hand.",
          },
        ],
      },
      {
        id: "trafic-retea",
        h: "What network traffic Semna makes",
        blocks: [
          { t: "p", text: "Apart from the local addresses, Semna goes online only for timestamps, revocation checks, the icons of allowed websites and the update check." },
          {
            t: "list",
            items: [
              "**Timestamps:** https is tried first. The national server only serves port 80, so Semna falls back to http. A reply is accepted only if it matches the document digest and a random nonce, is correctly signed, and comes from a timestamp authority on the trust list. Someone on the network can block a timestamp or see that one was requested and its document hash, but cannot forge one.",
              "**OCSP and CRL:** addresses come only from certificates that chain to the trust list, so a signed file cannot make your Mac call an address of its choosing.",
              "**Updates:** once a day, an https request to `semna.md/latest.json` fetches the newest version number. Nothing about you, your token or your documents is sent. Vercel, which hosts semna.md, sees the IP address, as with any website visit. Semna never downloads or installs anything by itself, and you can turn the check off in Settings under `General`, `Updates`.",
              "**Website icons:** Semna downloads each allowed website's icon directly from that website, never through another service, and keeps it on your Mac. It makes no request to blocked websites.",
              "**Proxy:** set in Settings, otherwise Semna follows the macOS proxy.",
            ],
          },
          {
            t: "p",
            text: "Everything sent over plain http is signed by its issuer, and Semna checks that signature before using it.",
          },
        ],
      },
      {
        id: "drivere",
        h: "Token drivers run inside Semna and see your PIN",
        blocks: [
          {
            t: "p",
            text: "Semna talks to your token through the manufacturer's driver. The driver runs inside Semna and sees the PINs you type, which is why its source matters.",
          },
          {
            t: "list",
            items: [
              "Install the driver only from the manufacturer's official source. The [Drivers](@drivers) page shows which one you need.",
              "`Add a driver…` in Settings is for special cases. Only add drivers from your token's manufacturer.",
              "Semna does not load a driver automatically if your user account can change the file or a folder above it, because another program could replace it. Settings shows which path was refused, and if you trust that driver, you choose its folder yourself.",
              "Semna built from source runs without the hardened runtime, because its library check would stop the manufacturers' drivers from loading. A distributed build needs a Developer ID, notarization and the hardened runtime with an exception for drivers. The first notarized release is not out yet.",
            ],
          },
        ],
      },
      {
        id: "on-your-mac",
        h: "What stays on your Mac: saved PIN, Spotlight, the token helper, links",
        blocks: [
          { t: "p", text: "A few optional features work only locally. All of them are off by default." },
          {
            t: "list",
            items: [
              "**Saved PIN.** Only if you choose. It lives in this Mac's Keychain, opens with Touch ID or your login password, and is never sent anywhere. A PIN the token rejects is deleted at once, and Semna never tries it twice.",
              "**Spotlight.** With `Show signed documents in Spotlight`, Semna adds only the file name, the signing date and the format to the local index. Turning it off removes them from Spotlight.",
              "**The token helper.** With `Open Semna when a token or card reader is plugged in`, a small helper starts with your Mac and waits for a USB device. It uses no network, reads no files and does nothing but open Semna.",
              "**Finder, Shortcuts and semna:// links.** They only open a Semna screen with the files. None of them can sign by itself: a signature still needs your review in Semna and your PIN.",
            ],
          },
        ],
      },
      {
        id: "cod-deschis",
        h: "Open source, known limits and reporting security issues",
        blocks: [
          {
            t: "p",
            text: "Semna is open source under the MIT license. Anyone can read the code behind everything on this page, including the browser link rules, on [GitHub](https://github.com/Byteet/semna).",
          },
          {
            t: "list",
            items: [
              "Website signing was tested on msign.gov.md and is not an official STISC integration.",
              "A website you allow and share your certificate with sees your name and the other details in the certificate, including any ID number it holds.",
              "Long-term validation was tested against a local certificate authority, not yet against the live Moldovan OCSP and CRL services.",
              "Semna is independent of STISC and provided as is. The legal validity of a signature comes from the qualified certificate issued by STISC, not from Semna.",
            ],
          },
          {
            t: "p",
            text: "If you find a security issue, report it on [GitHub](https://github.com/Byteet/semna/issues). Don't include PINs, certificates or documents in the report.",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Can a website sign something in my name without me knowing?",
        a: "Not through Semna. Every signature opens a Semna window with the website and the document, and happens only after you enter your PIN. Only websites on your list can ask.",
      },
      {
        q: "Does Semna keep my PIN or my documents?",
        a: "Not your documents. The local log holds only the website, the outcome and a fingerprint of the document, not its contents. The PIN is not remembered unless you choose to save it, and then it stays only in your Mac's Keychain.",
      },
      {
        q: "Why does macOS ask for my password for Semna's certificate?",
        a: "So that your browser trusts the https connection to Semna. The certificate is valid only for localhost.cts.md and cannot vouch for any other site.",
      },
      {
        q: "Can someone on my network connect to Semna?",
        a: "No. Both local addresses listen on 127.0.0.1 only and accept connections from this Mac alone.",
      },
      {
        q: "How do I report a security issue?",
        a: "On GitHub, at [github.com/Byteet/semna/issues](https://github.com/Byteet/semna/issues). Describe the problem without PINs, certificates or documents.",
      },
    ],
  },
};

export default article;
