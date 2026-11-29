import type { ArticleSet } from "../../types";

const article: ArticleSet = {
  id: "xades-file",
  updated: "2026-11-28",
  related: [
    "guides/verify-signature",
    "guides/p7s-file",
    "guides/sign-pdf-mac",
    "guides/install-mac",
  ],
  ro: {
    slug: "fisier-xades",
    title: "Fișier .xades: cum îl deschizi și verifici pe Mac",
    metaTitle: "Fișier .xades: cum îl deschizi și verifici pe Mac",
    description:
      "Ce este un fișier .xades, diferența dintre XAdES separat și inclus, XAdES-BES și XAdES-T, cum îl verifici pe Mac în Semna și cum creezi sau co-semnezi unul.",
    lede:
      "Un fișier .xades este o semnătură electronică în format XML. Pe Mac îl deschizi în Semna: îl tragi în **Verifică** și vezi cine a semnat, când și dacă fișierele semnate sunt neschimbate.",
    sections: [
      {
        id: "ce-este-xades",
        h: "Ce este un fișier .xades",
        blocks: [
          {
            t: "p",
            text: "XAdES (XML Advanced Electronic Signatures) este un format standard de semnătură electronică salvată ca fișier XML.",
          },
          {
            t: "p",
            text: "MoldSign folosește XAdES pentru fișierele care nu sunt PDF, cum ar fi documente Word, tabele sau arhive. De aceea primești uneori, pe lângă un document, un fișier cu extensia .xades sau .xml. Fișierul conține semnătura, certificatul semnatarului și, după caz, fișierele semnate.",
          },
          {
            t: "p",
            text: "Un fișier .xades nu se deschide cu dublu clic într-un program obișnuit, pentru că nu este un document de citit. Îl verifici într-o aplicație de semnătură, de exemplu Semna.",
          },
        ],
      },
      {
        id: "separat-sau-inclus",
        h: "XAdES separat sau inclus, XAdES-BES sau XAdES-T",
        blocks: [
          {
            t: "p",
            text: "Un fișier XAdES poate conține sau nu documentul semnat, și poate avea sau nu o marcă temporală.",
          },
          {
            t: "list",
            items: [
              "**Separat (detached).** Semnătura stă lângă fișierele originale și se referă la ele după nume. Pentru verificare ai nevoie și de fișierele originale.",
              "**Inclus (embedded).** Fișierele semnate sunt în interiorul XML-ului. Un singur fișier conține totul, dar este mai mare.",
              "**XAdES-BES.** Semnătura de bază: cine a semnat și ce conținut, fără o dovadă independentă a orei.",
              "**XAdES-T.** XAdES-BES plus o marcă temporală de încredere, care dovedește când s-a semnat, chiar și după expirarea certificatului.",
            ],
          },
          {
            t: "p",
            text: "Un singur fișier XAdES poate acoperi mai multe fișiere deodată și poate conține semnăturile mai multor persoane.",
          },
        ],
      },
      {
        id: "verificare-xades-mac",
        h: "Cum deschizi și verifici un fișier .xades pe Mac",
        blocks: [
          {
            t: "p",
            text: "Verificarea se face în Semna, local, fără token și fără să încarci fișierul pe vreun site.",
          },
          {
            t: "steps",
            items: [
              "Pune fișierul .xades în același dosar cu fișierele semnate, dacă le ai.",
              "Deschide Semna și alege **Verifică** în bara de instrumente.",
              "Trage fișierul .xades pe pânza din stânga sau apasă **Alegeți un fișier…**.",
              "Dacă semnătura este separată și Semna nu găsește documentul, apare **Este necesar fișierul semnat**. Apasă **Adaugă fișier** și alege documentul cu numele indicat.",
              "Citește rezultatul pentru fiecare semnătură: **Semnătură valabilă**, **Semnatar neverificat**, **Modificat după semnare** sau **Nu s-au găsit semnături**.",
            ],
          },
          {
            t: "p",
            text: "Un fișier .xml cu semnătură XAdES deschis din Finder ajunge direct în **Verifică**. Un fișier cu extensia .xades îl tragi tu în **Verifică**, pentru că Semna îl recunoaște după conținut, nu după nume. Ce înseamnă fiecare rezultat afli în [ghidul de verificare](@guides/verify-signature).",
          },
        ],
      },
      {
        id: "document-semnat",
        h: "Cum recuperezi documentul semnat dintr-un XAdES",
        blocks: [
          {
            t: "p",
            text: "Depinde de tipul semnăturii: la una separată documentul este un fișier aparte, la una inclusă este în interiorul XML-ului.",
          },
          {
            t: "list",
            items: [
              "**XAdES separat.** Fișierul .xades nu conține documentul. Documentul este fișierul trimis împreună cu semnătura. Dacă nu îl ai, cere-l expeditorului, cu exact același nume și conținut.",
              "**XAdES inclus.** Documentul este în interiorul fișierului, iar Semna îl verifică de acolo. Butonul **Salvează fișierul original** există deocamdată doar pentru fișierele .p7m, nu și pentru XAdES inclus.",
            ],
          },
          {
            t: "p",
            text: "Dacă primești des fișiere XAdES incluse, roagă expeditorul să trimită și documentul, sau să semneze cu varianta separată.",
          },
        ],
      },
      {
        id: "creare-xades",
        h: "Cum creezi un fișier XAdES în Semna",
        blocks: [
          { t: "shot", state: "05-sign-progress", alt: "Un fișier XML și un fișier text acoperite de aceeași semnătură XAdES, în timp ce etapele semnării arată că tokenul semnează." },
          {
            t: "p",
            text: "Orice fișier care nu este PDF primește implicit o semnătură XAdES, iar un PDF o poate primi dacă alegi formatul XAdES.",
          },
          {
            t: "steps",
            items: [
              "Conectează tokenul și deschide **Semnează**.",
              "Trage fișierul sau fișierele de semnat. Mai multe fișiere primesc o singură semnătură XAdES comună.",
              "La **Format**, lasă **XAdES**. Pentru un PDF, alege **XAdES** în locul lui PAdES.",
              "La **Fișier de semnătură**, alege **Separat**, ca semnătura să stea lângă fișierele originale, sau **Include fișierele**, pentru un singur fișier care conține totul.",
              "Lasă **Adaugă marcă temporală** activă pentru XAdES-T, sau dezactiveaz-o pentru XAdES-BES.",
              "Apasă **Semnează**, alege numele și locul. Semna propune `nume-signature.xml`, iar numele îl poți schimba. Introdu PIN-ul și apasă **Continuă**.",
            ],
          },
          {
            t: "p",
            text: "Cu marca temporală activă apare și opțiunea **Adaugă referințe de revocare (XAdES-C)**. Ea înregistrează certificatele și răspunsurile de revocare verificate, iar semnarea se oprește dacă acestea nu pot fi obținute.",
          },
        ],
      },
      {
        id: "co-semnare",
        h: "Co-semnare: adaugi semnătura ta la un XAdES existent",
        blocks: [
          {
            t: "p",
            text: "Când un document are deja o semnătură XAdES, poți adăuga semnătura ta în același fișier, ca să semneze mai multe persoane același document.",
          },
          {
            t: "steps",
            items: [
              "În **Semnează**, trage aceleași fișiere pe care le acoperă semnătura existentă.",
              "Activează **Adaugă la o semnătură existentă** și alege fișierul de semnătură primit.",
              "Semnează ca de obicei și salvează rezultatul. Semna propune numele fișierului de semnătură existent.",
            ],
          },
          {
            t: "p",
            text: "În **Verifică** mai ai două butoane pentru fișierele XAdES. **Contrasemnează** adaugă o semnătură peste semnătura altcuiva. **Elimină semnătura** scoate o semnătură într-un fișier nou, dar nu și singura semnătură din fișier sau una pe care cineva a contrasemnat-o. Fișierul original nu se modifică în niciun caz.",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Cu ce program deschid un fișier .xades pe Mac?",
        a: "Cu o aplicație de semnătură electronică. În Semna îl tragi în Verifică și vezi semnătura, semnatarul și dacă fișierele sunt neschimbate.",
      },
      {
        q: "De ce Semna cere fișierul semnat?",
        a: "Pentru că semnătura este separată și nu conține documentul. Pune documentul în același dosar sau adaugă-l cu Adaugă fișier.",
      },
      {
        q: "Care e diferența dintre .xades și .xml?",
        a: "Pentru Semna niciuna: ambele pot conține o semnătură XAdES, iar Semna o recunoaște după conținut. Diferă doar numele pe care l-a ales cine a salvat fișierul.",
      },
      {
        q: "Pot semna mai multe fișiere cu o singură semnătură XAdES?",
        a: "Da. Tragi toate fișierele în Semnează și primesc o singură semnătură XAdES comună.",
      },
    ],
  },
  ru: {
    slug: "fajl-xades",
    title: "Файл .xades: как открыть и проверить его на Mac",
    metaTitle: "Файл .xades: как открыть и проверить подпись на Mac",
    description:
      "Что такое файл .xades, чем отдельный XAdES отличается от включённого, XAdES-BES и XAdES-T, как проверить его на Mac в Semna и как создать или дополнить подпись.",
    lede:
      "Файл .xades это электронная подпись в формате XML. На Mac его можно открыть в Semna: перетащите его в раздел **Проверить** и увидите, кто подписал, когда и не изменены ли подписанные файлы.",
    sections: [
      {
        id: "chto-takoe-xades",
        h: "Что такое файл .xades",
        blocks: [
          {
            t: "p",
            text: "XAdES (XML Advanced Electronic Signatures) это стандартный формат электронной подписи, сохранённой в виде XML-файла.",
          },
          {
            t: "p",
            text: "MoldSign использует XAdES для файлов, которые не являются PDF, например документов Word, таблиц или архивов. Поэтому вместе с документом иногда приходит файл с расширением .xades или .xml. В нём хранятся подпись, сертификат подписавшего и, в зависимости от типа, сами подписанные файлы.",
          },
          {
            t: "p",
            text: "Файл .xades не открывается двойным щелчком в обычной программе, потому что это не документ для чтения. Его проверяют в приложении для электронной подписи, например в Semna.",
          },
        ],
      },
      {
        id: "otdelnyj-ili-vklyuchennyj",
        h: "Отдельный или включённый XAdES, XAdES-BES или XAdES-T",
        blocks: [
          {
            t: "p",
            text: "Файл XAdES может содержать подписанный документ или нет, а также может иметь метку времени или нет.",
          },
          {
            t: "list",
            items: [
              "**Отдельный (detached).** Подпись хранится рядом с исходными файлами и ссылается на них по имени. Для проверки нужны и исходные файлы.",
              "**Включённый (embedded).** Подписанные файлы находятся внутри XML. Один файл содержит всё, но он больше по размеру.",
              "**XAdES-BES.** Базовая подпись: кто подписал и какое содержимое, без независимого подтверждения времени.",
              "**XAdES-T.** XAdES-BES плюс доверенная метка времени, которая подтверждает время подписи даже после истечения сертификата.",
            ],
          },
          {
            t: "p",
            text: "Один файл XAdES может охватывать сразу несколько файлов и содержать подписи нескольких человек.",
          },
        ],
      },
      {
        id: "proverka-xades-mac",
        h: "Как открыть и проверить файл .xades на Mac",
        blocks: [
          {
            t: "p",
            text: "Проверка выполняется в Semna локально, без токена и без загрузки файла на какой-либо сайт.",
          },
          {
            t: "steps",
            items: [
              "Положите файл .xades в ту же папку, что и подписанные файлы, если они у вас есть.",
              "Откройте Semna и выберите **Проверить** на панели инструментов.",
              "Перетащите файл .xades на полотно слева или нажмите **Выбрать файл…**.",
              "Если подпись отдельная и Semna не находит документ, появится **Нужен подписанный файл**. Нажмите **Добавить файл** и выберите документ с указанным именем.",
              "Посмотрите результат для каждой подписи: **Подпись действительна**, **Подписавший не проверен**, **Изменён после подписи** или **Подписи не найдены**.",
            ],
          },
          {
            t: "p",
            text: "Файл .xml с подписью XAdES, открытый из Finder, сразу попадает в **Проверить**. Файл с расширением .xades перетащите в **Проверить** сами: Semna распознаёт его по содержимому, а не по имени. Что означает каждый результат, описано в [руководстве по проверке](@guides/verify-signature).",
          },
        ],
      },
      {
        id: "podpisannyj-dokument",
        h: "Как получить подписанный документ из XAdES",
        blocks: [
          {
            t: "p",
            text: "Это зависит от типа подписи: у отдельной документ хранится в своём файле, у включённой внутри XML.",
          },
          {
            t: "list",
            items: [
              "**Отдельный XAdES.** Файл .xades не содержит документа. Документ это файл, который прислали вместе с подписью. Если его нет, попросите отправителя прислать его с тем же именем и содержимым.",
              "**Включённый XAdES.** Документ находится внутри файла, и Semna проверяет его оттуда. Кнопка **Сохранить исходный файл** пока есть только для файлов .p7m, для включённого XAdES её нет.",
            ],
          },
          {
            t: "p",
            text: "Если вам часто присылают включённые XAdES, попросите отправителя прикладывать и сам документ или подписывать отдельной подписью.",
          },
        ],
      },
      {
        id: "sozdat-xades",
        h: "Как создать файл XAdES в Semna",
        blocks: [
          { t: "shot", state: "05-sign-progress", alt: "Файл XML и текстовый файл под одной подписью XAdES, а этапы подписания показывают, что токен подписывает." },
          {
            t: "p",
            text: "Любой файл, кроме PDF, по умолчанию получает подпись XAdES, а PDF может получить её, если выбрать формат XAdES.",
          },
          {
            t: "steps",
            items: [
              "Подключите токен и откройте **Подписать**.",
              "Перетащите файл или файлы для подписи. Несколько файлов получают одну общую подпись XAdES.",
              "В поле **Формат** оставьте **XAdES**. Для PDF выберите **XAdES** вместо PAdES.",
              "В поле **Файл подписи** выберите **Отдельно**, чтобы подпись хранилась рядом с исходными файлами, или **Включает файлы**, чтобы получить один файл со всем содержимым.",
              "Оставьте **Добавить метку времени** включённым для XAdES-T или выключите для XAdES-BES.",
              "Нажмите **Подписать** и выберите имя и место. Semna предлагает `имя-signature.xml`, имя можно изменить. Введите PIN и нажмите **Продолжить**.",
            ],
          },
          {
            t: "p",
            text: "При включённой метке времени появляется и параметр **Добавить ссылки на отзыв (XAdES-C)**. Он записывает проверенные сертификаты и ответы об отзыве, а подпись останавливается, если их нельзя получить.",
          },
        ],
      },
      {
        id: "sovmestnaya-podpis",
        h: "Совместная подпись: добавить свою подпись к существующему XAdES",
        blocks: [
          {
            t: "p",
            text: "Если у документа уже есть подпись XAdES, вы можете добавить свою подпись в тот же файл, чтобы один документ подписали несколько человек.",
          },
          {
            t: "steps",
            items: [
              "В разделе **Подписать** перетащите те же файлы, которые охватывает существующая подпись.",
              "Включите **Добавить к существующей подписи** и выберите полученный файл подписи.",
              "Подпишите как обычно и сохраните результат. Semna предлагает имя существующего файла подписи.",
            ],
          },
          {
            t: "p",
            text: "В разделе **Проверить** для файлов XAdES есть ещё две кнопки. **Контрподпись** добавляет подпись поверх подписи другого человека. **Удалить подпись** убирает подпись в новый файл, но не единственную подпись в файле и не ту, на которую уже есть контрподпись. Исходный файл при этом не меняется.",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Какой программой открыть файл .xades на Mac?",
        a: "Приложением для электронной подписи. В Semna перетащите его в раздел Проверить и увидите подпись, подписавшего и то, не изменены ли файлы.",
      },
      {
        q: "Почему Semna просит подписанный файл?",
        a: "Потому что подпись отдельная и не содержит документа. Положите документ в ту же папку или добавьте его кнопкой Добавить файл.",
      },
      {
        q: "Чем .xades отличается от .xml?",
        a: "Для Semna ничем: оба могут содержать подпись XAdES, и Semna распознаёт её по содержимому. Отличается только имя, которое выбрал тот, кто сохранял файл.",
      },
      {
        q: "Можно ли подписать несколько файлов одной подписью XAdES?",
        a: "Да. Перетащите все файлы в раздел Подписать, и они получат одну общую подпись XAdES.",
      },
    ],
  },
  en: {
    slug: "xades-file",
    title: "The .xades file: how to open and verify it on a Mac",
    metaTitle: "Open and verify a .xades signature file on a Mac",
    description:
      "What a .xades file is, detached versus embedded XAdES, XAdES-BES versus XAdES-T, how to verify one on a Mac with Semna, and how to create or co-sign one.",
    lede:
      "A .xades file is an electronic signature in XML format. On a Mac you open it in Semna: drop it on **Verify** and see who signed, when, and whether the signed files are unchanged.",
    sections: [
      {
        id: "what-is-xades",
        h: "What a .xades file is",
        blocks: [
          {
            t: "p",
            text: "XAdES (XML Advanced Electronic Signatures) is a standard electronic signature format saved as an XML file.",
          },
          {
            t: "p",
            text: "MoldSign uses XAdES for files that are not PDFs, such as Word documents, spreadsheets or archives. That is why you sometimes receive a file ending in .xades or .xml next to a document. It holds the signature, the signer's certificate and, depending on the type, the signed files themselves.",
          },
          {
            t: "p",
            text: "A .xades file does not open with a double click in an ordinary program, because it is not a document to read. You check it in a signature app such as Semna.",
          },
        ],
      },
      {
        id: "detached-or-embedded",
        h: "Detached or embedded XAdES, XAdES-BES or XAdES-T",
        blocks: [
          {
            t: "p",
            text: "A XAdES file may or may not contain the signed document, and may or may not carry a timestamp.",
          },
          {
            t: "list",
            items: [
              "**Detached.** The signature sits next to the original files and refers to them by name. You need the original files to verify it.",
              "**Embedded.** The signed files are inside the XML. One file carries everything, but it is larger.",
              "**XAdES-BES.** The basic signature: who signed and which contents, with no independent proof of the time.",
              "**XAdES-T.** XAdES-BES plus a trusted timestamp, which proves when it was signed, even after the certificate expires.",
            ],
          },
          {
            t: "p",
            text: "A single XAdES file can cover several files at once and hold signatures from several people.",
          },
        ],
      },
      {
        id: "verify-xades-mac",
        h: "How to open and verify a .xades file on a Mac",
        blocks: [
          {
            t: "p",
            text: "Verification happens in Semna, on your Mac, without a token and without uploading the file to any website.",
          },
          {
            t: "steps",
            items: [
              "Put the .xades file in the same folder as the signed files, if you have them.",
              "Open Semna and choose **Verify** in the toolbar.",
              "Drop the .xades file on the cloth on the left or click **Choose a file…**.",
              "If the signature is detached and Semna cannot find the document, you see **Needs the signed file**. Click **Add file** and choose the document with the name shown.",
              "Read the result for each signature: **Valid signature**, **Signer not trusted**, **Changed after signing** or **No signatures found**.",
            ],
          },
          {
            t: "p",
            text: "An .xml file with a XAdES signature opened from Finder goes straight to **Verify**. Drop a file ending in .xades on **Verify** yourself, because Semna recognises it by its contents, not its name. The [verification guide](@guides/verify-signature) explains each result.",
          },
        ],
      },
      {
        id: "get-document-back",
        h: "How to get the signed document back from a XAdES file",
        blocks: [
          {
            t: "p",
            text: "It depends on the type: with a detached signature the document is a separate file, with an embedded one it is inside the XML.",
          },
          {
            t: "list",
            items: [
              "**Detached XAdES.** The .xades file does not contain the document. The document is the file sent along with the signature. If you do not have it, ask the sender for it, with exactly the same name and contents.",
              "**Embedded XAdES.** The document is inside the file and Semna checks it there. For now the **Save the original file** button exists only for .p7m files, not for embedded XAdES.",
            ],
          },
          {
            t: "p",
            text: "If you often receive embedded XAdES files, ask the sender to attach the document as well, or to sign with the detached option.",
          },
        ],
      },
      {
        id: "create-xades",
        h: "How to create a XAdES file in Semna",
        blocks: [
          { t: "shot", state: "05-sign-progress", alt: "An XML file and a text file covered by one XAdES signature, while the signing steps show the token at work." },
          {
            t: "p",
            text: "Any file that is not a PDF gets a XAdES signature by default, and a PDF can get one if you pick the XAdES format.",
          },
          {
            t: "steps",
            items: [
              "Plug in your token and open **Sign**.",
              "Drop the file or files to sign. Several files share one XAdES signature.",
              "Under **Format**, keep **XAdES**. For a PDF, pick **XAdES** instead of PAdES.",
              "Under **Signature file**, choose **Separate** to keep the signature next to the original files, or **Includes the files** for one file that carries everything.",
              "Keep **Add a trusted timestamp** on for XAdES-T, or turn it off for XAdES-BES.",
              "Click **Sign** and choose a name and location. Semna suggests `name-signature.xml`, and you can change the name. Enter your PIN and click **Continue**.",
            ],
          },
          {
            t: "p",
            text: "With the timestamp on, you also get **Add revocation references (XAdES-C)**. It records which certificates and revocation answers were checked, and signing stops if none can be obtained.",
          },
        ],
      },
      {
        id: "co-signing",
        h: "Co-signing: add your signature to an existing XAdES file",
        blocks: [
          {
            t: "p",
            text: "When a document already has a XAdES signature, you can add yours to the same file, so several people sign the same document.",
          },
          {
            t: "steps",
            items: [
              "In **Sign**, drop the same files the existing signature covers.",
              "Turn on **Add to an existing signature** and choose the signature file you received.",
              "Sign as usual and save the result. Semna suggests the name of the existing signature file.",
            ],
          },
          {
            t: "p",
            text: "In **Verify** there are two more buttons for XAdES files. **Counter-sign** adds a signature over someone else's signature. **Remove signature** takes a signature out into a new file, except the only signature in the file or one that someone has counter-signed. The original file is never changed.",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Which program opens a .xades file on a Mac?",
        a: "An electronic signature app. In Semna, drop it on Verify to see the signature, the signer and whether the files are unchanged.",
      },
      {
        q: "Why does Semna ask for the signed file?",
        a: "Because the signature is detached and does not contain the document. Put the document in the same folder or add it with Add file.",
      },
      {
        q: "What is the difference between .xades and .xml?",
        a: "For Semna there is none: both can hold a XAdES signature, and Semna recognises it by its contents. Only the name chosen by whoever saved the file differs.",
      },
      {
        q: "Can I sign several files with one XAdES signature?",
        a: "Yes. Drop all the files on Sign and they share one XAdES signature.",
      },
    ],
  },
};

export default article;
