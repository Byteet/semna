import type { ArticleSet } from "../../types";

const article: ArticleSet = {
  id: "msign-unknown-error",
  updated: "2026-11-28",
  related: [
    "guides/msign-mac",
    "guides/pin-puk",
    "troubleshooting/no-certificate-found",
    "troubleshooting/moldsign-server-not-working",
    "guides/verify-signature",
  ],
  ro: {
    slug: "eroare-necunoscuta-msign",
    title: "„Eroare necunoscută” pe msign.gov.md: cauze și soluții",
    metaTitle: "Eroare necunoscută pe msign.gov.md: cauze și soluții",
    description:
      "„Eroare necunoscută” la semnarea pe msign.gov.md? Cel mai des certificatul de pe token a expirat. Cum vezi data de expirare în Semna și ce alte cauze verifici.",
    lede:
      "Când msign.gov.md afișează „Eroare necunoscută” la semnare, cauza cea mai frecventă este un certificat expirat. Verifici data în câteva secunde, iar dacă certificatul e valabil, treci prin celelalte cauze de mai jos.",
    sections: [
      {
        id: "certificat-expirat",
        h: "Eroare necunoscută pe msign.gov.md: cel mai des, certificatul expirat",
        blocks: [
          { t: "error", text: "Eroare necunoscută", source: "msign.gov.md" },
          {
            t: "p",
            text: "Certificatul de pe token, emis de STISC, are o perioadă de valabilitate. După data de expirare nu mai poate crea semnături valabile, iar msign nu spune întotdeauna asta direct. De multe ori vezi doar „Eroare necunoscută”.",
          },
          {
            t: "p",
            text: "Nu este singura cauză posibilă, dar e prima pe care o verifici, pentru că durează câteva secunde.",
          },
        ],
      },
      {
        id: "data-expirare",
        h: "Cum vezi data de expirare a certificatului în Semna",
        blocks: [
          {
            t: "steps",
            items: [
              "Conectează tokenul și deschide Semna.",
              "Apasă cipul tokenului din dreapta barei de instrumente, cel cu numele tău.",
              "Uită-te la certificat: lângă **Valabil până la** vezi data, iar alături câte zile au rămas sau **Expirat**.",
              "Dacă certificatul expiră în cel mult 60 de zile, Semna afișează mesajul „Acest certificat expiră în X zile. Contactați STISC pentru reînnoire înainte să nu mai funcționeze.”, cu butonul **Scrieți la STISC**.",
              "Dacă a expirat deja, vezi mesajul „Acest certificat a expirat și nu mai poate crea semnături valabile.”",
            ],
          },
          {
            t: "p",
            text: "Dacă pe token ai mai multe certificate, Semna le arată pe toate în lista **Certificate**, fiecare cu data lui.",
          },
        ],
      },
      {
        id: "reinnoire-stisc",
        h: "Reînnoirea certificatului se face prin STISC",
        blocks: [
          {
            t: "p",
            text: "Semna nu reînnoiește certificate. Reînnoirea, așa cum o face MoldSign, șterge cheile și certificatele de pe token înainte să le genereze pe cele noi, iar asta nu poate fi testată în siguranță. Semna te avertizează din timp și te trimite la STISC.",
          },
          {
            t: "p",
            text: "Valabilitatea juridică a semnăturii vine din certificatul calificat emis de STISC, nu din aplicația cu care semnezi. După reînnoire, semnezi la fel ca înainte, cu Semna sau cu MoldSign.",
          },
        ],
      },
      {
        id: "alte-cauze",
        h: "Alte cauze pentru „Eroare necunoscută” pe msign",
        blocks: [
          {
            t: "list",
            items: [
              "**Codul PIN este blocat.** După prea multe încercări greșite, tokenul nu mai semnează. Semna afișează „Codul PIN este blocat după prea multe încercări greșite. Folosiți PUK pentru a seta unul nou.” și butonul **Deblochează cu PUK**. Pașii sunt în [ghidul pentru PIN și PUK](@guides/pin-puk).",
              "**Ai ales alt certificat.** Dacă ai mai multe certificate, pe un token sau pe mai multe, verifică dacă ai semnat cu unul valabil și nu cu unul expirat.",
              "**Serviciul local de semnare nu rulează.** msign trimite documentul la MoldSign Server sau la Semna, pe adresa locală. Dacă niciunul nu răspunde, semnarea nu poate continua. Vezi [MoldSign Server nu funcționează](@troubleshooting/moldsign-server-not-working). În Semna, verifică în **Site-uri** că **Permite semnarea de pe site-uri** este pornit.",
              "**Site-ul nu este permis.** Semna răspunde doar site-urilor din lista **Site-uri permise**. msign.gov.md este acolo de la început, dar dacă l-ai eliminat, cererile apar în **Site-uri blocate** cu butonul **Permite**.",
              "**Tokenul nu e văzut deloc.** Atunci mesajul e de obicei altul, [„Nu s-a găsit niciun certificat!”](@troubleshooting/no-certificate-found).",
            ],
          },
        ],
      },
      {
        id: "ce-faci-mai-departe",
        h: "Ce faci dacă eroarea rămâne",
        blocks: [
          {
            t: "steps",
            items: [
              "Verifică data de expirare în Semna, pe cardul din panoul tokenului. Dacă certificatul a expirat, contactează STISC.",
              "Verifică starea codului PIN în același panou.",
              "În Semna, deschide **Site-uri** și uită-te la **Cereri recente**: vezi dacă cererea de la msign a ajuns, dacă a fost semnată și trimisă site-ului.",
              "Erorile pe care msign le arată doar pe pagina sa nu ajung la Semna. Adaugă-le de mână cu **Adaugă o eroare a site-ului**, ca să ai tot istoricul într-un loc.",
              "Dacă nu găsești cauza, copiază jurnalul cu **Copiază activitatea** și deschide o problemă pe [GitHub](https://github.com/Byteet/semna/issues). Jurnalul nu conține conținutul documentelor.",
            ],
          },
          {
            t: "p",
            text: "Pașii completi pentru semnare sunt în [ghidul pentru msign pe Mac](@guides/msign-mac). Un document semnat îl poți verifica offline cu [ghidul de verificare](@guides/verify-signature).",
          },
        ],
      },
    ],
    faq: [
      {
        q: "„Eroare necunoscută” înseamnă mereu certificat expirat?",
        a: "Nu mereu, dar cel mai des. Verifică întâi data de expirare în Semna, la Token, apoi celelalte cauze: PIN blocat, alt certificat ales, serviciul local oprit sau site nepermis.",
      },
      {
        q: "Poate Semna să-mi reînnoiască certificatul?",
        a: "Nu. Reînnoirea se face prin STISC. Semna te avertizează cu 60 de zile înainte și are butonul Scrieți la STISC.",
      },
      {
        q: "Cu cât timp înainte mă avertizează Semna că expiră certificatul?",
        a: "Când au rămas 60 de zile sau mai puțin, Semna afișează un mesaj în panoul tokenului, cu numărul de zile rămase.",
      },
      {
        q: "Am deblocat PIN-ul cu PUK. Mai trebuie să fac ceva?",
        a: "Reîncarcă pagina pe msign.gov.md și semnează din nou cu PIN-ul nou. Dacă și PUK-ul e blocat, doar STISC mai poate ajuta.",
      },
    ],
    howTo: true,
  },
  ru: {
    slug: "neizvestnaya-oshibka-msign",
    title: "«Eroare necunoscută» на msign.gov.md: причины и решения",
    metaTitle: "Неизвестная ошибка на msign.gov.md: причины и решения",
    description:
      "«Eroare necunoscută» при подписи на msign.gov.md? Чаще всего истёк сертификат на токене. Как посмотреть срок действия в Semna и какие ещё причины проверить.",
    lede:
      "Когда msign.gov.md показывает «Eroare necunoscută» при подписи, чаще всего причина в просроченном сертификате. Срок проверяется за несколько секунд, а если сертификат действителен, пройдите по остальным причинам ниже.",
    sections: [
      {
        id: "sertifikat-istek",
        h: "Неизвестная ошибка на msign.gov.md: чаще всего истёк сертификат",
        blocks: [
          { t: "error", text: "Eroare necunoscută", source: "msign.gov.md" },
          {
            t: "p",
            text: "Сообщение показывается на румынском и означает «Неизвестная ошибка».",
          },
          {
            t: "p",
            text: "Сертификат на токене, выданный STISC, действует ограниченный срок. После даты окончания он больше не создаёт действительных подписей, а msign не всегда говорит об этом прямо. Часто вы видите только «Eroare necunoscută».",
          },
          {
            t: "p",
            text: "Это не единственная возможная причина, но проверять её стоит первой, это занимает несколько секунд.",
          },
        ],
      },
      {
        id: "srok-dejstviya",
        h: "Как посмотреть срок действия сертификата в Semna",
        blocks: [
          {
            t: "steps",
            items: [
              "Вставьте токен и откройте Semna.",
              "Нажмите кнопку токена справа на панели инструментов, ту, где ваше имя.",
              "Посмотрите на сертификат: рядом с **Действителен до** указана дата, а также сколько дней осталось или **Истёк**.",
              "Если до окончания срока 60 дней или меньше, Semna показывает сообщение «Срок сертификата истекает через X дн. Обратитесь в STISC для продления.» с кнопкой **Написать в STISC**.",
              "Если срок уже истёк, вы увидите «Срок сертификата истёк, он больше не создаёт действительных подписей.»",
            ],
          },
          {
            t: "p",
            text: "Если на токене несколько сертификатов, Semna показывает их все в списке **Сертификаты**, каждый со своей датой.",
          },
        ],
      },
      {
        id: "prodlenie-stisc",
        h: "Сертификат продлевается через STISC",
        blocks: [
          {
            t: "p",
            text: "Semna не продлевает сертификаты. Продление в том виде, как его делает MoldSign, удаляет ключи и сертификаты с токена перед созданием новых, и безопасно проверить это невозможно. Semna заранее предупреждает и направляет в STISC.",
          },
          {
            t: "p",
            text: "Юридическая сила подписи определяется квалифицированным сертификатом, выданным STISC, а не программой, которой вы подписываете. После продления вы подписываете так же, как раньше, в Semna или в MoldSign.",
          },
        ],
      },
      {
        id: "drugie-prichiny",
        h: "Другие причины «Eroare necunoscută» на msign",
        blocks: [
          {
            t: "list",
            items: [
              "**PIN-код заблокирован.** После слишком многих неверных попыток токен перестаёт подписывать. Semna показывает «PIN заблокирован из-за неверных попыток. Задайте новый с помощью PUK.» и кнопку **Разблокировать PUK**. Шаги есть в [инструкции по PIN и PUK](@guides/pin-puk).",
              "**Выбран другой сертификат.** Если у вас несколько сертификатов, на одном токене или на разных, проверьте, что вы подписали действительным, а не просроченным.",
              "**Локальная служба подписи не запущена.** msign отправляет документ в MoldSign Server или в Semna по локальному адресу. Если никто не отвечает, подпись не продолжится. См. [MoldSign Server не работает](@troubleshooting/moldsign-server-not-working). В Semna проверьте в разделе **Сайты**, что **Разрешить подпись с сайтов** включено.",
              "**Сайт не разрешён.** Semna отвечает только сайтам из списка **Разрешённые сайты**. msign.gov.md там есть с самого начала, но если вы его удалили, запросы появятся в **Заблокированные сайты** с кнопкой **Разрешить**.",
              "**Токен вообще не виден.** Тогда сообщение обычно другое, [«Nu s-a găsit niciun certificat!»](@troubleshooting/no-certificate-found).",
            ],
          },
        ],
      },
      {
        id: "chto-delat-dalshe",
        h: "Что делать, если ошибка остаётся",
        blocks: [
          {
            t: "steps",
            items: [
              "Проверьте срок действия в Semna, на карточке в панели токена. Если сертификат истёк, обратитесь в STISC.",
              "Проверьте состояние PIN-кода в той же панели.",
              "В Semna откройте **Сайты** и посмотрите **Последние запросы**: дошёл ли запрос от msign, подписан ли он и отправлен ли сайту.",
              "Ошибки, которые msign показывает только на своей странице, до Semna не доходят. Добавьте их вручную через **Добавить ошибку сайта**, чтобы вся история была в одном месте.",
              "Если причину найти не удалось, скопируйте журнал кнопкой **Скопировать журнал** и создайте обращение на [GitHub](https://github.com/Byteet/semna/issues). Содержимого документов в журнале нет.",
            ],
          },
          {
            t: "p",
            text: "Все шаги подписи есть в [инструкции для msign на Mac](@guides/msign-mac). Подписанный документ можно проверить офлайн по [инструкции по проверке](@guides/verify-signature).",
          },
        ],
      },
    ],
    faq: [
      {
        q: "«Eroare necunoscută» всегда означает просроченный сертификат?",
        a: "Не всегда, но чаще всего. Сначала проверьте срок действия в Semna, в разделе «Токен», затем остальные причины: заблокированный PIN-код, выбран другой сертификат, локальная служба не запущена или сайт не разрешён.",
      },
      {
        q: "Может ли Semna продлить мой сертификат?",
        a: "Нет. Продление делает STISC. Semna предупреждает за 60 дней и показывает кнопку «Написать в STISC».",
      },
      {
        q: "За сколько времени Semna предупреждает об окончании срока сертификата?",
        a: "Когда остаётся 60 дней или меньше, Semna показывает сообщение в панели токена с числом оставшихся дней.",
      },
      {
        q: "Я разблокировал PIN-код через PUK. Что дальше?",
        a: "Обновите страницу msign.gov.md и подпишите снова новым PIN-кодом. Если заблокирован и PUK-код, помочь может только STISC.",
      },
    ],
    howTo: true,
  },
  en: {
    slug: "msign-unknown-error",
    title: "\"Eroare necunoscută\" (unknown error) on msign.gov.md",
    metaTitle: "Unknown error on msign.gov.md: causes and fixes",
    description:
      "\"Eroare necunoscută\" when signing on msign.gov.md? Most often the certificate on your token has expired. How to see its expiry date in Semna, and other causes.",
    lede:
      "When msign.gov.md shows \"Eroare necunoscută\" while you sign, the most common cause is an expired certificate. Checking the date takes seconds, and if the certificate is still valid, work through the other causes below.",
    sections: [
      {
        id: "expired-certificate",
        h: "Unknown error on msign.gov.md: most often an expired certificate",
        blocks: [
          { t: "error", text: "Eroare necunoscută", source: "msign.gov.md" },
          {
            t: "p",
            text: "The message is shown in Romanian and means \"Unknown error\".",
          },
          {
            t: "p",
            text: "The certificate on your token, issued by STISC, is valid for a limited period. After its expiry date it can no longer create valid signatures, and msign doesn't always say so directly. Often all you see is \"Eroare necunoscută\".",
          },
          {
            t: "p",
            text: "It isn't the only possible cause, but it is the first one to check, because it takes seconds.",
          },
        ],
      },
      {
        id: "expiry-date",
        h: "How to see your certificate's expiry date in Semna",
        blocks: [
          {
            t: "steps",
            items: [
              "Plug in your token and open Semna.",
              "Click the token chip on the right of the toolbar, the one with your name.",
              "Look at the certificate: next to **Valid until** you see the date, along with the days left or **Expired**.",
              "If the certificate expires within 60 days, Semna shows \"This certificate expires in X days. Contact STISC to renew it before it stops working.\", with an **Email STISC** button.",
              "If it has already expired, you see \"This certificate has expired and can no longer create valid signatures.\"",
            ],
          },
          {
            t: "p",
            text: "If your token holds several certificates, Semna lists them all under **Certificates**, each with its own date.",
          },
        ],
      },
      {
        id: "renewal-stisc",
        h: "Certificate renewal is done through STISC",
        blocks: [
          {
            t: "p",
            text: "Semna doesn't renew certificates. Renewal as MoldSign does it deletes the keys and certificates on the token before generating new ones, and that can't be tested safely. Semna warns you in good time and points you to STISC.",
          },
          {
            t: "p",
            text: "A signature's legal validity comes from the qualified certificate issued by STISC, not from the app you sign with. After renewal you sign as before, with Semna or with MoldSign.",
          },
        ],
      },
      {
        id: "other-causes",
        h: "Other causes of \"Eroare necunoscută\" on msign",
        blocks: [
          {
            t: "list",
            items: [
              "**The PIN is locked.** After too many wrong attempts the token stops signing. Semna shows \"The PIN is locked after too many wrong attempts. Use your PUK to set a new one.\" and an **Unblock with PUK** button. The steps are in the [PIN and PUK guide](@guides/pin-puk).",
              "**A different certificate was chosen.** If you have several certificates, on one token or on several, check that you signed with a valid one and not an expired one.",
              "**The local signing service isn't running.** msign sends the document to MoldSign Server or to Semna on the local address. If neither answers, signing can't continue. See [MoldSign Server not working](@troubleshooting/moldsign-server-not-working). In Semna, check under **Websites** that **Allow signing from websites** is on.",
              "**The site isn't allowed.** Semna only answers sites on its **Allowed websites** list. msign.gov.md is there from the start, but if you removed it, its requests appear under **Blocked websites** with an **Allow** button.",
              "**The token isn't seen at all.** The message is then usually a different one, [\"Nu s-a găsit niciun certificat!\"](@troubleshooting/no-certificate-found).",
            ],
          },
        ],
      },
      {
        id: "next-steps",
        h: "What to do if the error stays",
        blocks: [
          {
            t: "steps",
            items: [
              "Check the expiry date in Semna, on the card in the token panel. If the certificate has expired, contact STISC.",
              "Check the PIN state in the same panel.",
              "In Semna, open **Websites** and look at **Recent requests**: whether the request from msign arrived, was signed and was sent to the site.",
              "Errors msign shows only on its own page never reach Semna. Add them by hand with **Add website error**, so the whole history is in one place.",
              "If you can't find the cause, copy the log with **Copy activity** and open an issue on [GitHub](https://github.com/Byteet/semna/issues). The log holds no document contents.",
            ],
          },
          {
            t: "p",
            text: "The full signing steps are in the [msign on a Mac guide](@guides/msign-mac). You can check a signed document offline with the [verification guide](@guides/verify-signature).",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Does \"Eroare necunoscută\" always mean an expired certificate?",
        a: "Not always, but most often. Check the expiry date in Semna under Token first, then the other causes: a locked PIN, a different certificate chosen, the local service not running, or the site not allowed.",
      },
      {
        q: "Can Semna renew my certificate?",
        a: "No. Renewal is done through STISC. Semna warns you 60 days ahead and has an Email STISC button.",
      },
      {
        q: "How far ahead does Semna warn that my certificate is expiring?",
        a: "When 60 days or fewer are left, Semna shows a message in the token panel with the number of days remaining.",
      },
      {
        q: "I unblocked my PIN with the PUK. What next?",
        a: "Reload the page on msign.gov.md and sign again with your new PIN. If the PUK is locked too, only STISC can help.",
      },
    ],
    howTo: true,
  },
};

export default article;
