import type { ArticleSet } from "../../types";

const article: ArticleSet = {
  id: "moldsign-server-not-working",
  updated: "2026-11-28",
  related: [
    "guides/msign-mac",
    "guides/install-mac",
    "troubleshooting/no-certificate-found",
    "troubleshooting/token-not-detected-mac",
    "guides/maib-business-mac",
  ],
  ro: {
    slug: "moldsign-server-nu-functioneaza",
    title: "MoldSign Server nu funcționează pe Mac? Cauze și soluții",
    metaTitle: "MoldSign Server nu funcționează pe Mac: cauze și soluții",
    description:
      "MoldSign Server nu răspunde pe Mac și site-ul nu vede tokenul? Cauze: Java, Rosetta, certificat, port ocupat, drivere. Ce verifici și ce alternativă ai.",
    lede:
      "Când MoldSign Server nu rulează sau browserul nu ajunge la el, site-uri precum msign.gov.md nu văd tokenul, chiar dacă e conectat. Mai jos găsești cauzele obișnuite pe un Mac, cum le verifici și o alternativă: Semna răspunde pe aceeași adresă locală.",
    sections: [
      {
        id: "ce-face-moldsign-server",
        h: "Ce face MoldSign Server pe Mac",
        blocks: [
          {
            t: "p",
            text: "MoldSign Server este serviciul de fundal care leagă site-urile de tokenul tău. Este o aplicație Java care pornește la autentificare și așteaptă cereri pe adresa `https://localhost.cts.md:18443`, o adresă care duce înapoi la propriul tău Mac.",
          },
          {
            t: "p",
            text: "Când apeși „Semnează” pe msign.gov.md, pagina din browser trimite documentul la această adresă. Serviciul vorbește cu tokenul prin driverul producătorului, îți cere codul PIN și întoarce semnătura site-ului. Unele site-uri, precum business.maib.md, folosesc și adresa simplă `http://localhost.cts.md:18480`.",
          },
          {
            t: "p",
            text: "Deci „MoldSign Server nu funcționează” înseamnă că s-a rupt o verigă din acest lanț: serviciul nu pornește, browserul nu are încredere în conexiune, portul e ocupat de alt program sau serviciul nu vede tokenul.",
          },
        ],
      },
      {
        id: "cauze",
        h: "De ce nu funcționează MoldSign Server pe Mac: cauze frecvente",
        blocks: [
          {
            t: "list",
            items: [
              "**Java.** MoldSign Server este o aplicație Java. Dacă partea Java nu pornește, de exemplu după o actualizare macOS sau o instalare incompletă, nimic nu răspunde pe adresa locală, iar site-ul se poartă ca și cum MoldSign n-ar fi instalat.",
              "**Apple Silicon și Rosetta.** Pe un Mac cu cip M, programele și driverele făcute doar pentru procesoare Intel rulează prin Rosetta sau deloc. Un driver de token fără versiune pentru Apple Silicon nu poate fi încărcat de un program nativ. Apple renunță treptat la Rosetta în versiunile viitoare de macOS.",
              "**Versiunea pentru macOS rămâne în urma celei pentru Windows.** La momentul scrierii, MoldSign pentru macOS este la versiunea 2.4.12, iar cea pentru Windows la 2.4.14. Instalarea pe macOS a avut nevoie uneori de o soluție în Terminal.",
              "**Încrederea în certificatul pentru localhost.cts.md.** Legătura cu adresa locală este https, deci browserul trebuie să aibă încredere în certificatul prezentat pe `localhost.cts.md`. Dacă nu are, site-ul nu primește niciun răspuns, deși serviciul rulează.",
              "**Portul este ocupat.** Pe portul 18443, la fel ca pe 18480, poate asculta un singur program. Dacă alt program ține portul, MoldSign Server nu poate porni pe el.",
              "**Serviciul nu pornește la autentificare.** MoldSign Server pornește printr-un element de login, fișierul `~/Library/LaunchAgents/md.gov.stisc.MoldSign.plist`. Dacă fișierul lipsește sau elementul a fost dezactivat, după o repornire nu mai ascultă nimeni pe adresă.",
              "**Drivere.** Dacă driverul tokenului lipsește sau nu are versiune pentru Mac-ul tău, serviciul rulează, dar nu vede niciun certificat. Atunci apare de obicei mesajul [„Nu s-a găsit niciun certificat!”](@troubleshooting/no-certificate-found).",
            ],
          },
        ],
      },
      {
        id: "ce-verifici",
        h: "Ce verifici când MoldSign Server nu răspunde",
        blocks: [
          {
            t: "p",
            text: "Verificările de mai jos merg de la simplu la tehnic. Te oprești la prima care arată problema.",
          },
          {
            t: "steps",
            items: [
              "Conectează tokenul direct la Mac, fără hub, și verifică dacă ai instalat driverul pentru modelul tău. Lista pe modele este pe pagina cu [driverele](@drivers), iar problemele de conectare sunt în [tokenul nu e detectat pe Mac](@troubleshooting/token-not-detected-mac).",
              "Caută pictograma MoldSign Server în bara de meniu. Dacă nu e acolo, deconectează-te din contul macOS și autentifică-te din nou sau repornește Mac-ul, ca serviciul să pornească prin elementul de login.",
              "Deschide System Settings, General, Login Items și verifică dacă elementele MoldSign sunt permise să ruleze în fundal. În Terminal, `ls ~/Library/LaunchAgents/md.gov.stisc.MoldSign.plist` îți arată dacă fișierul elementului de login există.",
              "Vezi cine ascultă pe port cu comanda `lsof -nP -iTCP:18443 -sTCP:LISTEN` în Terminal. Dacă nu apare nimic, serviciul nu rulează. Dacă apare un proces, numele lui îți spune ce program ține portul. MoldSign Server, fiind aplicație Java, apare de obicei ca java.",
              "Deschide `https://localhost.cts.md:18443` direct în browser. Dacă browserul avertizează despre certificat, problema este încrederea. Dacă spune că nu se poate conecta, nimic nu ascultă pe adresă.",
              "Încearcă același site în alt browser. Dacă merge într-unul și nu în celălalt, cauza ține de setările browserului, nu de token.",
              "Reîncarcă pagina site-ului și încearcă din nou semnarea.",
            ],
          },
          {
            t: "note",
            tone: "info",
            text: "Dacă vezi mesajul „Nu s-a găsit niciun certificat!”, serviciul răspunde, dar nu vede tokenul. Mergi direct la [ghidul pentru acest mesaj](@troubleshooting/no-certificate-found).",
          },
        ],
      },
      {
        id: "alternativa-semna",
        h: "Alternativa pe Mac: Semna răspunde pe aceeași adresă",
        blocks: [
          {
            t: "p",
            text: "Semna este o aplicație nativă pentru Mac, universală pentru Apple Silicon și Intel, fără Java și fără Rosetta. Când pornești semnarea pe site-uri, răspunde pe `https://localhost.cts.md:18443` și pe `http://localhost.cts.md:18480`, acolo unde site-urile așteaptă MoldSign Server. Cele două nu pot rula împreună, așa că Semna poate opri elementul de login al MoldSign Server și îl mută deoparte, fără să șteargă ceva. Tot Semna îl poate restaura.",
          },
          {
            t: "steps",
            items: [
              "Instalează Semna după [ghidul de instalare](@guides/install-mac) și driverul tokenului din sursa oficială a producătorului, vezi [driverele](@drivers).",
              "Deschide Semna, alege **Site-uri** în bara de instrumente și pornește **Permite semnarea de pe site-uri**.",
              "Dacă starea arată „Necesită aprobarea dvs. în macOS”, apasă **Acordă încredere certificatului** și introdu parola Mac-ului. Certificatul este al Semna, valabil doar pentru localhost.cts.md, și nu poate garanta pentru alt site.",
              "Dacă starea arată „MoldSign Server folosește această conexiune”, apasă **Înlocuiește MoldSign Server**. Dacă Semna spune că MoldSign Server încă rulează, închide-l din pictograma lui din bara de meniu și încearcă din nou.",
              "Așteaptă starea „Activ, se așteaptă un site” și pornește **Pornește Semna la autentificare**, ca site-urile să o găsească și după o repornire.",
              "Verifică lista **Site-uri permise**. msign.gov.md este acolo de la început. Orice alt site îl adaugi cu adresa https exactă, fără metacaractere.",
              "Reîncarcă pagina site-ului și semnează. Semna deschide o fereastră cu site-ul și documentul, iar tu confirmi cu codul PIN.",
            ],
          },
          {
            t: "note",
            tone: "info",
            text: "Semnarea pe site-uri a fost testată pe msign.gov.md. Pentru mpass.gov.md, e-Factura și maib business, Semna este făcută să răspundă pe aceeași adresă locală pe care o folosesc aceste site-uri. Dacă ceva nu merge, scrie-ne pe [GitHub](https://github.com/Byteet/semna/issues).",
          },
          {
            t: "p",
            text: "Pașii detaliați pentru msign sunt în [ghidul pentru msign pe Mac](@guides/msign-mac), iar cei pentru bancă în [ghidul pentru maib business](@guides/maib-business-mac). Cum protejează Semna legătura cu site-urile găsești pe pagina de [securitate](@security).",
          },
        ],
      },
      {
        id: "revenire-la-moldsign",
        h: "Cum revii la MoldSign Server",
        blocks: [
          {
            t: "p",
            text: "Semna nu dezinstalează MoldSign. Cât timp elementul de login este mutat deoparte, MoldSign Desktop nu mai funcționează, iar în **Site-uri** vezi butonul **Restaurează MoldSign Server**.",
          },
          {
            t: "steps",
            items: [
              "Deschide Semna și alege **Site-uri** în bara de instrumente.",
              "Apasă **Restaurează MoldSign Server**. Semna își oprește semnarea pe site-uri, pune elementul de login înapoi la locul lui și pornește serviciul.",
              "Verifică pictograma MoldSign Server din bara de meniu și reîncarcă pagina site-ului.",
            ],
          },
        ],
      },
    ],
    faq: [
      {
        q: "Pot folosi MoldSign Server și Semna în același timp?",
        a: "Nu pentru site-uri. Ambele răspund pe aceeași adresă, `localhost.cts.md:18443`, și doar un program poate asculta pe ea. Semna poate opri MoldSign Server și îl poate restaura când vrei.",
      },
      {
        q: "Semna șterge MoldSign de pe Mac?",
        a: "Nu. Semna doar mută deoparte elementul de login al MoldSign Server, fără să șteargă fișiere. Butonul „Restaurează MoldSign Server” îl pune înapoi.",
      },
      {
        q: "De ce cere Semna parola Mac-ului?",
        a: "Ca browserul să aibă încredere în certificatul privat al Semna pentru localhost.cts.md. Certificatul este valabil doar pentru această adresă și nu poate garanta pentru alt site.",
      },
      {
        q: "Semna funcționează pe mpass.gov.md, e-Factura și maib business?",
        a: "Semna este făcută să răspundă pe aceeași adresă locală pe care o folosesc aceste site-uri, dar a fost testată pe msign.gov.md. Adaugă site-ul în lista de site-uri permise și spune-ne pe GitHub dacă ceva nu merge.",
      },
    ],
    howTo: true,
  },
  ru: {
    slug: "moldsign-server-ne-rabotaet",
    title: "MoldSign Server не работает на Mac? Причины и решения",
    metaTitle: "MoldSign Server не работает на Mac: причины и решения",
    description:
      "MoldSign Server не отвечает на Mac, и сайт не видит токен? Причины: Java, Rosetta, сертификат, занятый порт, драйверы. Что проверить и какая есть альтернатива.",
    lede:
      "Если MoldSign Server не запущен или браузер не может до него достучаться, сайты вроде msign.gov.md не видят токен, даже когда он вставлен. Ниже частые причины на Mac, как их проверить, и альтернатива: Semna отвечает по тому же локальному адресу.",
    sections: [
      {
        id: "chto-delaet-moldsign-server",
        h: "Что делает MoldSign Server на Mac",
        blocks: [
          {
            t: "p",
            text: "MoldSign Server это фоновая служба, которая связывает сайты с вашим токеном. Это Java-приложение, оно запускается при входе в систему и ждёт запросов по адресу `https://localhost.cts.md:18443`, который ведёт обратно на ваш же Mac.",
          },
          {
            t: "p",
            text: "Когда вы нажимаете «Подписать» на msign.gov.md, страница в браузере отправляет документ на этот адрес. Служба обращается к токену через драйвер производителя, запрашивает PIN-код и возвращает подпись сайту. Некоторые сайты, например business.maib.md, используют ещё и простой адрес `http://localhost.cts.md:18480`.",
          },
          {
            t: "p",
            text: "Поэтому «MoldSign Server не работает» означает, что разорвано одно звено этой цепочки: служба не запускается, браузер не доверяет соединению, порт занят другой программой или служба не видит токен.",
          },
        ],
      },
      {
        id: "prichiny",
        h: "Почему MoldSign Server не работает на Mac: частые причины",
        blocks: [
          {
            t: "list",
            items: [
              "**Java.** MoldSign Server это Java-приложение. Если Java-часть не запускается, например после обновления macOS или неполной установки, по локальному адресу никто не отвечает, и сайт ведёт себя так, будто MoldSign не установлен.",
              "**Apple Silicon и Rosetta.** На Mac с чипом M программы и драйверы, собранные только для процессоров Intel, работают через Rosetta или не работают вовсе. Драйвер токена без версии для Apple Silicon не может загрузить нативная программа. Apple постепенно отказывается от Rosetta в будущих версиях macOS.",
              "**Версия для macOS отстаёт от Windows.** На момент написания MoldSign для macOS имеет версию 2.4.12, а для Windows 2.4.14. Установка на macOS иногда требовала обходного решения в Терминале.",
              "**Доверие к сертификату localhost.cts.md.** Соединение с локальным адресом идёт по https, поэтому браузер должен доверять сертификату, который предъявляется на `localhost.cts.md`. Если доверия нет, сайт не получает ответа, хотя служба работает.",
              "**Порт занят.** На порту 18443, как и на 18480, может слушать только одна программа. Если порт держит другая программа, MoldSign Server не может на нём запуститься.",
              "**Служба не запускается при входе.** MoldSign Server стартует через объект входа, файл `~/Library/LaunchAgents/md.gov.stisc.MoldSign.plist`. Если файла нет или объект отключён, после перезагрузки адрес никто не слушает.",
              "**Драйверы.** Если драйвера токена нет или у него нет версии для вашего Mac, служба работает, но не видит сертификатов. Обычно тогда появляется сообщение [«Nu s-a găsit niciun certificat!»](@troubleshooting/no-certificate-found).",
            ],
          },
        ],
      },
      {
        id: "chto-proverit",
        h: "Что проверить, если MoldSign Server не отвечает",
        blocks: [
          {
            t: "p",
            text: "Проверки идут от простых к техническим. Остановитесь на первой, которая покажет проблему.",
          },
          {
            t: "steps",
            items: [
              "Вставьте токен прямо в Mac, без хаба, и убедитесь, что установлен драйвер для вашей модели. Список по моделям есть на странице [драйверов](@drivers), а проблемы с подключением разобраны в статье [токен не виден на Mac](@troubleshooting/token-not-detected-mac).",
              "Найдите значок MoldSign Server в строке меню. Если его нет, выйдите из учётной записи macOS и войдите снова или перезагрузите Mac, чтобы служба запустилась через объект входа.",
              "Откройте System Settings, General, Login Items и проверьте, что объектам MoldSign разрешено работать в фоне. Команда `ls ~/Library/LaunchAgents/md.gov.stisc.MoldSign.plist` в Терминале покажет, есть ли файл объекта входа.",
              "Посмотрите, кто слушает порт: команда `lsof -nP -iTCP:18443 -sTCP:LISTEN` в Терминале. Если вывод пустой, служба не запущена. Если есть процесс, его имя подскажет, какая программа держит порт. MoldSign Server как Java-приложение обычно отображается как java.",
              "Откройте `https://localhost.cts.md:18443` прямо в браузере. Если браузер предупреждает о сертификате, дело в доверии. Если пишет, что не может подключиться, адрес никто не слушает.",
              "Попробуйте тот же сайт в другом браузере. Если в одном работает, а в другом нет, причина в настройках браузера, а не в токене.",
              "Обновите страницу сайта и попробуйте подписать снова.",
            ],
          },
          {
            t: "note",
            tone: "info",
            text: "Если вы видите сообщение «Nu s-a găsit niciun certificat!», служба отвечает, но не видит токен. Переходите сразу к [статье об этом сообщении](@troubleshooting/no-certificate-found).",
          },
        ],
      },
      {
        id: "alternativa-semna",
        h: "Альтернатива на Mac: Semna отвечает по тому же адресу",
        blocks: [
          {
            t: "p",
            text: "Semna это нативное приложение для Mac, универсальное для Apple Silicon и Intel, без Java и без Rosetta. Когда вы включаете подпись на сайтах, она отвечает на `https://localhost.cts.md:18443` и на `http://localhost.cts.md:18480`, там, где сайты ждут MoldSign Server. Работать одновременно они не могут, поэтому Semna умеет остановить объект входа MoldSign Server и переместить его в сторону, ничего не удаляя. Вернуть его Semna тоже умеет.",
          },
          {
            t: "steps",
            items: [
              "Установите Semna по [инструкции по установке](@guides/install-mac) и драйвер токена из официального источника производителя, см. [драйверы](@drivers).",
              "Откройте Semna, выберите **Сайты** на панели инструментов и включите **Разрешить подпись с сайтов**.",
              "Если статус «Нужно ваше подтверждение в macOS», нажмите **Доверять сертификату** и введите пароль от Mac. Это сертификат Semna, он действует только для localhost.cts.md и не может подтверждать другие сайты.",
              "Если статус «MoldSign Server использует это соединение», нажмите **Заменить MoldSign Server**. Если Semna сообщает, что MoldSign Server всё ещё работает, закройте его через значок в строке меню и повторите.",
              "Дождитесь статуса «Включено, ожидание сайта» и включите **Запускать Semna при входе**, чтобы сайты находили её и после перезагрузки.",
              "Проверьте список **Разрешённые сайты**. msign.gov.md там есть с самого начала. Любой другой сайт добавляется по точному адресу https, без шаблонов.",
              "Обновите страницу сайта и подпишите. Semna откроет окно с сайтом и документом, а вы подтвердите PIN-кодом.",
            ],
          },
          {
            t: "note",
            tone: "info",
            text: "Подпись на сайтах проверена на msign.gov.md. Для mpass.gov.md, e-Factura и maib business Semna рассчитана отвечать по тому же локальному адресу, который используют эти сайты. Если что-то не работает, напишите нам на [GitHub](https://github.com/Byteet/semna/issues).",
          },
          {
            t: "p",
            text: "Подробные шаги для msign есть в [инструкции для msign на Mac](@guides/msign-mac), для банка в [инструкции для maib business](@guides/maib-business-mac). Как Semna защищает связь с сайтами, описано на странице [безопасности](@security).",
          },
        ],
      },
      {
        id: "vernut-moldsign",
        h: "Как вернуть MoldSign Server",
        blocks: [
          {
            t: "p",
            text: "Semna не удаляет MoldSign. Пока объект входа перемещён, MoldSign Desktop не работает, а в разделе **Сайты** видна кнопка **Восстановить MoldSign Server**.",
          },
          {
            t: "steps",
            items: [
              "Откройте Semna и выберите **Сайты** на панели инструментов.",
              "Нажмите **Восстановить MoldSign Server**. Semna выключит свою подпись на сайтах, вернёт объект входа на место и запустит службу.",
              "Проверьте значок MoldSign Server в строке меню и обновите страницу сайта.",
            ],
          },
        ],
      },
    ],
    faq: [
      {
        q: "Можно ли использовать MoldSign Server и Semna одновременно?",
        a: "Для сайтов нет. Обе программы отвечают по одному адресу, `localhost.cts.md:18443`, а слушать его может только одна. Semna может остановить MoldSign Server и вернуть его, когда захотите.",
      },
      {
        q: "Semna удаляет MoldSign с Mac?",
        a: "Нет. Semna только перемещает объект входа MoldSign Server, файлы не удаляются. Кнопка «Восстановить MoldSign Server» возвращает его на место.",
      },
      {
        q: "Зачем Semna просит пароль от Mac?",
        a: "Чтобы браузер доверял частному сертификату Semna для localhost.cts.md. Сертификат действует только для этого адреса и не может подтверждать другие сайты.",
      },
      {
        q: "Работает ли Semna на mpass.gov.md, e-Factura и maib business?",
        a: "Semna рассчитана отвечать по тому же локальному адресу, который используют эти сайты, но проверена на msign.gov.md. Добавьте сайт в список разрешённых и сообщите нам на GitHub, если что-то не работает.",
      },
    ],
    howTo: true,
  },
  en: {
    slug: "moldsign-server-not-working",
    title: "MoldSign Server not working on a Mac? Causes and fixes",
    metaTitle: "MoldSign Server not working on Mac: causes and fixes",
    description:
      "MoldSign Server not responding on your Mac and the site can't see your token? Causes: Java, Rosetta, certificate trust, a busy port, drivers. What to check.",
    lede:
      "When MoldSign Server isn't running or the browser can't reach it, sites such as msign.gov.md don't see your token, even when it is plugged in. Below are the usual causes on a Mac, how to check each one, and an alternative: Semna answers on the same local address.",
    sections: [
      {
        id: "what-moldsign-server-does",
        h: "What MoldSign Server does on a Mac",
        blocks: [
          {
            t: "p",
            text: "MoldSign Server is the background service that connects websites to your token. It is a Java application that starts when you log in and waits for requests on `https://localhost.cts.md:18443`, an address that leads back to your own Mac.",
          },
          {
            t: "p",
            text: "When you press Sign on msign.gov.md, the page in your browser sends the document to that address. The service talks to the token through the manufacturer's driver, asks for your PIN and returns the signature to the site. Some sites, such as business.maib.md, also use the plain address `http://localhost.cts.md:18480`.",
          },
          {
            t: "p",
            text: "So \"MoldSign Server is not working\" means one link in that chain is broken: the service doesn't start, the browser doesn't trust the connection, another program holds the port, or the service can't see the token.",
          },
        ],
      },
      {
        id: "causes",
        h: "Why MoldSign Server stops working on a Mac: common causes",
        blocks: [
          {
            t: "list",
            items: [
              "**Java.** MoldSign Server is a Java application. If the Java part fails to start, for example after a macOS update or an incomplete install, nothing answers on the local address and the site behaves as if MoldSign were not installed.",
              "**Apple Silicon and Rosetta.** On a Mac with an M chip, programs and drivers built only for Intel processors run through Rosetta or not at all. A native program cannot load a token driver that has no Apple Silicon version. Apple is phasing out Rosetta in future versions of macOS.",
              "**The macOS version lags behind Windows.** At the time of writing, MoldSign for macOS is at version 2.4.12 and the Windows version at 2.4.14. The macOS install has sometimes needed a workaround in Terminal.",
              "**Certificate trust for localhost.cts.md.** The connection to the local address uses https, so your browser must trust the certificate presented on `localhost.cts.md`. If it doesn't, the site gets no answer even though the service is running.",
              "**The port is taken.** Only one program can listen on port 18443, and the same goes for 18480. If another program holds the port, MoldSign Server can't start on it.",
              "**The service doesn't start at login.** MoldSign Server starts through a login item, the file `~/Library/LaunchAgents/md.gov.stisc.MoldSign.plist`. If the file is missing or the item was disabled, nothing listens on the address after a restart.",
              "**Drivers.** If the token driver is missing or has no version for your Mac, the service runs but sees no certificate. You then usually get the message [\"Nu s-a găsit niciun certificat!\"](@troubleshooting/no-certificate-found).",
            ],
          },
        ],
      },
      {
        id: "what-to-check",
        h: "What to check when MoldSign Server doesn't respond",
        blocks: [
          {
            t: "p",
            text: "These checks go from simple to technical. Stop at the first one that shows the problem.",
          },
          {
            t: "steps",
            items: [
              "Plug the token straight into the Mac, without a hub, and make sure the driver for your model is installed. The list by model is on the [drivers](@drivers) page, and connection problems are covered in [token not detected on a Mac](@troubleshooting/token-not-detected-mac).",
              "Look for the MoldSign Server icon in the menu bar. If it isn't there, log out of macOS and back in, or restart the Mac, so the service starts through its login item.",
              "Open System Settings, General, Login Items and check that the MoldSign items are allowed to run in the background. In Terminal, `ls ~/Library/LaunchAgents/md.gov.stisc.MoldSign.plist` shows whether the login item file exists.",
              "See what is listening on the port with `lsof -nP -iTCP:18443 -sTCP:LISTEN` in Terminal. If nothing is listed, the service isn't running. If a process is listed, its name tells you which program holds the port. MoldSign Server, being a Java application, usually shows up as java.",
              "Open `https://localhost.cts.md:18443` directly in your browser. If the browser warns about the certificate, trust is the problem. If it says it can't connect, nothing is listening on the address.",
              "Try the same site in another browser. If it works in one and not the other, the cause lies in the browser's settings, not the token.",
              "Reload the site's page and try signing again.",
            ],
          },
          {
            t: "note",
            tone: "info",
            text: "If you see \"Nu s-a găsit niciun certificat!\", the service is answering but can't see your token. Go straight to the [page about that message](@troubleshooting/no-certificate-found).",
          },
        ],
      },
      {
        id: "semna-alternative",
        h: "The alternative on a Mac: Semna answers on the same address",
        blocks: [
          {
            t: "p",
            text: "Semna is a native Mac app, universal for Apple Silicon and Intel, with no Java and no Rosetta. When you turn on website signing, it answers on `https://localhost.cts.md:18443` and `http://localhost.cts.md:18480`, where sites expect MoldSign Server. The two can't run together, so Semna can stop MoldSign Server's login item and move it aside without deleting anything. Semna can also restore it.",
          },
          {
            t: "steps",
            items: [
              "Install Semna following the [install guide](@guides/install-mac), and your token's driver from the manufacturer's official source, see [drivers](@drivers).",
              "Open Semna, choose **Websites** in the toolbar and turn on **Allow signing from websites**.",
              "If the status reads \"Needs your approval in macOS\", press **Trust certificate** and enter your Mac password. The certificate is Semna's own, valid only for localhost.cts.md, and cannot vouch for any other site.",
              "If the status reads \"MoldSign Server is using this connection\", press **Replace MoldSign Server**. If Semna says MoldSign Server is still running, quit it from its menu bar icon and try again.",
              "Wait for \"On, waiting for a website\" and turn on **Start Semna when I log in**, so sites can reach it after a restart.",
              "Check the **Allowed websites** list. msign.gov.md is there from the start. Add any other site by its exact https address, with no wildcards.",
              "Reload the site's page and sign. Semna opens a window showing the site and the document, and you confirm with your PIN.",
            ],
          },
          {
            t: "note",
            tone: "info",
            text: "Website signing was tested on msign.gov.md. For mpass.gov.md, e-Factura and maib business, Semna is designed to answer on the same local address these sites use. If something doesn't work, tell us on [GitHub](https://github.com/Byteet/semna/issues).",
          },
          {
            t: "p",
            text: "Detailed steps for msign are in the [msign on a Mac guide](@guides/msign-mac), and for the bank in the [maib business guide](@guides/maib-business-mac). How Semna protects the connection with websites is described on the [security](@security) page.",
          },
        ],
      },
      {
        id: "restore-moldsign",
        h: "How to go back to MoldSign Server",
        blocks: [
          {
            t: "p",
            text: "Semna doesn't uninstall MoldSign. While the login item is moved aside, MoldSign Desktop doesn't work, and **Websites** shows a **Restore MoldSign Server** button.",
          },
          {
            t: "steps",
            items: [
              "Open Semna and choose **Websites** in the toolbar.",
              "Press **Restore MoldSign Server**. Semna turns off its own website signing, puts the login item back where it was and starts the service.",
              "Check for the MoldSign Server icon in the menu bar and reload the site's page.",
            ],
          },
        ],
      },
    ],
    faq: [
      {
        q: "Can I run MoldSign Server and Semna at the same time?",
        a: "Not for websites. Both answer on the same address, `localhost.cts.md:18443`, and only one program can listen there. Semna can stop MoldSign Server and restore it whenever you want.",
      },
      {
        q: "Does Semna delete MoldSign from my Mac?",
        a: "No. Semna only moves MoldSign Server's login item aside and deletes no files. The Restore MoldSign Server button puts it back.",
      },
      {
        q: "Why does Semna ask for my Mac password?",
        a: "So your browser trusts Semna's private certificate for localhost.cts.md. The certificate is valid only for that address and cannot vouch for any other site.",
      },
      {
        q: "Does Semna work on mpass.gov.md, e-Factura and maib business?",
        a: "Semna is designed to answer on the same local address these sites use, and it was tested on msign.gov.md. Add the site to your allowed list and tell us on GitHub if something doesn't work.",
      },
    ],
    howTo: true,
  },
};

export default article;
