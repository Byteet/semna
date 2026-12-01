import type { Locale } from "./types";

/**
 * The home page walkthrough: every task Semna does, as chapters of steps, each step shown on a real capture of the
 * app (public/img/app, scripts/cut-app-shots.mjs). Boxes are in capture pixels (2360 x 1560, the window at 2x) and
 * mark what the step is about: a ring on wide screens, the area the phone view zooms into.
 *
 * `state` is the capture to show. When it has not been published yet, `fallback` is shown instead (with
 * `fallbackBox`), and a step with neither is left out, so new captures appear as soon as they are cut.
 * `pre` is shown first and gives way to `state` a third of the way in (a file dropped on the window, for example).
 */
export type Box = [x: number, y: number, w: number, h: number];
export type Text = [title: string, text: string];

export type WalkStep = {
  state?: string;
  fallback?: string;
  pre?: string;
  box?: Box;
  fallbackBox?: Box;
  /** The pointer glides to the box (or to `at`) and clicks. */
  cursor?: boolean;
  at?: [x: number, y: number];
  /** A file is dragged onto the window during the `pre` phase. */
  drop?: string;
  /** A separate window (WINDOWS in scripts/app-captures.mjs) floated over `state`, which is dimmed behind it. */
  sheet?: string;
  /** Terminal lines added at this step (the terminal chapter has no captures). */
  term?: string[];
  t: Record<Locale, Text>;
};

export type WalkChapter = {
  id: string;
  icon: "pdf" | "batch" | "files" | "verify" | "encrypt" | "shred" | "websites" | "token" | "history" | "mac" | "terminal";
  /** A guide (@guides/<id>) or a page (@privacy), or a hub anchor (#protect) on the guides page. */
  guide: string;
  t: Record<Locale, string>;
  steps: WalkStep[];
};

const CERT_CARD: Box = [1667, 216, 653, 107];
const SIGN_BUTTON: Box = [1667, 1448, 653, 72];

