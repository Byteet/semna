import type { ArticleSet } from "../../types";

const article: ArticleSet = {
  id: "pin-puk",
  updated: "2026-11-28",
  related: [
    "guides/install-mac",
    "troubleshooting/token-not-detected-mac",
    "troubleshooting/no-certificate-found",
    "guides/msign-mac",
  ],
  ro: {
    slug: "schimbare-pin-deblocare-puk",
    title: "Schimbare PIN și deblocare cu PUK pentru tokenul MoldSign pe Mac",
    metaTitle: "Schimbare cod PIN și deblocare token cu PUK pe Mac",
    description:
      "Cum schimbi PIN-ul tokenului MoldSign pe Mac, ce înseamnă avertismentele despre încercări, cum deblochezi PIN-ul cu PUK și ce faci când certificatul expiră.",
    lede:
      "Codul PIN îl schimbi în Semna, în panoul tokenului (cipul cu numele tău din bara de instrumente), cu **Schimbă PIN**. Dacă PIN-ul s-a blocat după prea multe încercări greșite, îl deblochezi cu **Deblochează cu PUK**. Dacă și PUK-ul este blocat, doar STISC mai poate ajuta.",
    howTo: true,
    sections: [
      {
        id: "pin-si-puk",
        h: "PIN și PUK pe tokenul MoldSign: ce sunt",
        blocks: [
          {
            t: "p",
            text: "PIN-ul protejează cheia de semnare de pe token, iar PUK-ul servește la deblocarea PIN-ului.",
          },
          {
            t: "list",
            items: [
              "**Codul PIN** îl introduci la fiecare semnare. PIN-ul ajunge doar la token. Semna îl salvează doar dacă alegi asta, și atunci doar în Keychain-ul Mac-ului.",
              "**Codul PUK** îl folosești doar când PIN-ul s-a blocat, ca să setezi unul nou. Este singura cale de a debloca un PIN blocat, așa că păstrează-l în siguranță.",
              "Ambele sunt verificate de token, nu de Semna. Tokenul numără încercările greșite și se blochează singur după prea multe.",
            ],
          },
          {
            t: "p",
            text: "Starea PIN-ului o vezi în panoul tokenului, la **Detaliile dispozitivului**, pe rândul **PIN**: **Funcțional**, **Încercări greșite înregistrate**, **O singură încercare rămasă** sau **Blocat**.",
          },
        ],
      },
      {
        id: "schimbare-pin",
        h: "Cum schimbi codul PIN al tokenului pe Mac",
        blocks: [
          { t: "shot", state: "14-token-panel", alt: "Panoul tokenului, deschis din bara de instrumente: cardul tokenului cu titularul și valabilitatea, apoi Schimbă PIN, Deblochează cu PUK, Schimbă PUK și starea PIN-ului salvat." },
          {
            t: "p",
            text: "Schimbarea PIN-ului durează un minut și ai nevoie doar de PIN-ul curent.",
          },
          {
            t: "steps",
            items: [
              "Conectează tokenul și apasă cipul tokenului din dreapta barei de instrumente Semna.",
              "Apasă **Schimbă PIN**.",
              "Completează **PIN curent**, apoi **PIN nou** și **Confirmați PIN-ul nou**.",
              "Respectă regula afișată: „Folosiți minimum 8 cifre, doar numere.”",
              "Apasă **Continuă**. La succes apare „PIN schimbat.”",
            ],
          },
          {
            t: "p",
            text: "Dacă tokenul raportează o lungime minimă și maximă, Semna îți arată limitele înainte de trimitere. Decizia finală o ia tokenul. Dacă refuză PIN-ul nou, vezi acest mesaj:",
          },
          {
            t: "error",
            text: "Tokenul a refuzat acest PIN nou. Folosiți minimum 8 cifre, doar numere.",
            source: "Semna",
          },
          {
            t: "p",
            text: "Tot în panoul tokenului ai și **Schimbă PUK**, care funcționează la fel, cu PUK-ul curent în loc de PIN.",
          },
        ],
      },
      {
        id: "incercari-ramase",
        h: "Avertismente: au mai rămas puține încercări",
        blocks: [
          {
            t: "p",
            text: "Când tokenul raportează încercări greșite, Semna te avertizează înainte ca PIN-ul să se blocheze.",
          },
          {
            t: "p",
            text: "După câteva PIN-uri greșite, fereastra PIN arată:",
          },
          {
            t: "error",
            text: "Atenție: au mai rămas puține încercări până la blocarea PIN-ului.",
            source: "Semna",
          },
          {
            t: "p",
            text: "Iar înainte de ultima încercare:",
          },
          {
            t: "error",
            text: "Ultima încercare. Încă un PIN greșit blochează tokenul.",
            source: "Semna",
          },
          {
            t: "p",
            text: "În acest moment oprește-te. Caută PIN-ul notat, verifică dacă tastatura nu e pe altă limbă și dacă Caps Lock nu e activ. Dacă nu ești sigur de PIN, nu încerca la întâmplare: e mai simplu să deblochezi cu PUK decât să ajungi la PUK blocat.",
          },
        ],
      },
      {
        id: "pin-salvat",
        h: "PIN salvat cu Touch ID (opțional)",
        blocks: [
          {
            t: "p",
            text: "Implicit Semna nu ține minte PIN-ul. Dacă semnezi des, poți alege să-l salvezi pentru un token, iar data viitoare îl folosești cu Touch ID.",
          },
          {
            t: "steps",
            items: [
              "Când semnezi, în fereastra **Introduceți codul PIN**, bifează **Ține minte PIN-ul pentru acest token**.",
              "Introdu PIN-ul. Dacă tokenul îl acceptă, Semna îl păstrează în Keychain-ul acestui Mac.",
              "Data viitoare fereastra arată „Pentru acest token există un PIN salvat. Folosiți-l cu Touch ID sau introduceți PIN-ul.” Apasă **Folosește PIN-ul salvat** și confirmă cu Touch ID sau cu parola de login.",
            ],
          },
          {
            t: "list",
            items: [
              "PIN-ul salvat rămâne doar în Keychain-ul acestui Mac și nu este trimis nicăieri.",
              "Dacă tokenul nu acceptă PIN-ul salvat, Semna îl șterge imediat și nu îl încearcă a doua oară, ca să nu consume încercările tokenului.",
              "În panoul tokenului, la **PIN și PUK**, vezi dacă pentru certificat este salvat un PIN. Le ștergi oricând din setări, fila **PIN**, la **PIN-uri salvate**.",
            ],
          },
        ],
      },
      {
        id: "deblocare-puk",
        h: "PIN blocat: cum deblochezi tokenul cu PUK",
        blocks: [
          {
            t: "p",
            text: "Un PIN blocat se deblochează cu PUK-ul, setând în același timp un PIN nou.",
          },
          {
            t: "p",
            text: "Când PIN-ul este blocat, panoul tokenului arată:",
          },
          {
            t: "error",
            text: "Codul PIN este blocat după prea multe încercări greșite. Folosiți PUK pentru a seta unul nou.",
            source: "Semna",
          },
          {
            t: "steps",
            items: [
              "În panoul tokenului, apasă **Deblochează cu PUK**.",
              "Introdu codul în câmpul **PUK**.",
              "Completează **PIN nou** și **Confirmați PIN-ul nou**, cu minimum 8 cifre, doar numere.",
              "Apasă **Continuă**. La succes apare „PIN deblocat.”, iar de acum semnezi cu PIN-ul nou.",
            ],
          },
          {
            t: "note",
            tone: "caution",
            text: "Și PUK-ul are un număr limitat de încercări. Prea multe încercări greșite blochează definitiv tokenul. Dacă nu ai PUK-ul, nu îl ghici.",
          },
        ],
      },
      {
        id: "puk-blocat",
        h: "PUK blocat: doar STISC mai poate ajuta",
        blocks: [
          {
            t: "p",
            text: "Când și PUK-ul este blocat, tokenul nu mai poate fi deblocat din Semna și trebuie să contactezi STISC.",
          },
          {
            t: "error",
            text: "Și PUK este blocat. Acum doar STISC poate ajuta cu acest token.",
            source: "Semna",
          },
          {
            t: "p",
            text: "Semna nu are, intenționat, operații de resetare sau inițializare a cardului și nici de ștergere a certificatelor, pentru că acestea pot distruge ce se află pe token. Pentru un token cu PUK blocat, contactează STISC.",
          },
        ],
      },
      {
        id: "expirare-certificat",
        h: "Certificatul expiră: avertismente și reînnoire prin STISC",
        blocks: [
          {
            t: "p",
            text: "Semna te anunță cu 60 de zile înainte de expirarea certificatului, iar reînnoirea se face prin STISC.",
          },
          {
            t: "list",
            items: [
              "Pe cardul din panoul tokenului, data **Valabil până la** și numărul de zile rămase sunt vizibile mereu.",
              "Cu 60 de zile sau mai puțin înainte, apare avertismentul „Acest certificat expiră în … zile. Contactați STISC pentru reînnoire înainte să nu mai funcționeze.”, cu butonul **Scrieți la STISC**, care deschide un e-mail către pki@stisc.gov.md.",
              "După expirare, Semna arată că certificatul nu mai poate crea semnături valabile.",
            ],
          },
          {
            t: "p",
            text: "Semna nu reînnoiește certificatul. Procedura de reînnoire din MoldSign șterge cheile și certificatele de pe token înainte să le genereze pe cele noi, iar asta nu poate fi testat în siguranță. Pe msign.gov.md, mesajul „Eroare necunoscută” vine de cele mai multe ori de la un certificat expirat. Vezi și [ghidul MSign pe Mac](@guides/msign-mac).",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Câte cifre trebuie să aibă PIN-ul nou?",
        a: "Minimum 8 cifre, doar numere. Dacă tokenul raportează limite proprii, Semna ți le arată înainte de trimitere.",
      },
      {
        q: "Câte încercări greșite am până se blochează PIN-ul?",
        a: "Numărul îl stabilește tokenul. Semna te avertizează când au mai rămas puține încercări și înainte de ultima.",
      },
      {
        q: "Am uitat PUK-ul. Ce fac?",
        a: "Nu îl ghici, pentru că prea multe încercări greșite blochează definitiv tokenul. Contactează STISC.",
      },
      {
        q: "Semna salvează PIN-ul?",
        a: "Implicit, nu. În fereastra PIN poți bifa Ține minte PIN-ul pentru acest token: PIN-ul rămâne doar în Keychain-ul acestui Mac, se deschide cu Touch ID sau cu parola de login și nu este trimis nicăieri. Dacă tokenul îl respinge, Semna îl șterge imediat.",
      },
      {
        q: "Pot reînnoi certificatul din Semna?",
        a: "Nu. Reînnoirea se face prin STISC. Semna te avertizează cu 60 de zile înainte și are butonul Scrieți la STISC.",
      },
    ],
  },
  ru: {
    slug: "smena-pin-razblokirovka-puk",
    title: "Смена PIN-кода и разблокировка PUK-кодом токена MoldSign на Mac",
    metaTitle: "Смена PIN-кода и разблокировка токена PUK на Mac",
    description:
      "Как сменить PIN-код токена MoldSign на Mac, что значат предупреждения о попытках, как разблокировать PIN-код через PUK и что делать, когда истекает сертификат.",
    lede:
      "PIN-код меняется в Semna в панели токена (кнопка с вашим именем на панели инструментов) кнопкой **Сменить PIN**. Если PIN заблокирован после неверных попыток, его разблокируют кнопкой **Разблокировать PUK**. Если заблокирован и PUK-код, помочь может только STISC.",
    howTo: true,
    sections: [
      {
        id: "pin-i-puk",
        h: "PIN-код и PUK-код токена MoldSign: что это",
        blocks: [
          {
            t: "p",
            text: "PIN-код защищает ключ подписи на токене, а PUK-код нужен для разблокировки PIN-кода.",
          },
          {
            t: "list",
            items: [
              "**PIN-код** вводится при каждой подписи. PIN передаётся только токену. Semna сохраняет его, только если вы так решите, и тогда только в Связке ключей Mac.",
              "**PUK-код** нужен только тогда, когда PIN заблокирован, чтобы задать новый. Это единственный способ разблокировать PIN, поэтому храните его в надёжном месте.",
              "Оба кода проверяет токен, а не Semna. Токен сам считает неверные попытки и блокируется, если их слишком много.",
            ],
          },
          {
            t: "p",
            text: "Состояние PIN-кода видно в панели токена, в разделе **Сведения о токене**, в строке **PIN-код**: **Работает**, **Были неверные попытки**, **Осталась одна попытка** или **Заблокирован**.",
          },
        ],
      },
      {
        id: "smena-pin",
        h: "Как сменить PIN-код токена на Mac",
        blocks: [
          { t: "shot", state: "14-token-panel", alt: "Панель токена, открытая из панели инструментов: карточка токена с владельцем и сроком действия, затем смена PIN, разблокировка PUK, смена PUK и состояние сохранённого PIN." },
          {
            t: "p",
            text: "Смена PIN-кода занимает минуту, нужен только текущий PIN.",
          },
          {
            t: "steps",
            items: [
              "Подключите токен и нажмите кнопку токена справа на панели инструментов Semna.",
              "Нажмите **Сменить PIN**.",
              "Заполните **Текущий PIN**, затем **Новый PIN** и **Подтвердите новый PIN**.",
              "Соблюдайте правило на экране: Используйте не менее 8 цифр, только числа.",
              "Нажмите **Продолжить**. При успехе появится сообщение PIN изменён.",
            ],
          },
          {
            t: "p",
            text: "Если токен сообщает минимальную и максимальную длину, Semna покажет эти пределы до отправки. Окончательное решение принимает токен. Если он отклонит новый PIN, вы увидите сообщение:",
          },
          {
            t: "error",
            text: "Токен отклонил этот новый PIN. Используйте не менее 8 цифр, только числа.",
            source: "Semna",
          },
          {
            t: "p",
            text: "В панели токена есть и кнопка **Сменить PUK**, она работает так же, только вместо PIN-кода вводится текущий PUK-код.",
          },
        ],
      },
      {
        id: "ostalos-malo-popytok",
        h: "Предупреждения: осталось мало попыток",
        blocks: [
          {
            t: "p",
            text: "Когда токен сообщает о неверных попытках, Semna предупреждает вас до того, как PIN заблокируется.",
          },
          {
            t: "p",
            text: "После нескольких неверных PIN окно ввода показывает:",
          },
          {
            t: "error",
            text: "Осторожно: осталось мало попыток до блокировки PIN.",
            source: "Semna",
          },
          {
            t: "p",
            text: "А перед последней попыткой:",
          },
          {
            t: "error",
            text: "Последняя попытка. Ещё один неверный PIN заблокирует токен.",
            source: "Semna",
          },
          {
            t: "p",
            text: "На этом этапе остановитесь. Найдите записанный PIN-код, проверьте раскладку клавиатуры и Caps Lock. Если вы не уверены в PIN-коде, не вводите наугад: разблокировать PIN через PUK проще, чем потом иметь дело с заблокированным PUK.",
          },
        ],
      },
      {
        id: "sohranennyj-pin",
        h: "Сохранённый PIN с Touch ID (по желанию)",
        blocks: [
          {
            t: "p",
            text: "По умолчанию Semna не запоминает PIN. Если вы подписываете часто, можно сохранить его для токена и в следующий раз использовать Touch ID.",
          },
          {
            t: "steps",
            items: [
              "При подписи в окне **Введите PIN** отметьте **Запомнить PIN для этого токена**.",
              "Введите PIN. Если токен его примет, Semna сохранит его в Связке ключей этого Mac.",
              "В следующий раз окно покажет «Для этого токена сохранён PIN. Используйте его через Touch ID или введите PIN.» Нажмите **Использовать сохранённый PIN** и подтвердите Touch ID или паролем входа.",
            ],
          },
          {
            t: "list",
            items: [
              "Сохранённый PIN хранится только в Связке ключей этого Mac и никуда не передаётся.",
              "Если токен не примет сохранённый PIN, Semna сразу его удалит и не попробует второй раз, чтобы не расходовать попытки токена.",
              "В панели токена, в разделе **PIN и PUK**, видно, сохранён ли PIN для сертификата. Удалить сохранённые PIN можно в любой момент в настройках, вкладка **PIN**, раздел **Сохранённые PIN**.",
            ],
          },
        ],
      },
      {
        id: "razblokirovka-puk",
        h: "PIN заблокирован: как разблокировать токен PUK-кодом",
        blocks: [
          {
            t: "p",
            text: "Заблокированный PIN разблокируется PUK-кодом, и при этом сразу задаётся новый PIN.",
          },
          {
            t: "p",
            text: "Когда PIN заблокирован, панель токена показывает:",
          },
          {
            t: "error",
            text: "PIN заблокирован из-за неверных попыток. Задайте новый с помощью PUK.",
            source: "Semna",
          },
          {
            t: "steps",
            items: [
              "В панели токена нажмите **Разблокировать PUK**.",
              "Введите код в поле **PUK**.",
              "Заполните **Новый PIN** и **Подтвердите новый PIN**: не менее 8 цифр, только числа.",
              "Нажмите **Продолжить**. При успехе появится сообщение PIN разблокирован, и дальше вы подписываете новым PIN-кодом.",
            ],
          },
          {
            t: "note",
            tone: "caution",
            text: "У PUK-кода тоже ограниченное число попыток. Слишком много неверных попыток блокируют токен навсегда. Если PUK-кода у вас нет, не пытайтесь его угадать.",
          },
        ],
      },
      {
        id: "puk-zablokirovan",
        h: "PUK заблокирован: помочь может только STISC",
        blocks: [
          {
            t: "p",
            text: "Если заблокирован и PUK-код, разблокировать токен в Semna уже нельзя, и нужно обратиться в STISC.",
          },
          {
            t: "error",
            text: "PUK тоже заблокирован. Теперь помочь может только STISC.",
            source: "Semna",
          },
          {
            t: "p",
            text: "В Semna намеренно нет операций сброса или инициализации карты и удаления сертификатов, потому что они могут уничтожить то, что хранится на токене. С токеном, у которого заблокирован PUK, обращайтесь в STISC.",
          },
        ],
      },
      {
        id: "istechenie-sertifikata",
        h: "Срок сертификата истекает: предупреждения и продление через STISC",
        blocks: [
          {
            t: "p",
            text: "Semna предупреждает за 60 дней до истечения сертификата, а продление выполняется через STISC.",
          },
          {
            t: "list",
            items: [
              "На карточке в панели токена всегда видны дата **Действителен до** и число оставшихся дней.",
              "За 60 дней и меньше появляется предупреждение о том, что срок сертификата истекает и нужно обратиться в STISC для продления, с кнопкой **Написать в STISC**, которая открывает письмо на адрес pki@stisc.gov.md.",
              "После истечения Semna показывает, что сертификат больше не создаёт действительных подписей.",
            ],
          },
          {
            t: "p",
            text: "Semna не продлевает сертификат. Процедура продления в MoldSign удаляет ключи и сертификаты с токена перед созданием новых, а это невозможно безопасно протестировать. На msign.gov.md сообщение Eroare necunoscută чаще всего связано с истёкшим сертификатом. Смотрите также [руководство по MSign на Mac](@guides/msign-mac).",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Сколько цифр должно быть в новом PIN-коде?",
        a: "Не менее 8 цифр, только числа. Если токен сообщает собственные пределы, Semna покажет их до отправки.",
      },
      {
        q: "Сколько неверных попыток до блокировки PIN?",
        a: "Это число задаёт токен. Semna предупреждает, когда попыток осталось мало, и перед последней.",
      },
      {
        q: "Я забыл PUK-код. Что делать?",
        a: "Не пытайтесь его угадать, потому что слишком много неверных попыток блокируют токен навсегда. Обратитесь в STISC.",
      },
      {
        q: "Сохраняет ли Semna PIN-код?",
        a: "По умолчанию нет. В окне ввода PIN можно отметить «Запомнить PIN для этого токена»: PIN хранится только в Связке ключей этого Mac, открывается по Touch ID или паролю входа и никуда не передаётся. Если токен его отклонит, Semna сразу его удалит.",
      },
      {
        q: "Можно ли продлить сертификат в Semna?",
        a: "Нет. Продление выполняется через STISC. Semna предупреждает за 60 дней и предлагает кнопку Написать в STISC.",
      },
    ],
  },
  en: {
    slug: "change-pin-unblock-puk",
    title: "Change the PIN and unblock with the PUK for a MoldSign token on a Mac",
    metaTitle: "Change your token PIN and unblock it with the PUK on Mac",
    description:
      "How to change your MoldSign token PIN on a Mac, what attempt warnings mean, how to unblock the PIN with the PUK and what to do when the certificate expires.",
    lede:
      "You change the PIN in Semna in the token panel (the chip with your name in the toolbar) with **Change PIN**. If the PIN locked after too many wrong attempts, you unblock it with **Unblock with PUK**. If the PUK is locked too, only STISC can help.",
    howTo: true,
    sections: [
      {
        id: "pin-and-puk",
        h: "PIN and PUK on a MoldSign token: what they are",
        blocks: [
          {
            t: "p",
            text: "The PIN protects the signing key on the token, and the PUK is used to unblock the PIN.",
          },
          {
            t: "list",
            items: [
              "**The PIN** is entered every time you sign. Your PIN goes only to the token. Semna keeps it only if you choose to, and then only in your Mac's Keychain.",
              "**The PUK** is only used when the PIN is locked, to set a new one. It is the only way to unblock a locked PIN, so keep it safe.",
              "Both are checked by the token, not by Semna. The token counts wrong attempts and locks itself after too many.",
            ],
          },
          {
            t: "p",
            text: "You can see the PIN status in the token panel, under **Token details**, on the **PIN** row: **Working**, **Wrong attempts recorded**, **One attempt left** or **Locked**.",
          },
        ],
      },
      {
        id: "change-pin",
        h: "How to change your token PIN on a Mac",
        blocks: [
          { t: "shot", state: "14-token-panel", alt: "The token panel, opened from the toolbar: the token card with the holder and validity, then Change PIN, Unblock with PUK, Change PUK and the saved PIN status." },
          {
            t: "p",
            text: "Changing the PIN takes a minute and you only need the current PIN.",
          },
          {
            t: "steps",
            items: [
              "Plug in your token and click the token chip on the right of Semna's toolbar.",
              "Click **Change PIN**.",
              "Fill in **Current PIN**, then **New PIN** and **Confirm new PIN**.",
              "Follow the rule shown: Use at least 8 digits, numbers only.",
              "Click **Continue**. On success you see PIN changed.",
            ],
          },
          {
            t: "p",
            text: "If the token reports a minimum and maximum length, Semna shows the limits before sending. The token makes the final decision. If it refuses the new PIN, you see this message:",
          },
          {
            t: "error",
            text: "The token refused this new PIN. Use at least 8 digits, numbers only.",
            source: "Semna",
          },
          {
            t: "p",
            text: "The token panel also has **Change PUK**, which works the same way with the current PUK instead of the PIN.",
          },
        ],
      },
      {
        id: "attempts-left",
        h: "Warnings: only a few attempts left",
        blocks: [
          {
            t: "p",
            text: "When the token reports wrong attempts, Semna warns you before the PIN locks.",
          },
          {
            t: "p",
            text: "After a few wrong PINs, the PIN window shows:",
          },
          {
            t: "error",
            text: "Careful: only a few attempts remain before this PIN locks.",
            source: "Semna",
          },
          {
            t: "p",
            text: "And before the last attempt:",
          },
          {
            t: "error",
            text: "Last attempt. One more wrong PIN locks this token.",
            source: "Semna",
          },
          {
            t: "p",
            text: "At this point, stop. Find the PIN you wrote down, check the keyboard layout and Caps Lock. If you are not sure of the PIN, do not guess: unblocking with the PUK is easier than ending up with a locked PUK.",
          },
        ],
      },
      {
        id: "saved-pin",
        h: "Saved PIN with Touch ID (optional)",
        blocks: [
          {
            t: "p",
            text: "By default Semna does not remember your PIN. If you sign often, you can choose to save it for a token and use Touch ID next time.",
          },
          {
            t: "steps",
            items: [
              "When you sign, tick **Remember PIN for this token** in the **Enter your PIN** window.",
              "Enter the PIN. If the token accepts it, Semna keeps it in this Mac's Keychain.",
              "Next time the window says \"A PIN is saved for this token. Use it with Touch ID, or type the PIN.\" Click **Use saved PIN** and confirm with Touch ID or your login password.",
            ],
          },
          {
            t: "list",
            items: [
              "The saved PIN stays only in this Mac's Keychain and is never sent anywhere.",
              "If the token rejects the saved PIN, Semna deletes it at once and never tries it twice, so it cannot use up the token's attempts.",
              "The token panel shows under **PIN and PUK** whether a PIN is saved for the certificate. Delete saved PINs at any time in Settings, **PIN** tab, under **Saved PINs**.",
            ],
          },
        ],
      },
      {
        id: "unblock-puk",
        h: "PIN locked: how to unblock the token with the PUK",
        blocks: [
          {
            t: "p",
            text: "A locked PIN is unblocked with the PUK, and you set a new PIN at the same time.",
          },
          {
            t: "p",
            text: "When the PIN is locked, the token panel shows:",
          },
          {
            t: "error",
            text: "The PIN is locked after too many wrong attempts. Use your PUK to set a new one.",
            source: "Semna",
          },
          {
            t: "steps",
            items: [
              "In the token panel, click **Unblock with PUK**.",
              "Enter the code in the **PUK** field.",
              "Fill in **New PIN** and **Confirm new PIN**, with at least 8 digits, numbers only.",
              "Click **Continue**. On success you see PIN unblocked, and from now on you sign with the new PIN.",
            ],
          },
          {
            t: "note",
            tone: "caution",
            text: "The PUK has a limited number of attempts too. Too many wrong attempts lock the token for good. If you do not have the PUK, do not guess it.",
          },
        ],
      },
      {
        id: "puk-locked",
        h: "PUK locked: only STISC can help",
        blocks: [
          {
            t: "p",
            text: "When the PUK is locked too, the token can no longer be unblocked in Semna and you need to contact STISC.",
          },
          {
            t: "error",
            text: "The PUK is locked too. Only STISC can help with this token now.",
            source: "Semna",
          },
          {
            t: "p",
            text: "Semna deliberately has no card reset, card initialization or certificate deletion, because these can destroy what is on a token. For a token with a locked PUK, contact STISC.",
          },
        ],
      },
      {
        id: "certificate-expiry",
        h: "Certificate expiring: warnings and renewal through STISC",
        blocks: [
          {
            t: "p",
            text: "Semna warns you 60 days before the certificate expires, and renewal goes through STISC.",
          },
          {
            t: "list",
            items: [
              "On the card in the token panel, the **Valid until** date and the days left are always visible.",
              "From 60 days before expiry, you see the warning This certificate expires in … days. Contact STISC to renew it before it stops working, with an **Email STISC** button that opens an email to pki@stisc.gov.md.",
              "After expiry, Semna shows that the certificate can no longer create valid signatures.",
            ],
          },
          {
            t: "p",
            text: "Semna does not renew certificates. MoldSign's renewal deletes keys and certificates from the token before generating new ones, and that cannot be tested safely. On msign.gov.md, the message Eroare necunoscută most often comes from an expired certificate. See also the [MSign on Mac guide](@guides/msign-mac).",
          },
        ],
      },
    ],
    faq: [
      {
        q: "How many digits does the new PIN need?",
        a: "At least 8 digits, numbers only. If the token reports its own limits, Semna shows them before sending.",
      },
      {
        q: "How many wrong attempts before the PIN locks?",
        a: "The token sets that number. Semna warns you when only a few attempts remain and before the last one.",
      },
      {
        q: "I forgot my PUK. What should I do?",
        a: "Do not guess it, because too many wrong attempts lock the token for good. Contact STISC.",
      },
      {
        q: "Does Semna store my PIN?",
        a: "Not by default. In the PIN window you can tick Remember PIN for this token: the PIN then stays only in this Mac's Keychain, opens with Touch ID or your login password, and is never sent anywhere. If the token rejects it, Semna deletes it at once.",
      },
      {
        q: "Can I renew my certificate in Semna?",
        a: "No. Renewal goes through STISC. Semna warns you 60 days ahead and offers an Email STISC button.",
      },
    ],
  },
};

export default article;
