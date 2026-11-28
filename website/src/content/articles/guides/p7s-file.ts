import type { ArticleSet } from "../../types";

const article: ArticleSet = {
  id: "p7s-file",
  updated: "2026-11-28",
  related: [
    "guides/verify-signature",
    "guides/xades-file",
    "guides/sign-pdf-mac",
    "guides/install-mac",
  ],
  ro: {
    slug: "fisier-p7s",
    title: "Fișier .p7s sau .p7m: cum îl deschizi pe Mac și verifici semnătura",
    metaTitle: "Fișier .p7s sau .p7m: deschidere și verificare pe Mac",
    description:
      "Ce sunt fișierele .p7s și .p7m (CAdES), CAdES-BES și CAdES-T, cum le verifici pe Mac în Semna, cum scoți documentul din .p7m și cum creezi unul.",
    lede:
      "Fișierele .p7s și .p7m sunt semnături electronice CAdES. Pe Mac le deschizi în Semna: le tragi în **Verifică**, iar dintr-un .p7m poți salva și documentul original cu **Salvează fișierul original**.",
    sections: [
      {
        id: "ce-este-p7s",
        h: "Ce sunt fișierele .p7s și .p7m (CAdES)",
        blocks: [
          {
            t: "p",
            text: "CAdES (CMS Advanced Electronic Signatures) este un format standard de semnătură electronică, salvat ca fișier binar cu extensia .p7s sau .p7m.",
          },
          {
            t: "p",
            text: "MoldSign nu produce fișiere CAdES, dar multe alte programe de semnare le citesc și le creează. De aceea poți primi un .p7s sau un .p7m de la parteneri din alte țări sau de la sisteme care folosesc alt program de semnare.",
          },
          {
            t: "p",
            text: "Pe Mac, un fișier .p7s sau .p7m nu se deschide în Preview sau în alt program obișnuit. Îl deschizi într-o aplicație de semnătură, de exemplu Semna.",
          },
        ],
      },
      {
        id: "p7s-vs-p7m",
        h: ".p7s separat sau .p7m cu documentul inclus, CAdES-BES sau CAdES-T",
        blocks: [
          {
            t: "p",
            text: "Extensia îți spune dacă documentul este în fișierul de semnătură sau lângă el.",
          },
          {
            t: "list",
            items: [
              "**.p7s, semnătură separată.** Conține doar semnătura și certificatul. Documentul este un fișier aparte, de obicei cu același nume fără .p7s, de exemplu `contract.pdf` lângă `contract.pdf.p7s`.",
              "**.p7m, semnătură cu documentul inclus.** Documentul este în interiorul fișierului. Un `contract.pdf.p7m` conține chiar `contract.pdf`.",
              "**CAdES-BES.** Semnătura de bază, fără o dovadă independentă a orei.",
              "**CAdES-T.** CAdES-BES plus o marcă temporală de încredere, care dovedește când s-a semnat, chiar și după expirarea certificatului.",
            ],
          },
          {
            t: "p",
            text: "Un fișier CAdES acoperă un singur document. Pentru mai multe fișiere cu o singură semnătură se folosește [XAdES](@guides/xades-file).",
          },
        ],
      },
      {
        id: "verificare-p7s-mac",
        h: "Cum deschizi și verifici un fișier .p7s pe Mac",
        blocks: [
          {
            t: "p",
            text: "Semna verifică fișierele .p7s și .p7m local, fără token și fără să încarci fișierul pe vreun site.",
          },
          {
            t: "steps",
            items: [
              "Pentru un .p7s, pune-l în același dosar cu documentul semnat, cu numele lui neschimbat.",
              "Deschide fișierul .p7s sau .p7m din Finder. Semna îl deschide direct în **Verifică**. Poți și să deschizi Semna, să alegi **Verifică** și să tragi fișierul în fereastră.",
              "Dacă Semna nu găsește documentul unui .p7s, apare **Este necesar fișierul semnat**. Apasă **Adaugă fișier** și alege documentul cu numele indicat.",
              "Citește rezultatul: **Semnătură valabilă**, **Semnatar neverificat**, **Modificat după semnare** sau **Nu s-au găsit semnături**.",
            ],
          },
          {
            t: "p",
            text: "Cardul semnăturii arată semnatarul, emitentul certificatului, data semnării, marca temporală, dacă există, și formatul. Explicația completă a rezultatelor este în [ghidul de verificare](@guides/verify-signature).",
          },
        ],
      },
      {
        id: "extragere-p7m",
        h: "Cum scoți documentul original dintr-un .p7m",
        blocks: [
          {
            t: "p",
            text: "Un .p7m conține documentul, iar Semna îl poate salva ca fișier obișnuit pe care îl deschizi apoi normal.",
          },
          {
            t: "steps",
            items: [
              "Deschide fișierul .p7m în **Verifică**.",
              "Apasă **Salvează fișierul original**.",
              "Semna propune numele fără .p7m, de exemplu `contract.pdf`. Alege dosarul și salvează.",
              "Semna arată fișierul salvat în Finder, de unde îl deschizi cu programul obișnuit.",
            ],
          },
          {
            t: "note",
            tone: "info",
            text: "Documentul salvat nu mai poartă semnătura. Păstrează și fișierul .p7m, pentru că el este dovada semnăturii.",
          },
        ],
      },
      {
        id: "creare-p7s",
        h: "Cum creezi un fișier .p7s sau .p7m în Semna",
        blocks: [
          {
            t: "p",
            text: "Alegi CAdES la format, iar la tipul fișierului alegi dacă documentul rămâne separat (.p7s) sau intră în semnătură (.p7m).",
          },
          {
            t: "steps",
            items: [
              "Conectează tokenul și deschide **Semnează**.",
              "Trage un singur fișier. CAdES acoperă câte un fișier.",
              "La **Format**, alege **CAdES**. Pentru un PDF, alege **CAdES** în locul lui PAdES.",
              "La **Fișier de semnătură**, alege **Separat** pentru .p7s sau **Include fișierele** pentru .p7m.",
              "Lasă **Adaugă marcă temporală** activă pentru CAdES-T, sau dezactiveaz-o pentru CAdES-BES.",
              "Apasă **Semnează**. Semna propune numele fișierului cu extensia adăugată, de exemplu `contract.pdf.p7s`. Introdu PIN-ul și apasă **Continuă**.",
            ],
          },
          {
            t: "p",
            text: "Când trimiți un .p7s, trimite și documentul, cu numele neschimbat. Fără el, destinatarul nu poate verifica semnătura.",
          },
        ],
      },
      {
        id: "cades-xades-pades",
        h: "CAdES, XAdES sau PAdES: ce format alegi",
        blocks: [
          {
            t: "p",
            text: "Alege formatul pe care îl cere destinatarul, iar dacă nu cere unul anume, folosește ce folosește MoldSign.",
          },
          {
            t: "list",
            items: [
              "**PAdES** pentru PDF-uri: semnătura stă în PDF și se deschide în orice cititor PDF. Vezi [semnarea PDF pe Mac](@guides/sign-pdf-mac).",
              "**XAdES** pentru celelalte fișiere: formatul pe care MoldSign îl folosește pentru fișierele care nu sunt PDF.",
              "**CAdES** când destinatarul cere explicit un .p7s sau un .p7m.",
            ],
          },
        ],
      },
    ],
    faq: [
      {
        q: "Cu ce deschid un fișier .p7s pe Mac?",
        a: "Cu o aplicație de semnătură electronică. Deschis din Finder, Semna îl verifică direct în Verifică.",
      },
      {
        q: "Care e diferența dintre .p7s și .p7m?",
        a: "Un .p7s conține doar semnătura, iar documentul este separat. Un .p7m conține și documentul, pe care Semna îl poate salva cu Salvează fișierul original.",
      },
      {
        q: "Cum citesc documentul dintr-un .p7m?",
        a: "Deschide .p7m în Verifică, apasă Salvează fișierul original și deschide fișierul salvat cu programul obișnuit.",
      },
      {
        q: "Poate MoldSign crea fișiere .p7s?",
        a: "Nu. MoldSign nu produce fișiere CAdES. Semna le poate verifica și crea, atât .p7s, cât și .p7m.",
      },
    ],
  },
  ru: {
    slug: "fajl-p7s",
    title: "Файл .p7s или .p7m: как открыть его на Mac и проверить подпись",
    metaTitle: "Файл .p7s или .p7m: как открыть и проверить на Mac",
    description:
      "Что такое файлы .p7s и .p7m (CAdES), чем CAdES-BES отличается от CAdES-T, как проверить их на Mac в Semna, как извлечь документ из .p7m и как его создать.",
    lede:
      "Файлы .p7s и .p7m это электронные подписи CAdES. На Mac их можно открыть в Semna: перетащите файл в раздел **Проверить**, а из .p7m можно ещё и сохранить исходный документ кнопкой **Сохранить исходный файл**.",
    sections: [
      {
        id: "chto-takoe-p7s",
        h: "Что такое файлы .p7s и .p7m (CAdES)",
        blocks: [
          {
            t: "p",
            text: "CAdES (CMS Advanced Electronic Signatures) это стандартный формат электронной подписи, который сохраняется в двоичный файл с расширением .p7s или .p7m.",
          },
          {
            t: "p",
            text: "MoldSign не создаёт файлы CAdES, но многие другие программы подписи их читают и создают. Поэтому .p7s или .p7m может прийти от партнёров из других стран или из систем, где используется другая программа подписи.",
          },
          {
            t: "p",
            text: "На Mac файл .p7s или .p7m не открывается в Просмотре или другой обычной программе. Его открывают в приложении для электронной подписи, например в Semna.",
          },
        ],
      },
      {
        id: "p7s-i-p7m",
        h: ".p7s отдельно или .p7m с документом внутри, CAdES-BES или CAdES-T",
        blocks: [
          {
            t: "p",
            text: "Расширение показывает, находится документ внутри файла подписи или рядом с ним.",
          },
          {
            t: "list",
            items: [
              "**.p7s, отдельная подпись.** Содержит только подпись и сертификат. Документ хранится отдельно, обычно под тем же именем без .p7s, например `contract.pdf` рядом с `contract.pdf.p7s`.",
              "**.p7m, подпись с документом внутри.** Документ находится внутри файла. Файл `contract.pdf.p7m` содержит сам `contract.pdf`.",
              "**CAdES-BES.** Базовая подпись без независимого подтверждения времени.",
              "**CAdES-T.** CAdES-BES плюс доверенная метка времени, которая подтверждает время подписи даже после истечения сертификата.",
            ],
          },
          {
            t: "p",
            text: "Файл CAdES охватывает один документ. Чтобы подписать несколько файлов одной подписью, используют [XAdES](@guides/xades-file).",
          },
        ],
      },
      {
        id: "proverka-p7s-mac",
        h: "Как открыть и проверить файл .p7s на Mac",
        blocks: [
          {
            t: "p",
            text: "Semna проверяет файлы .p7s и .p7m локально, без токена и без загрузки файла на какой-либо сайт.",
          },
          {
            t: "steps",
            items: [
              "Для .p7s положите его в ту же папку, что и подписанный документ, не меняя имя документа.",
              "Откройте файл .p7s или .p7m из Finder, и Semna сразу покажет его в разделе **Проверить**. Можно также открыть Semna, выбрать **Проверить** и перетащить файл в окно.",
              "Если Semna не находит документ для .p7s, появится **Нужен подписанный файл**. Нажмите **Добавить файл** и выберите документ с указанным именем.",
              "Посмотрите результат: **Подпись действительна**, **Подписавший не проверен**, **Изменён после подписи** или **Подписи не найдены**.",
            ],
          },
          {
            t: "p",
            text: "Карточка подписи показывает подписавшего, издателя сертификата, дату подписи, метку времени, если она есть, и формат. Подробное описание результатов есть в [руководстве по проверке](@guides/verify-signature).",
          },
        ],
      },
      {
        id: "izvlech-iz-p7m",
        h: "Как извлечь исходный документ из .p7m",
        blocks: [
          {
            t: "p",
            text: "В файле .p7m находится документ, и Semna может сохранить его как обычный файл, который потом открывается как всегда.",
          },
          {
            t: "steps",
            items: [
              "Откройте файл .p7m в разделе **Проверить**.",
              "Нажмите **Сохранить исходный файл**.",
              "Semna предложит имя без .p7m, например `contract.pdf`. Выберите папку и сохраните.",
              "Semna покажет сохранённый файл в Finder, откуда его можно открыть обычной программой.",
            ],
          },
          {
            t: "note",
            tone: "info",
            text: "Сохранённый документ уже не содержит подписи. Храните и файл .p7m, потому что именно он подтверждает подпись.",
          },
        ],
      },
      {
        id: "sozdat-p7s",
        h: "Как создать файл .p7s или .p7m в Semna",
        blocks: [
          {
            t: "p",
            text: "Выберите формат CAdES, а затем решите, останется документ отдельно (.p7s) или войдёт в подпись (.p7m).",
          },
          {
            t: "steps",
            items: [
              "Подключите токен и откройте **Подписать**.",
              "Перетащите один файл. CAdES охватывает по одному файлу.",
              "В поле **Формат** выберите **CAdES**. Для PDF выберите **CAdES** вместо PAdES.",
              "В поле **Файл подписи** выберите **Отдельно** для .p7s или **Включает файлы** для .p7m.",
              "Оставьте **Добавить метку времени** включённым для CAdES-T или выключите для CAdES-BES.",
              "Нажмите **Подписать**. Semna предложит имя файла с добавленным расширением, например `contract.pdf.p7s`. Введите PIN и нажмите **Продолжить**.",
            ],
          },
          {
            t: "p",
            text: "Отправляя .p7s, отправьте и сам документ с тем же именем. Без него получатель не сможет проверить подпись.",
          },
        ],
      },
      {
        id: "cades-xades-pades",
        h: "CAdES, XAdES или PAdES: какой формат выбрать",
        blocks: [
          {
            t: "p",
            text: "Выбирайте формат, который просит получатель, а если он ничего не уточняет, используйте то же, что и MoldSign.",
          },
          {
            t: "list",
            items: [
              "**PAdES** для PDF: подпись хранится внутри PDF и открывается в любой программе для чтения PDF. Смотрите [подпись PDF на Mac](@guides/sign-pdf-mac).",
              "**XAdES** для остальных файлов: этот формат MoldSign использует для файлов, которые не являются PDF.",
              "**CAdES**, когда получатель прямо просит .p7s или .p7m.",
            ],
          },
        ],
      },
    ],
    faq: [
      {
        q: "Чем открыть файл .p7s на Mac?",
        a: "Приложением для электронной подписи. Если открыть его из Finder, Semna сразу проверит его в разделе Проверить.",
      },
      {
        q: "Чем .p7s отличается от .p7m?",
        a: "Файл .p7s содержит только подпись, а документ хранится отдельно. Файл .p7m содержит и документ, который Semna может сохранить кнопкой Сохранить исходный файл.",
      },
      {
        q: "Как прочитать документ из .p7m?",
        a: "Откройте .p7m в разделе Проверить, нажмите Сохранить исходный файл и откройте сохранённый файл обычной программой.",
      },
      {
        q: "Может ли MoldSign создать файл .p7s?",
        a: "Нет. MoldSign не создаёт файлы CAdES. Semna умеет их проверять и создавать, как .p7s, так и .p7m.",
      },
    ],
  },
  en: {
    slug: "p7s-file",
    title: "The .p7s or .p7m file: how to open it on a Mac and verify the signature",
    metaTitle: "Open a .p7s or .p7m file on a Mac and verify it",
    description:
      "What .p7s and .p7m (CAdES) files are, CAdES-BES versus CAdES-T, how to verify them on a Mac in Semna, how to extract the document from a .p7m and create one.",
    lede:
      "Files ending in .p7s and .p7m are CAdES electronic signatures. On a Mac you open them in Semna: drop the file on **Verify**, and from a .p7m you can also save the original document with **Save the original file**.",
    sections: [
      {
        id: "what-is-p7s",
        h: "What .p7s and .p7m files are (CAdES)",
        blocks: [
          {
            t: "p",
            text: "CAdES (CMS Advanced Electronic Signatures) is a standard electronic signature format saved as a binary file ending in .p7s or .p7m.",
          },
          {
            t: "p",
            text: "MoldSign does not produce CAdES files, but many other signing programs read and create them. That is why you may get a .p7s or .p7m from partners in other countries or from systems that use different signing software.",
          },
          {
            t: "p",
            text: "On a Mac, a .p7s or .p7m file does not open in Preview or another ordinary program. You open it in a signature app such as Semna.",
          },
        ],
      },
      {
        id: "p7s-vs-p7m",
        h: "Detached .p7s or enveloping .p7m, CAdES-BES or CAdES-T",
        blocks: [
          {
            t: "p",
            text: "The extension tells you whether the document is inside the signature file or next to it.",
          },
          {
            t: "list",
            items: [
              "**.p7s, detached signature.** Holds only the signature and the certificate. The document is a separate file, usually with the same name minus .p7s, for example `contract.pdf` next to `contract.pdf.p7s`.",
              "**.p7m, enveloping signature.** The document is inside the file. A `contract.pdf.p7m` contains `contract.pdf` itself.",
              "**CAdES-BES.** The basic signature, with no independent proof of the time.",
              "**CAdES-T.** CAdES-BES plus a trusted timestamp, which proves when it was signed, even after the certificate expires.",
            ],
          },
          {
            t: "p",
            text: "A CAdES file covers one document. To sign several files with one signature, use [XAdES](@guides/xades-file).",
          },
        ],
      },
      {
        id: "verify-p7s-mac",
        h: "How to open and verify a .p7s file on a Mac",
        blocks: [
          {
            t: "p",
            text: "Semna verifies .p7s and .p7m files on your Mac, without a token and without uploading the file to any website.",
          },
          {
            t: "steps",
            items: [
              "For a .p7s, keep it in the same folder as the signed document, with the document's name unchanged.",
              "Open the .p7s or .p7m file from Finder and Semna shows it straight in **Verify**. You can also open Semna, choose **Verify** and drop the file on the window.",
              "If Semna cannot find the document for a .p7s, you see **Needs the signed file**. Click **Add file** and choose the document with the name shown.",
              "Read the result: **Valid signature**, **Signer not trusted**, **Changed after signing** or **No signatures found**.",
            ],
          },
          {
            t: "p",
            text: "The signature card shows the signer, the certificate issuer, the signing date, the timestamp if there is one, and the format. The [verification guide](@guides/verify-signature) explains each result in full.",
          },
        ],
      },
      {
        id: "extract-p7m",
        h: "How to extract the original document from a .p7m",
        blocks: [
          {
            t: "p",
            text: "A .p7m contains the document, and Semna can save it as an ordinary file that you then open as usual.",
          },
          {
            t: "steps",
            items: [
              "Open the .p7m file in **Verify**.",
              "Click **Save the original file**.",
              "Semna suggests the name without .p7m, for example `contract.pdf`. Choose a folder and save.",
              "Semna shows the saved file in Finder, where you open it with the usual program.",
            ],
          },
          {
            t: "note",
            tone: "info",
            text: "The saved document no longer carries the signature. Keep the .p7m file too, because it is the proof of the signature.",
          },
        ],
      },
      {
        id: "create-p7s",
        h: "How to create a .p7s or .p7m file in Semna",
        blocks: [
          {
            t: "p",
            text: "Pick CAdES as the format, then choose whether the document stays separate (.p7s) or goes inside the signature (.p7m).",
          },
          {
            t: "steps",
            items: [
              "Plug in your token and open **Sign**.",
              "Drop a single file. CAdES covers one file at a time.",
              "Under **Format**, pick **CAdES**. For a PDF, pick **CAdES** instead of PAdES.",
              "Under **Signature file**, choose **Separate** for .p7s or **Includes the files** for .p7m.",
              "Keep **Add a trusted timestamp** on for CAdES-T, or turn it off for CAdES-BES.",
              "Click **Sign**. Semna suggests the file name with the extension added, for example `contract.pdf.p7s`. Enter your PIN and click **Continue**.",
            ],
          },
          {
            t: "p",
            text: "When you send a .p7s, send the document too, with its name unchanged. Without it the recipient cannot verify the signature.",
          },
        ],
      },
      {
        id: "cades-xades-pades",
        h: "CAdES, XAdES or PAdES: which format to choose",
        blocks: [
          {
            t: "p",
            text: "Use the format the recipient asks for, and if they do not specify one, use what MoldSign uses.",
          },
          {
            t: "list",
            items: [
              "**PAdES** for PDFs: the signature sits inside the PDF and opens in any PDF reader. See [signing a PDF on a Mac](@guides/sign-pdf-mac).",
              "**XAdES** for other files: the format MoldSign uses for files that are not PDFs.",
              "**CAdES** when the recipient explicitly asks for a .p7s or .p7m.",
            ],
          },
        ],
      },
    ],
    faq: [
      {
        q: "What opens a .p7s file on a Mac?",
        a: "An electronic signature app. Opened from Finder, Semna checks it straight away in Verify.",
      },
      {
        q: "What is the difference between .p7s and .p7m?",
        a: "A .p7s holds only the signature, and the document is separate. A .p7m also holds the document, which Semna can save with Save the original file.",
      },
      {
        q: "How do I read the document inside a .p7m?",
        a: "Open the .p7m in Verify, click Save the original file and open the saved file with the usual program.",
      },
      {
        q: "Can MoldSign create .p7s files?",
        a: "No. MoldSign does not produce CAdES files. Semna can verify and create them, both .p7s and .p7m.",
      },
    ],
  },
};

export default article;
