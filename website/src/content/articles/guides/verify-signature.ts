import type { ArticleSet } from "../../types";

const article: ArticleSet = {
  id: "verify-signature",
  updated: "2026-11-28",
  related: [
    "guides/xades-file",
    "guides/p7s-file",
    "guides/sign-pdf-mac",
    "guides/install-mac",
  ],
  ro: {
    slug: "verificare-semnatura",
    title: "Verificare semnătură electronică offline, fără limita de 15 MB",
    metaTitle: "Verificare semnătură electronică pe Mac, fără 15 MB",
    description:
      "Verifici pe Mac semnături PDF, XAdES și CAdES, fără să urci fișierul și fără limita de 15 MB: integritate, lista de încredere din Moldova, marcă temporală.",
    lede:
      "Tragi fișierul semnat în **Verifică** și Semna îți spune dacă documentul este neschimbat, cine l-a semnat și dacă semnatarul aparține listei de încredere din Moldova. Verificarea se face pe Mac-ul tău, fără limită de dimensiune în afară de memoria disponibilă.",
    sections: [
      {
        id: "cum-verifici",
        h: "Cum verifici o semnătură electronică pe Mac",
        blocks: [
          {
            t: "p",
            text: "Semna verifică PDF-uri semnate, fișiere de semnătură XAdES și fișiere CAdES (.p7s și .p7m), fără să ai nevoie de token.",
          },
          {
            t: "steps",
            items: [
              "Deschide Semna și alege **Verifică** în bara de instrumente.",
              "Trage fișierul semnat pe pânza din stânga, unde scrie **Așezați aici un document semnat**, sau apasă **Alegeți un fișier…**.",
              "Citește rezultatul. El arată ca un certificat de verificare, cu semnăturile așezate în ordine pe o linie a timpului. Selectează o semnătură ca să vezi în coloana din dreapta semnatarul, organizația, emitentul, data semnării, marca temporală, formatul și algoritmul.",
              "Apasă **Vezi certificatul** dacă vrei toate detaliile certificatului semnatarului.",
            ],
          },
          {
            t: "p",
            text: "Poți deschide fișiere și direct din Finder sau din Dock. Un PDF semnat, un fișier .p7s sau .p7m și un fișier .xml cu semnătură XAdES ajung direct în **Verifică**. Celelalte fișiere ajung în **Semnează**, iar un fișier cu extensia .xades îl tragi tu în **Verifică**. Mai poți da clic dreapta pe fișier în Finder, apoi **Acțiuni rapide** sau **Servicii**, **Verifică cu Semna**. În aplicația Shortcuts, acțiunea **Verifică semnăturile** verifică un fișier pe Mac, fără internet, și întoarce un rezultat scurt.",
          },
        ],
      },
      {
        id: "ce-verifica",
        h: "Ce verifică Semna la o semnătură",
        blocks: [
          {
            t: "p",
            text: "Pentru fiecare semnătură, Semna face patru verificări.",
          },
          {
            t: "list",
            items: [
              "**Integritatea.** Conținutul este exact cel semnat, fără nicio modificare ulterioară.",
              "**Lista de încredere din Moldova.** Certificatul semnatarului duce la o autoritate de certificare din lista încorporată în Semna.",
              "**Marca temporală.** Dacă semnătura are una, Semna verifică dacă este corectă și vine de la o autoritate de încredere. Dacă nu este, apare „Marca temporală nu este valabilă”.",
              "**Revocarea, online.** Semna întreabă serviciile certificatului dacă acesta a fost revocat. Opțiunea **Verifică revocarea online la verificare** este în setări, la **Semnare**, și este activă implicit.",
            ],
          },
          {
            t: "p",
            text: "Sub rezultat, Semna scrie dacă revocarea a fost verificată online sau nu. Adresele pentru revocare se iau doar din certificate care duc la lista de încredere, deci un fișier semnat nu poate face Mac-ul să contacteze o adresă aleasă de altcineva.",
          },
        ],
      },
      {
        id: "rezultate",
        h: "Cele patru rezultate: valabilă, neverificat, modificat, fără semnături",
        blocks: [
          { t: "shot", state: "07-verify-valid", alt: "Rezultatul verificării unui PDF cu două semnături: Toate semnăturile sunt valabile, fiecare semnătură pe axa timpului și detaliile semnăturii selectate în dreapta." },
          {
            t: "p",
            text: "Rezultatul fiecărei semnături este unul dintre aceste patru.",
          },
          {
            t: "list",
            items: [
              "**Semnătură valabilă.** Fișierul este neschimbat, iar semnatarul aparține listei de încredere din Moldova.",
              "**Semnatar neverificat.** Fișierul este neschimbat, dar certificatul nu a fost validat de lista de încredere din Moldova, de exemplu un certificat emis în altă țară sau unul de test. Tot aici ajunge și o semnătură cu marca temporală nevalabilă.",
              "**Modificat după semnare.** Conținutul nu mai corespunde semnăturii. Nu te baza pe acest fișier și cere expeditorului documentul din nou.",
              "**Nu s-au găsit semnături.** Fișierul nu conține o semnătură digitală. Poate fi un PDF scanat sau o copie salvată fără semnătură.",
            ],
          },
          {
            t: "p",
            text: "Dacă fișierul nu poate fi citit deloc, apare **Nu s-a putut verifica**, cu motivul. La un PDF semnat de mai multe persoane, semnăturile mai vechi arată nota că după ele au fost adăugate modificări sau alte semnături, ceea ce este normal.",
          },
        ],
      },
      {
        id: "fara-limita-15-mb",
        h: "Fără limita de 15 MB: verificare offline pe Mac",
        blocks: [
          {
            t: "p",
            text: "Verificarea online MSign acceptă fișiere de cel mult 15 MB, iar Semna verifică pe Mac-ul tău fișiere de orice dimensiune, limitată doar de memoria disponibilă.",
          },
          {
            t: "p",
            text: "Fișierul nu se încarcă nicăieri. Integritatea, lista de încredere și marca temporală se verifică local, pentru că lista de autorități de certificare este inclusă în aplicație. Internetul este folosit doar pentru verificarea revocării, dacă o lași activă.",
          },
          {
            t: "p",
            text: "Semna procesează fișierele în memorie, deci un fișier foarte mare are nevoie de memorie RAM pe măsură.",
          },
        ],
      },
      {
        id: "semnatura-separata",
        h: "Semnătură separată: este necesar fișierul semnat",
        blocks: [
          {
            t: "p",
            text: "O semnătură separată (un XAdES separat sau un .p7s) nu conține documentul, deci Semna are nevoie și de fișierul original ca să o verifice.",
          },
          {
            t: "p",
            text: "Semna caută singură documentul lângă fișierul de semnătură, în același dosar, sub numele pe care îl așteaptă semnătura. La un .p7s, acesta este numele fără extensia .p7s. Dacă nu îl găsește, cardul arată **Este necesar fișierul semnat**, cu numele fișierului lipsă.",
          },
          {
            t: "steps",
            items: [
              "Apasă **Adaugă fișier** pe cardul semnăturii.",
              "Alege documentul original, cu numele indicat.",
              "Semna reia verificarea și arată rezultatul.",
            ],
          },
          {
            t: "p",
            text: "Mai multe despre aceste formate găsești în ghidurile despre [fișierele .xades](@guides/xades-file) și [fișierele .p7s și .p7m](@guides/p7s-file).",
          },
        ],
      },
      {
        id: "raport-pdf",
        h: "Raportul PDF și versiunea exactă care a fost semnată",
        blocks: [
          {
            t: "p",
            text: "Poți păstra rezultatul verificării ca PDF și poți salva exact versiunea unui PDF care a fost semnată.",
          },
          {
            t: "list",
            items: [
              "**Exportă raportul** creează un PDF cu numele și amprenta SHA-256 a fișierului, data verificării, starea revocării și detaliile fiecărei semnături. Raportul descrie o verificare făcută pe acest computer. Nu este o semnătură și nici un certificat oficial.",
              "**Salvează versiunea semnată** apare la PDF-urile semnate și salvează documentul exact cum era în momentul semnăturii respective. Este util când după semnare au fost adăugate pagini, comentarii sau alte semnături.",
            ],
          },
          {
            t: "p",
            text: "Valabilitatea juridică a unei semnături vine din certificatul calificat emis de STISC, nu din Semna. Semna doar verifică semnătura și îți arată rezultatul.",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Pot verifica o semnătură fără token?",
        a: "Da. Pentru verificare nu ai nevoie de token și nici de PIN.",
      },
      {
        q: "Există o limită de dimensiune pentru fișier?",
        a: "Nu există o limită fixă. Semna verifică fișierul în memorie pe Mac, deci limita este memoria disponibilă, nu 15 MB ca la verificarea online MSign.",
      },
      {
        q: "Ce înseamnă „Semnatar neverificat”?",
        a: "Fișierul este neschimbat, dar certificatul semnatarului nu a fost validat de lista de încredere din Moldova, sau marca temporală nu este valabilă. Uită-te la rândul Verificare de încredere pentru motiv.",
      },
      {
        q: "Verificarea funcționează fără internet?",
        a: "Da. Integritatea, lista de încredere și marca temporală se verifică local. Doar verificarea revocării are nevoie de internet.",
      },
      {
        q: "Raportul de verificare din Semna este un document oficial?",
        a: "Nu. Raportul descrie o verificare făcută pe Mac-ul tău și nu este o semnătură sau un certificat oficial.",
      },
    ],
  },
  ru: {
    slug: "proverka-podpisi",
    title: "Проверка электронной подписи офлайн, без ограничения в 15 МБ",
    metaTitle: "Проверка электронной подписи на Mac без лимита 15 МБ",
    description:
      "Проверка подписей PDF, XAdES и CAdES на Mac без загрузки файла и без лимита 15 МБ: целостность, молдавский список доверия, метка времени и отчёт в PDF.",
    lede:
      "Перетащите подписанный файл в раздел **Проверить**, и Semna покажет, не изменён ли документ, кто его подписал и входит ли подписавший в молдавский список доверия. Проверка выполняется на вашем Mac, а размер файла ограничен только доступной памятью.",
    sections: [
      {
        id: "kak-proverit",
        h: "Как проверить электронную подпись на Mac",
        blocks: [
          {
            t: "p",
            text: "Semna проверяет подписанные PDF, файлы подписи XAdES и файлы CAdES (.p7s и .p7m), токен для этого не нужен.",
          },
          {
            t: "steps",
            items: [
              "Откройте Semna и выберите **Проверить** на панели инструментов.",
              "Перетащите подписанный файл на полотно слева, где написано **Положите сюда подписанный документ**, или нажмите **Выбрать файл…**.",
              "Посмотрите результат. Он выглядит как сертификат проверки, подписи расположены по порядку на линии времени. Выберите подпись, и в колонке справа появятся подписавший, организация, издатель, дата подписи, метка времени, формат и алгоритм.",
              "Нажмите **Показать сертификат**, чтобы увидеть все данные сертификата подписавшего.",
            ],
          },
          {
            t: "p",
            text: "Файлы можно открывать и прямо из Finder или Dock. Подписанный PDF, файл .p7s или .p7m и файл .xml с подписью XAdES сразу попадают в **Проверить**. Остальные файлы попадают в **Подписать**, а файл с расширением .xades перетащите в **Проверить** сами. Можно также щёлкнуть файл в Finder правой кнопкой и выбрать **Быстрые действия** или **Службы**, **Проверить в Semna**. В приложении Команды (Shortcuts) есть действие проверки подписей: оно проверяет файл на Mac без интернета и возвращает короткий результат.",
          },
        ],
      },
      {
        id: "chto-proveryaet",
        h: "Что Semna проверяет в подписи",
        blocks: [
          {
            t: "p",
            text: "Для каждой подписи Semna выполняет четыре проверки.",
          },
          {
            t: "list",
            items: [
              "**Целостность.** Содержимое точно совпадает с подписанным и не менялось после подписи.",
              "**Молдавский список доверия.** Сертификат подписавшего ведёт к центру сертификации из встроенного в Semna списка.",
              "**Метка времени.** Если она есть, Semna проверяет, что она корректна и выдана доверенной службой. Если нет, появляется сообщение Метка времени недействительна.",
              "**Отзыв, онлайн.** Semna спрашивает службы сертификата, не отозван ли он. Параметр **Проверять отзыв онлайн при проверке** находится в настройках на вкладке **Подпись** и включён по умолчанию.",
            ],
          },
          {
            t: "p",
            text: "Под результатом Semna пишет, проверялся ли отзыв онлайн. Адреса для проверки отзыва берутся только из сертификатов, ведущих к списку доверия, поэтому подписанный файл не может заставить Mac обратиться по чужому адресу.",
          },
        ],
      },
      {
        id: "rezultaty",
        h: "Четыре результата: действительна, не проверен, изменён, подписей нет",
        blocks: [
          { t: "shot", state: "07-verify-valid", alt: "Результат проверки PDF с двумя подписями: все подписи действительны, каждая подпись на шкале времени, справа подробности выбранной подписи." },
          {
            t: "p",
            text: "Результат каждой подписи будет одним из четырёх.",
          },
          {
            t: "list",
            items: [
              "**Подпись действительна.** Файл не изменён, подписавший входит в молдавский список доверия.",
              "**Подписавший не проверен.** Файл не изменён, но сертификат не прошёл проверку по молдавскому списку доверия, например сертификат другой страны или тестовый. Сюда же попадает подпись с недействительной меткой времени.",
              "**Изменён после подписи.** Содержимое не соответствует подписи. Не полагайтесь на этот файл и попросите отправителя прислать документ заново.",
              "**Подписи не найдены.** В файле нет цифровой подписи. Это может быть отсканированный PDF или копия, сохранённая без подписи.",
            ],
          },
          {
            t: "p",
            text: "Если файл вообще не читается, появляется **Не удалось проверить** с причиной. В PDF, который подписали несколько человек, у ранних подписей будет примечание о том, что после них внесены изменения или другие подписи. Это нормально.",
          },
        ],
      },
      {
        id: "bez-limita-15-mb",
        h: "Без ограничения в 15 МБ: офлайн-проверка на Mac",
        blocks: [
          {
            t: "p",
            text: "Онлайн-проверка MSign принимает файлы не больше 15 МБ, а Semna проверяет на вашем Mac файлы любого размера, ограниченного только доступной памятью.",
          },
          {
            t: "p",
            text: "Файл никуда не загружается. Целостность, список доверия и метка времени проверяются локально, потому что список центров сертификации встроен в приложение. Интернет нужен только для проверки отзыва, если она включена.",
          },
          {
            t: "p",
            text: "Semna обрабатывает файлы в памяти, поэтому очень большому файлу нужен соответствующий объём оперативной памяти.",
          },
        ],
      },
      {
        id: "otdelnaya-podpis",
        h: "Отдельная подпись: нужен подписанный файл",
        blocks: [
          {
            t: "p",
            text: "Отдельная подпись (отдельный XAdES или .p7s) не содержит документа, поэтому для проверки Semna нужен и исходный файл.",
          },
          {
            t: "p",
            text: "Semna сама ищет документ рядом с файлом подписи, в той же папке, под именем, которое ожидает подпись. Для .p7s это имя без расширения .p7s. Если не находит, на карточке появляется **Нужен подписанный файл** с именем недостающего файла.",
          },
          {
            t: "steps",
            items: [
              "Нажмите **Добавить файл** на карточке подписи.",
              "Выберите исходный документ с указанным именем.",
              "Semna повторит проверку и покажет результат.",
            ],
          },
          {
            t: "p",
            text: "Подробнее об этих форматах в руководствах о [файлах .xades](@guides/xades-file) и [файлах .p7s и .p7m](@guides/p7s-file).",
          },
        ],
      },
      {
        id: "otchet-pdf",
        h: "Отчёт в PDF и точная подписанная версия",
        blocks: [
          {
            t: "p",
            text: "Результат проверки можно сохранить в PDF, а из подписанного PDF можно сохранить именно ту версию, которая была подписана.",
          },
          {
            t: "list",
            items: [
              "**Экспорт отчёта** создаёт PDF с именем и отпечатком SHA-256 файла, датой проверки, состоянием проверки отзыва и данными каждой подписи. Отчёт описывает проверку на этом компьютере. Он не является подписью или официальным сертификатом.",
              "**Сохранить подписанную версию** появляется у подписанных PDF и сохраняет документ точно таким, каким он был в момент этой подписи. Это полезно, если после подписи добавили страницы, комментарии или другие подписи.",
            ],
          },
          {
            t: "p",
            text: "Юридическую силу подписи даёт квалифицированный сертификат, выданный STISC, а не Semna. Semna только проверяет подпись и показывает результат.",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Можно ли проверить подпись без токена?",
        a: "Да. Для проверки не нужны ни токен, ни PIN-код.",
      },
      {
        q: "Есть ли ограничение на размер файла?",
        a: "Фиксированного ограничения нет. Semna проверяет файл в памяти Mac, поэтому предел задаёт доступная память, а не 15 МБ, как в онлайн-проверке MSign.",
      },
      {
        q: "Что значит Подписавший не проверен?",
        a: "Файл не изменён, но сертификат подписавшего не прошёл проверку по молдавскому списку доверия или метка времени недействительна. Причина указана в строке Проверка доверия.",
      },
      {
        q: "Работает ли проверка без интернета?",
        a: "Да. Целостность, список доверия и метка времени проверяются локально. Интернет нужен только для проверки отзыва.",
      },
      {
        q: "Является ли отчёт о проверке из Semna официальным документом?",
        a: "Нет. Отчёт описывает проверку на вашем Mac и не является подписью или официальным сертификатом.",
      },
    ],
  },
  en: {
    slug: "verify-signature",
    title: "Verify an electronic signature offline, with no 15 MB limit",
    metaTitle: "Verify an electronic signature on a Mac, no 15 MB limit",
    description:
      "Verify PDF, XAdES and CAdES signatures on your Mac without uploading the file and with no 15 MB limit: integrity, the Moldovan trust list and timestamps.",
    lede:
      "Drop the signed file on **Verify** and Semna tells you whether the document is unchanged, who signed it and whether the signer chains to the Moldovan trust list. The check runs on your Mac, with no size limit other than available memory.",
    sections: [
      {
        id: "how-to-verify",
        h: "How to verify an electronic signature on a Mac",
        blocks: [
          {
            t: "p",
            text: "Semna verifies signed PDFs, XAdES signature files and CAdES files (.p7s and .p7m), and you do not need your token for it.",
          },
          {
            t: "steps",
            items: [
              "Open Semna and choose **Verify** in the toolbar.",
              "Drop the signed file on the cloth on the left, where it says **Lay a signed document here**, or click **Choose a file…**.",
              "Read the result. It looks like a verification certificate, with the signatures in order on a timeline. Select a signature to see its signer, organization, issuer, signing date, timestamp, format and algorithm in the column on the right.",
              "Click **View certificate** for the full details of the signer's certificate.",
            ],
          },
          {
            t: "p",
            text: "You can also open files straight from Finder or the Dock. A signed PDF, a .p7s or .p7m file and an .xml file with a XAdES signature go straight to **Verify**. Other files go to **Sign**, so drop a file ending in .xades on **Verify** yourself. You can also right-click the file in Finder, then **Quick Actions** or **Services**, **Verify with Semna**. In the Shortcuts app, the **Verify signatures** action checks a file on your Mac, without going online, and returns a short result.",
          },
        ],
      },
      {
        id: "what-it-checks",
        h: "What Semna checks in a signature",
        blocks: [
          {
            t: "p",
            text: "For each signature, Semna runs four checks.",
          },
          {
            t: "list",
            items: [
              "**Integrity.** The contents are exactly what was signed, with no later change.",
              "**The Moldovan trust list.** The signer's certificate chains to a certificate authority on the list built into Semna.",
              "**Trusted timestamp.** If the signature has one, Semna checks it is correct and comes from a trusted authority. If not, you see Timestamp is not valid.",
              "**Revocation, online.** Semna asks the certificate's services whether it was revoked. **Check revocation online when verifying** is in settings under **Signing**, and it is on by default.",
            ],
          },
          {
            t: "p",
            text: "Below the result, Semna says whether revocation was checked online. Revocation addresses are only taken from certificates that chain to the trust list, so a signed file cannot make your Mac call an address of someone else's choosing.",
          },
        ],
      },
      {
        id: "results",
        h: "The four results: valid, not trusted, changed, no signatures",
        blocks: [
          { t: "shot", state: "07-verify-valid", alt: "The result for a PDF with two signatures: All signatures are valid, each signature on the timeline, and the details of the selected one on the right." },
          {
            t: "p",
            text: "Each signature gets one of these four results.",
          },
          {
            t: "list",
            items: [
              "**Valid signature.** The file is unchanged and the signer chains to the Moldovan trust list.",
              "**Signer not trusted.** The file is unchanged, but the certificate did not validate against the Moldovan trust list, for example a certificate from another country or a test certificate. A signature with an invalid timestamp also lands here.",
              "**Changed after signing.** The contents no longer match the signature. Do not rely on this file and ask the sender for the document again.",
              "**No signatures found.** The file does not contain a digital signature. It may be a scanned PDF or a copy saved without the signature.",
            ],
          },
          {
            t: "p",
            text: "If the file cannot be read at all, you see **Could not check** with the reason. In a PDF signed by several people, the earlier signatures carry a note that changes or other signatures were added after them, which is normal.",
          },
        ],
      },
      {
        id: "no-15-mb-limit",
        h: "No 15 MB limit: offline verification on your Mac",
        blocks: [
          {
            t: "p",
            text: "MSign's online verification accepts files of up to 15 MB, while Semna verifies files of any size on your Mac, limited only by available memory.",
          },
          {
            t: "p",
            text: "The file is not uploaded anywhere. Integrity, the trust list and timestamps are checked locally, because the list of certificate authorities is built into the app. Internet is only used for the revocation check, if you leave it on.",
          },
          {
            t: "p",
            text: "Semna processes files in memory, so a very large file needs matching RAM.",
          },
        ],
      },
      {
        id: "detached-signature",
        h: "Detached signatures: the signed file is needed",
        blocks: [
          {
            t: "p",
            text: "A detached signature (a separate XAdES file or a .p7s) does not contain the document, so Semna also needs the original file to check it.",
          },
          {
            t: "p",
            text: "Semna looks for the document next to the signature file, in the same folder, under the name the signature expects. For a .p7s, that is the name without the .p7s extension. If it is not there, the card shows **Needs the signed file** with the name of the missing file.",
          },
          {
            t: "steps",
            items: [
              "Click **Add file** on the signature card.",
              "Choose the original document with the name shown.",
              "Semna checks again and shows the result.",
            ],
          },
          {
            t: "p",
            text: "Read more about these formats in the guides on [.xades files](@guides/xades-file) and [.p7s and .p7m files](@guides/p7s-file).",
          },
        ],
      },
      {
        id: "pdf-report",
        h: "The PDF report and the exact version that was signed",
        blocks: [
          {
            t: "p",
            text: "You can keep the verification result as a PDF, and save exactly the version of a PDF that was signed.",
          },
          {
            t: "list",
            items: [
              "**Export report** creates a PDF with the file name and SHA-256 fingerprint, the date of the check, the revocation status and the details of each signature. The report describes a check made on this computer. It is not itself a signature or an official certificate.",
              "**Save the version that was signed** appears for signed PDFs and saves the document exactly as it was at the moment of that signature. This helps when pages, comments or other signatures were added after signing.",
            ],
          },
          {
            t: "p",
            text: "The legal validity of a signature comes from the qualified certificate issued by STISC, not from Semna. Semna only checks the signature and shows you the result.",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Can I verify a signature without a token?",
        a: "Yes. You need neither a token nor a PIN to verify.",
      },
      {
        q: "Is there a file size limit?",
        a: "There is no fixed limit. Semna checks the file in memory on your Mac, so the limit is available memory, not 15 MB as with MSign's online verification.",
      },
      {
        q: "What does Signer not trusted mean?",
        a: "The file is unchanged, but the signer's certificate did not validate against the Moldovan trust list, or the timestamp is not valid. The Trust check line gives the reason.",
      },
      {
        q: "Does verification work offline?",
        a: "Yes. Integrity, the trust list and timestamps are checked locally. Only the revocation check needs internet.",
      },
      {
        q: "Is Semna's verification report an official document?",
        a: "No. The report describes a check made on your Mac and is not a signature or an official certificate.",
      },
    ],
  },
};

export default article;