export const WALKTHROUGH: WalkChapter[] = [
  {
    id: "pdf",
    icon: "pdf",
    guide: "@guides/sign-pdf-mac",
    t: { ro: "Semnare PDF", ru: "Подпись PDF", en: "Sign a PDF" },
    steps: [
      {
        state: "01-sign-empty",
        box: CERT_CARD,
        t: {
          ro: ["Conectezi tokenul", "Semna îl găsește în câteva secunde și arată titularul și câte zile mai are certificatul."],
          ru: ["Подключите токен", "Semna находит его за несколько секунд и показывает владельца и сколько дней осталось сертификату."],
          en: ["Plug in your token", "Semna finds it within seconds and shows the holder and how many days the certificate has left."],
        },
      },
      {
        pre: "01-sign-empty",
        state: "03-sign-pdf",
        drop: "Contract prestări servicii.pdf",
        box: [863, 325, 707, 165],
        t: {
          ro: ["Tragi PDF-ul în fereastră", "Documentul apare pe pânză, cu prima pagină la vedere și ștampila deja pe ea."],
          ru: ["Перетащите PDF в окно", "Документ появляется на полотне, первая страница сразу видна, штамп уже на ней."],
          en: ["Drop the PDF on the window", "The document opens on the cloth with its first page in view and the stamp already on it."],
        },
      },
      {
        state: "03-sign-pdf",
        box: [523, 1289, 252, 72],
        cursor: true,
        t: {
          ro: ["Așezi ștampila", "Faci clic sau tragi pe pagină ca s-o muți, pe oricare pagină a documentului."],
          ru: ["Поставьте штамп", "Щёлкните или перетащите по странице, чтобы переместить его, на любую страницу документа."],
          en: ["Place the stamp", "Click or drag on the page to move it, on any page of the document."],
        },
      },
      {
        state: "03-sign-pdf",
        box: [1658, 596, 673, 283],
        t: {
          ro: ["Marcă temporală și validare pe termen lung", "Marca temporală dovedește când ai semnat, iar datele de validare păstrează verificarea în PDF și peste ani."],
          ru: ["Метка времени и долгосрочная проверка", "Метка времени доказывает, когда вы подписали, а данные проверки сохраняют возможность проверить подпись и через годы."],
          en: ["Timestamp and long-term validation", "The timestamp proves when you signed, and the validation data keeps the signature checkable for years."],
        },
      },
      {
        state: "20-sign-pin-sheet",
        box: [743, 553, 876, 452],
        fallback: "03-sign-pdf",
        fallbackBox: SIGN_BUTTON,
        t: {
          ro: ["Introduci PIN-ul", "PIN-ul merge doar la token. Dacă vrei, Semna îl păstrează în Keychain, pentru Touch ID."],
          ru: ["Введите PIN", "PIN уходит только на токен. При желании Semna хранит его в Связке ключей для Touch ID."],
          en: ["Enter your PIN", "The PIN goes only to the token. If you like, Semna keeps it in the Keychain for Touch ID."],
        },
      },
      {
        state: "21-sign-signed",
        box: [526, 316, 996, 300],
        t: {
          ro: ["Semnat", "Semna salvează PDF-ul semnat ca fișier nou și nu înlocuiește niciodată un fișier existent."],
          ru: ["Подписано", "Semna сохраняет подписанный PDF новым файлом и никогда не заменяет существующий."],
          en: ["Signed", "Semna saves the signed PDF as a new file and never replaces an existing one."],
        },
      },
    ],
  },
  {
    id: "batch",
    icon: "batch",
    guide: "@guides/sign-pdf-mac",
    t: { ro: "Mai multe PDF-uri", ru: "Несколько PDF", en: "Several PDFs" },
    steps: [
      {
        pre: "01-sign-empty",
        state: "04-sign-queued",
        drop: "3 PDF",
        box: [57, 325, 1513, 543],
        t: {
          ro: ["Tragi toate PDF-urile odată", "Fiecare primește ștampila în dreapta jos pe prima pagină."],
          ru: ["Перетащите все PDF сразу", "Каждый получает штамп внизу справа на первой странице."],
          en: ["Drop all the PDFs at once", "Each one gets the stamp at the lower right of its first page."],
        },
      },
      {
        state: "04-sign-queued",
        box: [1667, 427, 410, 50],
        t: {
          ro: ["O semnătură pentru fiecare PDF", "Fiecare document primește propria semnătură PAdES, iar tu alegi dosarul pentru copiile semnate."],
          ru: ["Своя подпись у каждого PDF", "Каждый документ получает свою подпись PAdES, а вы выбираете папку для подписанных копий."],
          en: ["One signature per PDF", "Every document gets its own PAdES signature, and you choose the folder for the signed copies."],
        },
      },
      {
        state: "04-sign-queued",
        box: SIGN_BUTTON,
        cursor: true,
        t: {
          ro: ["Un singur PIN pentru toate", "Introduci PIN-ul o dată și vezi rezultatul pentru fiecare fișier."],
          ru: ["Один PIN на все", "Введите PIN один раз и смотрите результат по каждому файлу."],
          en: ["One PIN for all of them", "Enter the PIN once and see the result for each file."],
        },
      },
    ],
  },
  {
    id: "files",
    icon: "files",
    guide: "@guides/xades-file",
    t: { ro: "Orice fișier", ru: "Любой файл", en: "Any file" },
    steps: [
      {
        pre: "01-sign-empty",
        state: "22-sign-xades-file",
        fallback: "05-sign-progress",
        drop: "Raport anual.docx",
        box: [57, 325, 1511, 165],
        fallbackBox: [57, 325, 1513, 354],
        t: {
          ro: ["XAdES pentru orice fișier", "XML, DOCX sau orice alt tip primește semnătură XAdES. Mai multe fișiere pot avea o singură semnătură."],
          ru: ["XAdES для любого файла", "XML, DOCX и любые другие файлы получают подпись XAdES. Несколько файлов могут иметь одну подпись."],
          en: ["XAdES for any file", "XML, DOCX or any other type gets an XAdES signature. Several files can share one signature."],
        },
      },
      {
        state: "22-sign-xades-file",
        fallback: "05-sign-progress",
        box: [1666, 623, 522, 54],
        fallbackBox: [1667, 625, 478, 50],
        cursor: true,
        at: [2080, 650],
        t: {
          ro: ["Separat sau cu fișierele incluse", "Semnătura stă lângă fișierele originale sau le include. Poți adăuga și o semnătură la una existentă."],
          ru: ["Отдельно или с файлами внутри", "Подпись лежит рядом с исходными файлами или включает их. Можно и добавить подпись к существующей."],
          en: ["Detached or with the files inside", "The signature sits next to the original files or wraps them. You can also add a signature to an existing one."],
        },
      },
      {
        state: "23-sign-cades",
        box: [1660, 420, 690, 135],
        t: {
          ro: ["CAdES, în .p7s sau .p7m", "Pentru platformele care cer CAdES: .p7s lângă fișier sau .p7m cu fișierul înăuntru."],
          ru: ["CAdES в .p7s или .p7m", "Для площадок, которым нужен CAdES: .p7s рядом с файлом или .p7m с файлом внутри."],
          en: ["CAdES as .p7s or .p7m", "For platforms that ask for CAdES: a .p7s next to the file, or a .p7m with the file inside."],
        },
      },
      {
        state: "05-sign-progress",
        box: [1658, 1174, 684, 248],
        t: {
          ro: ["Tokenul semnează", "Etapele arată ce se întâmplă: conectarea la token, PIN-ul, semnarea, marca temporală, salvarea."],
          ru: ["Токен подписывает", "Этапы показывают, что происходит: токен, PIN, подпись, метка времени, сохранение."],
          en: ["The token signs", "The stages show what is happening: the token, the PIN, the signature, the timestamp, saving."],
        },
      },
    ],
  },
  {
    id: "verify",
    icon: "verify",
    guide: "@guides/verify-signature",
    t: { ro: "Verificare", ru: "Проверка", en: "Verify" },
    steps: [
      {
        state: "07-verify-valid",
        box: [112, 531, 1328, 94],
        t: {
          ro: ["Toate semnăturile sunt valabile", "Fișierul este neschimbat, iar semnatarul aparține listei de încredere din Moldova. Fără limita de 15 MB."],
          ru: ["Все подписи действительны", "Файл не изменён, а подписант входит в список доверия Молдовы. Без ограничения в 15 МБ."],
          en: ["All signatures are valid", "The file is unchanged and the signer chains to the Moldovan trust list. No 15 MB limit."],
        },
      },
      {
        state: "07-verify-valid",
        box: [112, 767, 1328, 378],
        t: {
          ro: ["Fiecare semnătură pe axa timpului", "Cine a semnat, când și cu ce certificat, pentru fiecare semnătură din document."],
          ru: ["Каждая подпись на временной шкале", "Кто подписал, когда и каким сертификатом, для каждой подписи в документе."],
          en: ["Every signature on a timeline", "Who signed, when and with which certificate, for every signature in the document."],
        },
      },
      {
        state: "24-verify-altered",
        box: [100, 515, 1360, 125],
        t: {
          ro: ["Document modificat după semnare", "Dacă fișierul s-a schimbat după semnare, Semna spune clar că semnătura nu mai corespunde."],
          ru: ["Документ изменён после подписи", "Если файл изменили после подписи, Semna прямо говорит, что подпись больше не совпадает."],
          en: ["Changed after signing", "If the file changed after it was signed, Semna says plainly that the signature no longer matches."],
        },
      },
      {
        state: "25-verify-unsigned",
        box: [100, 515, 1360, 125],
        t: {
          ro: ["Fără semnătură", "Un fișier fără semnătură digitală este arătat clar ca atare, la un clic de semnare."],
          ru: ["Без подписи", "Файл без цифровой подписи так и показывается, и его можно сразу подписать."],
          en: ["No signature at all", "A file with no digital signature is shown as exactly that, one click away from signing it."],
        },
      },
      {
        state: "07-verify-valid",
        box: [1667, 1451, 653, 68],
        cursor: true,
        t: {
          ro: ["Raport PDF", "Exporți rezultatul ca raport PDF, de trimis mai departe."],
          ru: ["Отчёт в PDF", "Выгрузите результат отчётом в PDF, чтобы передать дальше."],
          en: ["PDF report", "Export the result as a PDF report to pass on."],
        },
      },
      {
        state: "26-verify-p7m",
        box: [1666, 836, 652, 58],
        cursor: true,
        t: {
          ro: ["Originalul dintr-un .p7m", "Salvezi fișierul din interiorul unui .p7m, exact versiunea care a fost semnată."],
          ru: ["Оригинал из .p7m", "Сохраните файл из .p7m, ровно ту версию, которую подписали."],
          en: ["The original from a .p7m", "Save the file from inside a .p7m, exactly the version that was signed."],
        },
      },
    ],
  },
  {
    id: "encrypt",
    icon: "encrypt",
    guide: "#protect",
    t: { ro: "Criptare", ru: "Шифрование", en: "Encryption" },
    steps: [
      {
        state: "27-encrypt-password",
        box: [1663, 362, 658, 122],
        fallback: "12-encrypt",
        fallbackBox: [1667, 366, 654, 120],
        t: {
          ro: ["Cu o parolă", "Fișierul este criptat într-un fișier nou, în formatul cu parolă al MoldSign. Originalul rămâne neschimbat."],
          ru: ["Паролем", "Файл шифруется в новый файл в формате MoldSign с паролем. Оригинал остаётся без изменений."],
          en: ["With a password", "The file is encrypted into a new file in MoldSign's password format. The original stays as it is."],
        },
      },
      {
        state: "12-encrypt",
        box: [1667, 216, 324, 47],
        cursor: true,
        at: [2096, 239],
        t: {
          ro: ["Pentru titularul unui certificat", "Cu metoda Certificat, doar titularul certificatului ales îl poate deschide, cu tokenul lui."],
          ru: ["Для владельца сертификата", "Методом сертификата открыть файл сможет только владелец выбранного сертификата, своим токеном."],
          en: ["For a certificate holder", "With the certificate method, only that certificate's holder can open the file, with their token."],
        },
      },
      {
        state: "28-decrypt",
        box: [1663, 350, 660, 150],
        t: {
          ro: ["Decriptezi", "Deschizi un fișier criptat cu parola sau cu tokenul tău."],
          ru: ["Расшифровка", "Откройте зашифрованный файл паролем или своим токеном."],
          en: ["Decrypt", "Open an encrypted file with the password or with your token."],
        },
      },
    ],
  },
  {
    id: "shred",
    icon: "shred",
    guide: "#protect",
    t: { ro: "Ștergere sigură", ru: "Надёжное удаление", en: "Secure delete" },
    steps: [
      {
        state: "29-shred",
        box: [1660, 330, 665, 170],
        t: {
          ro: ["Suprascrii înainte de ștergere", "Fișierul este suprascris înainte de a fi eliminat, cu o notă sinceră despre ce poate și ce nu poate face asta pe un SSD."],
          ru: ["Перезапись перед удалением", "Файл перезаписывается перед удалением, с честной пометкой о том, что это может и чего не может на SSD."],
          en: ["Overwrite before deleting", "The file is overwritten before it is removed, with an honest note about what that can and cannot do on an SSD."],
        },
      },
    ],
  },
  {
    id: "websites",
    icon: "websites",
    guide: "@guides/msign-mac",
    t: { ro: "Site-uri", ru: "Сайты", en: "Websites" },
    steps: [
      {
        state: "11-websites",
        box: [1658, 212, 673, 100],
        cursor: true,
        at: [2266, 235],
        t: {
          ro: ["Pornești semnarea pe site-uri", "Este oprită implicit. Pornită, Semna răspunde la adresa locală unde site-urile caută MoldSign Server."],
          ru: ["Включите подпись на сайтах", "По умолчанию она выключена. После включения Semna отвечает по локальному адресу, где сайты ищут MoldSign Server."],
          en: ["Turn on website signing", "It is off by default. Once on, Semna answers at the local address where websites look for MoldSign Server."],
        },
      },
      {
        state: "11-websites",
        sheet: "30-website-consent",
        t: {
          ro: ["Site-ul cere certificatul", "Prima dată, site-ul cere să-ți citească certificatul. Semna întreabă o singură dată pentru fiecare site, iar partajarea o poți opri oricând."],
          ru: ["Сайт запрашивает сертификат", "В первый раз сайт просит прочитать ваш сертификат. Semna спрашивает один раз для каждого сайта, и делиться можно перестать в любой момент."],
          en: ["The website asks for your certificate", "The first time, the website asks to read your certificate. Semna asks once per website, and you can stop sharing at any time."],
        },
      },
      {
        state: "11-websites",
        sheet: "31-website-pin",
        t: {
          ro: ["Site-ul cere o semnătură", "Vezi site-ul, documentul, formatul și certificatul. Continui doar dacă tu ai pornit cererea, iar semnătura pleacă după PIN."],
          ru: ["Сайт запрашивает подпись", "Вы видите сайт, документ, формат и сертификат. Продолжайте, только если запрос начали вы, а подпись уйдёт после ввода PIN."],
          en: ["The website asks for a signature", "You see the website, the document, the format and the certificate. Go on only if you started it, and the signature leaves after your PIN."],
        },
      },
      {
        state: "11-websites",
        box: [989, 389, 575, 130],
        t: {
          ro: ["Semnătura ajunge la site", "Activitatea arată fiecare cerere, acceptată, trimisă, eșuată sau anulată, cu site-ul și formatul."],
          ru: ["Подпись доходит до сайта", "В активности видны все запросы, принятые, отправленные, неудачные или отменённые, с сайтом и форматом."],
          en: ["The signature reaches the website", "The activity shows every request, accepted, sent, failed or cancelled, with the website and the format."],
        },
      },
      {
        state: "11-websites",
        box: [57, 389, 878, 755],
        t: {
          ro: ["Doar site-urile permise", "Numai adresele https exacte din listă pot cere o semnătură. Celelalte sunt refuzate și apar separat."],
          ru: ["Только разрешённые сайты", "Запросить подпись могут только точные адреса https из списка. Остальным отказывают, они показаны отдельно."],
          en: ["Only the websites you allow", "Only exact https addresses on the list can ask for a signature. Others are refused and listed separately."],
        },
      },
    ],
  },
  {
    id: "token",
    icon: "token",
    guide: "@guides/pin-puk",
    t: { ro: "Token", ru: "Токен", en: "Token" },
    steps: [
      {
        state: "14-token-panel",
        box: [1460, 248, 841, 504],
        t: {
          ro: ["Cardul tokenului", "Titularul, organizația, data expirării și zilele rămase, imediat ce conectezi tokenul."],
          ru: ["Карточка токена", "Владелец, организация, срок действия и оставшиеся дни, как только вы подключили токен."],
          en: ["The token card", "The holder, the organisation, the expiry date and the days left, as soon as you plug in the token."],
        },
      },
      {
        state: "32-token-change-pin",
        box: [740, 531, 879, 497],
        fallback: "14-token-panel",
        fallbackBox: [1460, 822, 841, 308],
        t: {
          ro: ["Schimbi PIN-ul sau PUK-ul", "Și deblochezi un PIN blocat cu PUK-ul, direct din aplicație."],
          ru: ["Смените PIN или PUK", "И разблокируйте заблокированный PIN с помощью PUK прямо в приложении."],
          en: ["Change the PIN or PUK", "And unblock a locked PIN with the PUK, right in the app."],
        },
      },
      {
        state: "33-token-saved-pin",
        box: [770, 780, 810, 95],
        t: {
          ro: ["PIN salvat, cu Touch ID", "Opțional, PIN-ul stă în Keychain-ul Mac-ului și se deschide cu Touch ID sau cu parola de autentificare."],
          ru: ["Сохранённый PIN и Touch ID", "При желании PIN хранится в Связке ключей Mac и открывается через Touch ID или пароль входа."],
          en: ["Saved PIN with Touch ID", "Optionally, the PIN stays in the Mac's Keychain and opens with Touch ID or your login password."],
        },
      },
      {
        state: "14-token-panel",
        box: [1460, 1204, 841, 100],
        cursor: true,
        t: {
          ro: ["Detaliile certificatului", "Fiecare certificat de pe token, cu emitentul și ce poate face: semnare, decriptare."],
          ru: ["Данные сертификата", "Каждый сертификат на токене, с издателем и назначением: подпись, расшифровка."],
          en: ["Certificate details", "Every certificate on the token, with its issuer and what it can do: signing, decryption."],
        },
      },
    ],
  },
  {
    id: "history",
    icon: "history",
    guide: "@privacy",
    t: { ro: "Istoric", ru: "История", en: "History" },
    steps: [
      {
        state: "10-history",
        box: [75, 389, 1474, 290],
        t: {
          ro: ["Tot ce ai semnat", "Documentul, semnatarul, formatul și data, pentru fiecare semnătură făcută pe acest Mac."],
          ru: ["Всё подписанное", "Документ, подписант, формат и дата каждой подписи, сделанной на этом Mac."],
          en: ["Everything you signed", "The document, signer, format and date of every signature made on this Mac."],
        },
      },
      {
        state: "34-history-search",
        box: [696, 18, 974, 70],
        fallback: "10-history",
        fallbackBox: [700, 15, 967, 73],
        t: {
          ro: ["Cauți", "După document, semnatar sau format."],
          ru: ["Поиск", "По документу, подписанту или формату."],
          en: ["Search", "By document, signer or format."],
        },
      },
      {
        state: "10-history",
        box: [1268, 389, 282, 290],
        t: {
          ro: ["Fișierul s-a schimbat?", "Semna verifică dacă fiecare fișier s-a schimbat de când l-ai semnat."],
          ru: ["Файл менялся?", "Semna проверяет, менялся ли каждый файл после подписи."],
          en: ["Has the file changed?", "Semna checks whether each file has changed since you signed it."],
        },
      },
      {
        state: "10-history",
        box: [1667, 1366, 653, 71],
        cursor: true,
        t: {
          ro: ["Export CSV", "Istoricul nu păstrează conținutul documentelor și îl poți opri din Setări."],
          ru: ["Выгрузка в CSV", "История не хранит содержимое документов, её можно выключить в Настройках."],
          en: ["CSV export", "The history keeps no document contents, and you can turn it off in Settings."],
        },
      },
    ],
  },
  {
    id: "mac",
    icon: "mac",
    guide: "#history",
    t: { ro: "macOS", ru: "macOS", en: "macOS" },
    steps: [
      {
        state: "01-sign-empty",
        sheet: "35-settings",
        t: {
          ro: ["Spotlight, pornire și tokenul conectat", "Documentele semnate pot apărea în Spotlight, doar cu numele, data și formatul. Semna poate porni la autentificare sau se poate deschide când conectezi tokenul. Toate sunt oprite până le pornești."],
          ru: ["Spotlight, запуск и подключение токена", "Подписанные документы могут появляться в Spotlight, только имя, дата и формат. Semna может запускаться при входе или открываться при подключении токена. Всё это выключено, пока вы не включите."],
          en: ["Spotlight, startup and plugging in", "Signed documents can show in Spotlight, with only the file name, date and format. Semna can start when you log in or open when you plug in your token. All of it stays off until you turn it on."],
        },
      },
    ],
  },
  {
    id: "terminal",
    icon: "terminal",
    guide: "@guides/cli",
    t: { ro: "Terminal și AI", ru: "Терминал и ИИ", en: "Terminal and AI" },
    steps: [
      {
        term: ["semna tokens", "semna certs"],
        t: {
          ro: ["Comanda semna", "Aceleași drivere și setări ca aplicația, din Terminal. Listezi tokenurile și certificatele, cu amprenta SHA-256."],
          ru: ["Команда semna", "Те же драйверы и настройки, что у приложения, из Терминала. Выводит токены и сертификаты с отпечатком SHA-256."],
          en: ["The semna command", "The same drivers and settings as the app, from Terminal. List the tokens and certificates with their SHA-256 fingerprints."],
        },
      },
      {
        term: ["semna sign contract.pdf --stamp --ltv", "semna sign data.zip --format cades", "semna verify contract-signed.pdf"],
        t: {
          ro: ["Semnezi și verifici", "PAdES, XAdES și CAdES, cu ștampilă, marcă temporală și validare pe termen lung, plus verificarea cu rezultat JSON."],
          ru: ["Подпись и проверка", "PAdES, XAdES и CAdES со штампом, меткой времени и долгосрочной проверкой, плюс проверка с ответом в JSON."],
          en: ["Sign and verify", "PAdES, XAdES and CAdES with a stamp, a timestamp and long-term validation, plus verification with JSON output."],
        },
      },
      {
        term: ["claude mcp add semna --scope user -- /opt/homebrew/bin/semna mcp --root contracts=/Users/me/Documents/Contracts"],
        t: {
          ro: ["Server MCP pentru agenți AI", "Asistenții AI verifică documente și ți le pregătesc pentru semnare, fără acces la PIN."],
          ru: ["Сервер MCP для ИИ-агентов", "ИИ-ассистенты проверяют документы и готовят их к вашей подписи без доступа к PIN."],
          en: ["MCP server for AI agents", "AI assistants check documents and prepare them for you to sign, with no access to your PIN."],
        },
      },
      {
        term: ["echo \"alias semna='$PWD/.build/release/semna-cli'\" >> ~/.zshrc", "source ~/.zshrc && semna --version"],
        t: {
          ro: ["Alias pentru comanda semna", "Compilată din sursă, comanda se numește semna-cli. Rulează asta în dosarul semna: un alias în ~/.zshrc o face disponibilă ca semna în orice fereastră de Terminal."],
          ru: ["Алиас для команды semna", "После сборки из исходников команда называется semna-cli. Выполните это в папке semna: алиас в ~/.zshrc делает её доступной как semna в любом окне Терминала."],
          en: ["An alias for the semna command", "Built from source, the command is called semna-cli. Run this in the semna folder: an alias in ~/.zshrc makes it semna in every Terminal window."],
        },
      },
    ],
  },
];
