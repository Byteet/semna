import type { ArticleSet } from "../types";

/**
 * What a qualified electronic signature is and the legal basis in Moldova. Claims kept general: Law No. 124/2022
 * (adopted 19 May 2022, in force 10 December 2022, replaced Law No. 91/2014) gives a qualified electronic signature
 * the same legal effect as a handwritten one. No article numbers, no legal advice.
 */
const page: ArticleSet = {
  id: "signature",
  updated: "2026-11-29",
  related: ["guides/sign-pdf-mac", "guides/verify-signature", "guides/xades-file", "guides/p7s-file", "faq"],
  ro: {
    slug: "semnatura-electronica-calificata",
    title: "Semnătura electronică calificată, pe înțeles",
    metaTitle: "Semnătura electronică calificată în Moldova, pe scurt",
    description:
      "Ce este semnătura electronică calificată, rolul tokenului și al certificatului STISC, ce prevede Legea nr. 124/2022 și unde se oprește rolul aplicației.",
    lede:
      "Potrivit legii, semnătura electronică calificată are același efect juridic ca semnătura de mână. Puterea ei vine din certificatul calificat de pe tokenul tău, nu din aplicația cu care semnezi.",
    sections: [
      {
        id: "ce-este",
        h: "Ce este o semnătură calificată",
        blocks: [
          { t: "p", text: "O semnătură electronică leagă un document de persoana care l-a semnat și arată dacă documentul s-a schimbat după semnare. Semnătura **calificată** este cel mai înalt nivel: o semnătură avansată, creată cu un dispozitiv calificat de creare a semnăturii și bazată pe un certificat calificat, emis de un prestator de servicii de încredere calificat." },
          { t: "p", text: "Pentru tokenurile folosite cu MoldSign, dispozitivul este tokenul USB, iar certificatul calificat este emis de STISC și stă pe token, lângă cheia privată." },
        ],
      },
      {
        id: "legea",
        h: "Ce prevede legea",
        blocks: [
          { t: "p", text: "În Republica Moldova, semnătura electronică și serviciile de încredere sunt reglementate de **Legea nr. 124/2022 privind identificarea electronică și serviciile de încredere**, adoptată la 19 mai 2022 și în vigoare din 10 decembrie 2022. Ea a înlocuit Legea nr. 91/2014 privind semnătura electronică și documentul electronic." },
          { t: "p", text: "Legea dă semnăturii electronice calificate același efect juridic ca semnăturii olografe. Pentru detalii și cazuri speciale, citește textul oficial al legii sau întreabă un jurist. Semna nu oferă consultanță juridică." },
        ],
      },
      {
        id: "piesele",
        h: "Cine face ce",
        blocks: [
          {
            t: "list",
            items: [
              "**Tokenul** păstrează cheia privată. Cheia nu iese niciodată de pe token, iar tokenul semnează doar după ce introduci PIN-ul.",
              "**Certificatul calificat**, emis de STISC, spune cui aparține cheia și până când este valabil.",
              "**Marca temporală** dovedește când ai semnat, chiar și după ce certificatul expiră.",
              "**Aplicația**, aici Semna, pregătește documentul, îi cere tokenului semnătura și o salvează în formatul standard. Semna nu emite certificate și nu este prestator de servicii de încredere.",
            ],
          },
        ],
      },
      {
        id: "formate",
        h: "PAdES, XAdES și CAdES",
        blocks: [
          {
            t: "list",
            items: [
              "**PAdES** este semnătura din interiorul unui PDF. Documentul se deschide în orice cititor de PDF, cu semnătura în el. Vezi [semnarea PDF](@guides/sign-pdf-mac).",
              "**XAdES** este o semnătură XML, separată de fișier sau care îl include, salvată ca `.xades`. Vezi [fișierul .xades](@guides/xades-file).",
              "**CAdES** este o semnătură binară, salvată ca `.p7s` lângă fișier sau ca `.p7m` cu fișierul înăuntru. Vezi [fișierul .p7s](@guides/p7s-file).",
            ],
          },
          { t: "p", text: "Formatul îl alege de obicei destinatarul. Dacă un portal sau o instituție cere un anumit format, folosește-l pe acela." },
        ],
      },
      {
        id: "verificare",
        h: "Ce verifică cel care primește documentul",
        blocks: [
          {
            t: "list",
            items: [
              "Documentul nu s-a schimbat după semnare.",
              "Certificatul semnatarului aparține listei de încredere din Moldova.",
              "Certificatul nu era revocat sau expirat în momentul semnării.",
              "Marca temporală, dacă există, arată ora semnării.",
            ],
          },
          { t: "p", text: "Semna face aceste verificări pe Mac-ul tău și îți arată rezultatul pentru fiecare semnătură. Doar revocarea se întreabă la emitentul certificatului, iar opțiunea se poate opri. Pașii sunt în ghidul de [verificare a semnăturii](@guides/verify-signature)." },
        ],
      },
    ],
    faq: [
      { q: "O semnătură făcută cu Semna este calificată?", a: "Dacă semnezi cu tokenul și certificatul calificat emis de STISC, semnătura este făcută cu acel certificat și acel dispozitiv. Aplicația doar pregătește documentul și salvează semnătura în formatul standard." },
      { q: "Semnătura rămâne valabilă după ce expiră certificatul?", a: "O semnătură cu marcă temporală arată că a fost făcută cât certificatul era valabil. Cu datele de validare pe termen lung, ea poate fi verificată și peste ani." },
    ],
  },
  ru: {
    slug: "kvalificirovannaya-podpis",
    title: "Квалифицированная электронная подпись простыми словами",
    metaTitle: "Квалифицированная электронная подпись в Молдове кратко",
    description:
      "Что такое квалифицированная электронная подпись, роль токена и сертификата STISC, что говорит Закон № 124/2022 и где заканчивается роль приложения.",
    lede:
      "По закону квалифицированная электронная подпись имеет ту же юридическую силу, что и собственноручная. Эта сила идёт от квалифицированного сертификата на вашем токене, а не от приложения, которым вы подписываете.",
    sections: [
      {
        id: "chto-eto",
        h: "Что такое квалифицированная подпись",
        blocks: [
          { t: "p", text: "Электронная подпись связывает документ с тем, кто его подписал, и показывает, менялся ли документ после подписи. **Квалифицированная** подпись это высший уровень: усиленная подпись, созданная квалифицированным средством создания подписи на основе квалифицированного сертификата, выпущенного квалифицированным поставщиком доверительных услуг." },
          { t: "p", text: "Для токенов, которые используются с MoldSign, средство создания подписи это USB-токен, а квалифицированный сертификат выпускает STISC, и он хранится на токене рядом с закрытым ключом." },
        ],
      },
      {
        id: "zakon",
        h: "Что говорит закон",
        blocks: [
          { t: "p", text: "В Республике Молдова электронную подпись и доверительные услуги регулирует **Закон № 124/2022 об электронной идентификации и доверительных услугах**, принятый 19 мая 2022 года и действующий с 10 декабря 2022 года. Он заменил Закон № 91/2014 об электронной подписи и электронном документе." },
          { t: "p", text: "Закон придаёт квалифицированной электронной подписи ту же юридическую силу, что и собственноручной. Подробности и особые случаи смотрите в официальном тексте закона или уточняйте у юриста. Semna не даёт юридических консультаций." },
        ],
      },
      {
        id: "kto-chto-delaet",
        h: "Кто что делает",
        blocks: [
          {
            t: "list",
            items: [
              "**Токен** хранит закрытый ключ. Ключ никогда не покидает токен, а подпись токен ставит только после ввода PIN.",
              "**Квалифицированный сертификат**, выпущенный STISC, говорит, кому принадлежит ключ и до какой даты он действует.",
              "**Метка времени** доказывает, когда вы подписали, даже после истечения сертификата.",
              "**Приложение**, здесь Semna, готовит документ, просит токен подписать и сохраняет подпись в стандартном формате. Semna не выпускает сертификаты и не является поставщиком доверительных услуг.",
            ],
          },
        ],
      },
      {
        id: "formaty",
        h: "PAdES, XAdES и CAdES",
        blocks: [
          {
            t: "list",
            items: [
              "**PAdES** это подпись внутри PDF. Документ открывается в любой программе для PDF вместе с подписью. См. [подпись PDF](@guides/sign-pdf-mac).",
              "**XAdES** это XML-подпись, отдельная от файла или включающая его, в файле `.xades`. См. [файл .xades](@guides/xades-file).",
              "**CAdES** это двоичная подпись, в файле `.p7s` рядом с документом или `.p7m` с документом внутри. См. [файл .p7s](@guides/p7s-file).",
            ],
          },
          { t: "p", text: "Формат обычно выбирает получатель. Если портал или учреждение требует определённый формат, используйте его." },
        ],
      },
      {
        id: "proverka",
        h: "Что проверяет получатель",
        blocks: [
          {
            t: "list",
            items: [
              "Документ не менялся после подписи.",
              "Сертификат подписанта входит в список доверия Молдовы.",
              "Сертификат не был отозван или просрочен в момент подписи.",
              "Метка времени, если она есть, показывает время подписи.",
            ],
          },
          { t: "p", text: "Semna делает эти проверки на вашем Mac и показывает результат по каждой подписи. Только об отзыве сертификата спрашивается его издатель, и это можно выключить. Шаги в инструкции по [проверке подписи](@guides/verify-signature)." },
        ],
      },
    ],
    faq: [
      { q: "Подпись, сделанная в Semna, квалифицированная?", a: "Если вы подписываете токеном и квалифицированным сертификатом, выпущенным STISC, подпись сделана этим сертификатом и этим устройством. Приложение только готовит документ и сохраняет подпись в стандартном формате." },
      { q: "Остаётся ли подпись действительной после истечения сертификата?", a: "Подпись с меткой времени показывает, что она сделана, пока сертификат действовал. С данными долгосрочной проверки её можно проверить и через годы." },
    ],
  },
  en: {
    slug: "qualified-electronic-signature",
    title: "Qualified electronic signatures, in plain words",
    metaTitle: "Qualified electronic signatures in Moldova, briefly",
    description:
      "What a qualified electronic signature is, the roles of the token and the STISC certificate, what Law No. 124/2022 says and where the app's role ends.",
    lede:
      "Under the law, a qualified electronic signature has the same legal effect as a handwritten one. That effect comes from the qualified certificate on your token, not from the app you sign with.",
    sections: [
      {
        id: "what-it-is",
        h: "What a qualified signature is",
        blocks: [
          { t: "p", text: "An electronic signature ties a document to the person who signed it and shows whether the document changed after signing. A **qualified** signature is the highest level: an advanced signature made with a qualified signature creation device and based on a qualified certificate, issued by a qualified trust service provider." },
          { t: "p", text: "For the tokens used with MoldSign, the device is the USB token, and the qualified certificate is issued by STISC and kept on the token next to the private key." },
        ],
      },
      {
        id: "the-law",
        h: "What the law says",
        blocks: [
          { t: "p", text: "In the Republic of Moldova, electronic signatures and trust services are governed by **Law No. 124/2022 on electronic identification and trust services**, adopted on 19 May 2022 and in force since 10 December 2022. It replaced Law No. 91/2014 on the electronic signature and electronic document." },
          { t: "p", text: "The law gives a qualified electronic signature the same legal effect as a handwritten signature. For details and special cases, read the official text of the law or ask a lawyer. Semna does not give legal advice." },
        ],
      },
      {
        id: "who-does-what",
        h: "Who does what",
        blocks: [
          {
            t: "list",
            items: [
              "**The token** holds the private key. The key never leaves the token, and the token only signs after you enter the PIN.",
              "**The qualified certificate**, issued by STISC, says who the key belongs to and until when it is valid.",
              "**The timestamp** proves when you signed, even after the certificate expires.",
              "**The app**, here Semna, prepares the document, asks the token for the signature and saves it in the standard format. Semna issues no certificates and is not a trust service provider.",
            ],
          },
        ],
      },
      {
        id: "formats",
        h: "PAdES, XAdES and CAdES",
        blocks: [
          {
            t: "list",
            items: [
              "**PAdES** is the signature inside a PDF. The document opens in any PDF reader with the signature in it. See [signing a PDF](@guides/sign-pdf-mac).",
              "**XAdES** is an XML signature, separate from the file or wrapping it, saved as `.xades`. See [the .xades file](@guides/xades-file).",
              "**CAdES** is a binary signature, saved as `.p7s` next to the file or `.p7m` with the file inside. See [the .p7s file](@guides/p7s-file).",
            ],
          },
          { t: "p", text: "The recipient usually picks the format. If a portal or an institution asks for a specific one, use that." },
        ],
      },
      {
        id: "verification",
        h: "What the recipient checks",
        blocks: [
          {
            t: "list",
            items: [
              "The document has not changed since it was signed.",
              "The signer's certificate is on Moldova's trusted list.",
              "The certificate was not revoked or expired at the time of signing.",
              "The timestamp, if there is one, shows when it was signed.",
            ],
          },
          { t: "p", text: "Semna runs these checks on your Mac and shows the result for each signature. Only revocation is asked of the certificate's issuer, and you can turn that off. The steps are in the [signature verification](@guides/verify-signature) guide." },
        ],
      },
    ],
    faq: [
      { q: "Is a signature made with Semna qualified?", a: "When you sign with your token and the qualified certificate STISC issued, the signature is made with that certificate and that device. The app only prepares the document and saves the signature in the standard format." },
      { q: "Does the signature stay valid after the certificate expires?", a: "A timestamped signature shows it was made while the certificate was valid. With long-term validation data it can still be verified years later." },
    ],
  },
};

export default page;
