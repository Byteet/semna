import type { ArticleSet } from "../../types";

const CLAUDE_DESKTOP = `{
  "mcpServers": {
    "semna": {
      "command": "/opt/homebrew/bin/semna",
      "args": ["mcp", "--root", "contracts=/Users/me/Documents/Contracts"]
    }
  }
}`;
const CLAUDE_CODE = `claude mcp add semna --scope user -- /opt/homebrew/bin/semna mcp --root contracts=/Users/me/Documents/Contracts`;
const CURSOR = CLAUDE_DESKTOP;
const CODEX = `[mcp_servers.semna]
command = "/opt/homebrew/bin/semna"
args = ["mcp", "--root", "contracts=/Users/me/Documents/Contracts"]`;
const START = `semna mcp --root contracts=/Users/me/Documents/Contracts --root inbox=/Users/me/Downloads/Semna`;
const UNATTENDED = `mkdir -m 700 ~/SemnaSigned
semna certs                                        # copy the full SHA-256 of the signing certificate
security add-generic-password -s semna-pin -a token -T "$(command -v semna)" -w
semna mcp --root inbox=/Users/me/SemnaInbox \\
  --allow-unattended-signing \\
  --certificate-sha256 <64 hex characters> \\
  --output-dir /Users/me/SemnaSigned \\
  --pin-source keychain:semna-pin:token`;

const article: ArticleSet = {
  id: "mcp",
  updated: "2026-11-28",
  related: ["guides/cli", "guides/verify-signature", "guides/sign-pdf-mac", "security"],
  ro: {
    slug: "agenti-ai-mcp",
    title: "Semna pentru agenți AI: serverul MCP pentru Claude, Cursor și Codex",
    metaTitle: "Semna și agenții AI: serverul MCP pentru documente semnate",
    description:
      "Cu semna mcp, un asistent AI verifică documente semnate și îți pregătește documente de semnat în Semna, fără acces la PIN, doar în dosarele alese de tine.",
    lede:
      "`semna mcp` permite unui asistent AI (Claude, Cursor, Codex și alți clienți MCP) să verifice documente semnate și să deschidă documente în Semna pentru semnare. Implicit asistentul **nu poate semna**: tu verifici documentul și introduci PIN-ul în aplicație.",
    sections: [
      {
        id: "ce-este",
        h: "Ce este serverul MCP al Semna",
        blocks: [
          {
            t: "p",
            text: "MCP ([Model Context Protocol](https://modelcontextprotocol.io)) este un protocol prin care asistenții AI folosesc instrumente de pe calculatorul tău. Serverul Semna face parte din comanda `semna` și comunică cu asistentul local, prin intrarea și ieșirea standard, fără rețea.",
          },
          {
            t: "list",
            items: [
              "Asistentul poate **verifica** semnăturile dintr-un PDF, XAdES sau CAdES și primește verdictul.",
              "Asistentul poate **pregăti** un document pentru semnare: Semna îl deschide pe ecranul **Semnează**, iar tu decizi.",
              "Asistentul poate vedea lista certificatelor de pe token, doar date publice.",
            ],
          },
          {
            t: "p",
            text: "Ai nevoie de comanda `semna`, vezi [comanda semna](@guides/cli). Serverul folosește aceleași drivere și setări ca aplicația.",
          },
        ],
      },
      {
        id: "siguranta",
        h: "Siguranța: dosare alese, fără PIN, date minime",
        blocks: [
          {
            t: "list",
            items: [
              "**Doar dosarele tale.** Asistentul vede numai dosarele date cu `--root`. Căile absolute, `..`, `~` și legăturile simbolice care ies din dosar sunt refuzate, la fel fișierele cu mai multe nume (hard links) și fișierele peste limita de mărime.",
              "**Niciun PIN prin protocol.** Niciun instrument nu primește un PIN și niciun rezultat sau jurnal nu conține unul. Semnarea cerută de asistent trece prin aplicație, unde tu vezi documentul și tastezi PIN-ul.",
              "**Date minime.** Verificarea întoarce verdicte și numele semnatarilor, nu conținutul documentelor. Numărul personal (IDNP) și e-mailul din certificat sunt omise.",
              "**Nimic suprascris.** Copiile semnate primesc un nume nou, originalele nu se modifică.",
            ],
          },
          {
            t: "p",
            text: "Serverul scrie câte un rând pe cerere în jurnal (metoda, instrumentul, rezultatul), niciodată conținutul fișierelor, PIN-uri sau date din documente.",
          },
        ],
      },
      {
        id: "instrumente",
        h: "Instrumentele pe care le vede asistentul",
        blocks: [
          {
            t: "list",
            items: [
              "`capabilities`: numele dosarelor, limita de mărime, verdictele posibile și dacă semnarea nesupravegheată este pornită.",
              "`list_certificates`: certificatele de pe tokenul conectat, cu nume, organizație, emitent, SHA-256 și valabilitate.",
              "`verify_document`: verifică un fișier dintr-un dosar și întoarce verdictul (`valid`, `invalid`, `untrusted`, `incomplete`, `none`).",
              "`prepare_signing`: deschide fișierul în Semna și răspunde imediat că semnarea așteaptă o persoană.",
              "`sign_document`: apare doar dacă semnarea nesupravegheată a fost pornită explicit (mai jos).",
            ],
          },
          {
            t: "note",
            tone: "caution",
            text: "Ca la comanda `semna`, `\"ok\": true` înseamnă doar că apelul a rulat. Dacă documentul este semnat valabil arată câmpul `verdict`.",
          },
        ],
      },
      {
        id: "pregatire-semnare",
        h: "prepare_signing: asistentul pregătește, tu semnezi",
        blocks: [
          {
            t: "steps",
            items: [
              "Asistentul apelează `prepare_signing` pentru un fișier dintr-un dosar permis.",
              "Semna se deschide cu documentul pe ecranul **Semnează**. Un fișier care are deja semnături se deschide pe ecranul **Verifică**.",
              "Asistentul primește imediat răspunsul că documentul nu este încă semnat și că este nevoie de tine.",
              "Tu verifici documentul, alegi opțiunile, apeși **Semnează** și introduci PIN-ul.",
            ],
          },
          {
            t: "p",
            text: "Așa, nimic nu se semnează fără să vezi documentul. Este modul implicit și singurul disponibil fără setări speciale.",
          },
        ],
      },
      {
        id: "pornire",
        h: "Pornirea serverului",
        blocks: [
          {
            t: "code",
            text: START,
          },
          {
            t: "list",
            items: [
              "`--root nume=/dosar` partajează un dosar sub un nume. Se poate repeta. Nimic altceva de pe disc nu este accesibil.",
              "`--max-file-size` stabilește cel mai mare fișier citit, între 1 și 512 MiB (implicit 32).",
              "`--online-revocation` permite verificarea online a revocării (oprită implicit).",
            ],
          },
          {
            t: "p",
            text: "Serverul se oprește singur când clientul închide conexiunea. De obicei nu îl pornești de mână: îl pornește asistentul, după configurarea de mai jos.",
          },
        ],
      },
      {
        id: "configurare",
        h: "Configurarea pentru Claude, Cursor și Codex",
        blocks: [
          {
            t: "p",
            text: "Folosește calea completă a comenzii `semna` (o afli cu `command -v semna`). Homebrew pe Apple Silicon o pune în `/opt/homebrew/bin/semna`, instalarea manuală în `/usr/local/bin/semna`. Exemplele de mai jos partajează un singur dosar, `contracts`.",
          },
          {
            t: "p",
            text: "**Claude Desktop**, în fișierul `~/Library/Application Support/Claude/claude_desktop_config.json`, apoi repornește aplicația:",
          },
          { t: "code", text: CLAUDE_DESKTOP },
          { t: "p", text: "**Claude Code**, cu o singură comandă:" },
          { t: "code", text: CLAUDE_CODE },
          { t: "p", text: "**Cursor**, în `~/.cursor/mcp.json` (toate proiectele) sau `.cursor/mcp.json` (un proiect):" },
          { t: "code", text: CURSOR },
          { t: "p", text: "**Codex**, în `~/.codex/config.toml`:" },
          { t: "code", text: CODEX },
        ],
      },
      {
        id: "semnare-nesupravegheata",
        h: "Semnarea nesupravegheată (oprită implicit)",
        blocks: [
          {
            t: "p",
            text: "Pentru automatizări în care nimeni nu stă lângă token, `sign_document` poate semna cu **un singur** certificat fixat, folosind un PIN păstrat în Keychain-ul macOS. Serverul refuză să pornească dacă lipsește oricare dintre aceste patru setări:",
          },
          {
            t: "list",
            items: [
              "`--allow-unattended-signing`: acordul explicit.",
              "`--certificate-sha256`: amprenta completă a singurului certificat care are voie să semneze.",
              "`--output-dir`: un dosar existent, al tău, cu acces doar pentru tine (`0700`). Copiile semnate ajung doar aici, niciodată peste un fișier existent.",
              "`--pin-source keychain:serviciu:cont`: elementul din Keychain cu PIN-ul. Nu există altă sursă: nici argument, nici variabilă de mediu, nici fișier.",
            ],
          },
          {
            t: "steps",
            items: [
              "Dacă în dosarul de ieșire există fișierul de blocare `semna-unattended.lock`, semnarea este refuzată.",
              "Documentul este citit și verificat (în dosarul permis, fișier obișnuit, format potrivit).",
              "Tokenul este verificat: certificatul fixat trebuie să fie prezent și valabil, iar PIN-ul nu trebuie să fie blocat sau aproape blocat. PIN-ul nu a fost citit încă.",
              "PIN-ul este citit din Keychain abia acum.",
              "Se scrie fișierul de blocare, apoi PIN-ul este verificat o singură dată și documentul este semnat.",
              "La succes, copia semnată este salvată și blocarea este ștearsă. La un PIN greșit sau la orice eroare, blocarea rămâne, cu motivul (niciodată PIN-ul), până când o persoană verifică tokenul și o șterge.",
            ],
          },
          { t: "code", text: UNATTENDED },
          {
            t: "note",
            tone: "caution",
            text: "Oricine poate porni `semna mcp` cu aceste setări sub contul tău poate semna cu acel certificat. Folosește semnarea nesupravegheată doar pe calculatoare dedicate și pentru procese pe care le controlezi.",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Poate asistentul AI să semneze fără mine?",
        a: "Nu, implicit. Asistentul poate doar deschide documentul în Semna, iar tu îl verifici și introduci PIN-ul. Semnarea nesupravegheată există doar dacă o pornești explicit, cu patru setări.",
      },
      {
        q: "Ajunge PIN-ul meu la asistent?",
        a: "Nu. Niciun instrument nu primește PIN-ul și niciun răspuns nu îl conține. PIN-ul îl tastezi în Semna sau, pentru semnarea nesupravegheată, este citit din Keychain de semna.",
      },
      {
        q: "Ce fișiere vede asistentul?",
        a: "Doar fișierele din dosarele date cu `--root`. Restul discului nu este accesibil, iar verificarea nu trimite conținutul documentelor.",
      },
    ],
  },
  ru: {
    slug: "ii-agenty-mcp",
    title: "Semna для ИИ-агентов: сервер MCP для Claude, Cursor и Codex",
    metaTitle: "Semna и ИИ-агенты: сервер MCP для подписанных документов",
    description:
      "С semna mcp ИИ-ассистент проверяет подписанные документы и готовит документы к подписи в Semna, без доступа к PIN и только к папкам, которые вы выбрали.",
    lede:
      "`semna mcp` позволяет ИИ-ассистенту (Claude, Cursor, Codex и другим клиентам MCP) проверять подписанные документы и открывать документы в Semna для подписи. По умолчанию ассистент **не может подписывать**: документ проверяете и PIN вводите вы, в приложении.",
    sections: [
      {
        id: "chto-eto",
        h: "Что такое сервер MCP в Semna",
        blocks: [
          {
            t: "p",
            text: "MCP ([Model Context Protocol](https://modelcontextprotocol.io)) это протокол, через который ИИ-ассистенты пользуются инструментами на вашем компьютере. Сервер Semna входит в команду `semna` и общается с ассистентом локально, через стандартный ввод и вывод, без сети.",
          },
          {
            t: "list",
            items: [
              "Ассистент может **проверять** подписи в PDF, XAdES или CAdES и получать вердикт.",
              "Ассистент может **подготовить** документ к подписи: Semna открывает его на экране **Подписать**, а решаете вы.",
              "Ассистент может видеть список сертификатов на токене, только открытые данные.",
            ],
          },
          {
            t: "p",
            text: "Нужна команда `semna`, см. [команда semna](@guides/cli). Сервер использует те же драйверы и настройки, что и приложение.",
          },
        ],
      },
      {
        id: "bezopasnost",
        h: "Безопасность: выбранные папки, без PIN, минимум данных",
        blocks: [
          {
            t: "list",
            items: [
              "**Только ваши папки.** Ассистент видит лишь папки, заданные через `--root`. Абсолютные пути, `..`, `~` и символические ссылки за пределы папки отклоняются, как и файлы с несколькими именами (жёсткие ссылки) и файлы больше лимита.",
              "**Никакого PIN в протоколе.** Ни один инструмент не принимает PIN, и ни один ответ или журнал его не содержит. Подпись по просьбе ассистента идёт через приложение, где вы видите документ и вводите PIN.",
              "**Минимум данных.** Проверка возвращает вердикты и имена подписантов, а не содержимое документов. Личный номер (IDNP) и e-mail из сертификата не передаются.",
              "**Ничего не перезаписывается.** Подписанные копии получают новое имя, оригиналы не меняются.",
            ],
          },
          {
            t: "p",
            text: "Сервер пишет в журнал одну строку на запрос (метод, инструмент, результат) и никогда не пишет содержимое файлов, PIN или данные документов.",
          },
        ],
      },
      {
        id: "instrumenty",
        h: "Инструменты, которые видит ассистент",
        blocks: [
          {
            t: "list",
            items: [
              "`capabilities`: имена папок, лимит размера, возможные вердикты и включена ли подпись без участия человека.",
              "`list_certificates`: сертификаты на подключённом токене с именем, организацией, издателем, SHA-256 и сроком действия.",
              "`verify_document`: проверяет файл из папки и возвращает вердикт (`valid`, `invalid`, `untrusted`, `incomplete`, `none`).",
              "`prepare_signing`: открывает файл в Semna и сразу отвечает, что подпись ждёт человека.",
              "`sign_document`: появляется, только если подпись без участия человека явно включена (ниже).",
            ],
          },
          {
            t: "note",
            tone: "caution",
            text: "Как и у команды `semna`, `\"ok\": true` означает только, что вызов выполнился. Действительна ли подпись, показывает поле `verdict`.",
          },
        ],
      },
      {
        id: "podgotovka-podpisi",
        h: "prepare_signing: ассистент готовит, подписываете вы",
        blocks: [
          {
            t: "steps",
            items: [
              "Ассистент вызывает `prepare_signing` для файла из разрешённой папки.",
              "Semna открывается с документом на экране **Подписать**. Файл, в котором уже есть подписи, открывается на экране **Проверить**.",
              "Ассистент сразу получает ответ, что документ ещё не подписан и нужны вы.",
              "Вы проверяете документ, выбираете параметры, нажимаете **Подписать** и вводите PIN.",
            ],
          },
          {
            t: "p",
            text: "Так ничего не подписывается без вашего взгляда на документ. Это режим по умолчанию и единственный, доступный без особых настроек.",
          },
        ],
      },
      {
        id: "zapusk",
        h: "Запуск сервера",
        blocks: [
          {
            t: "code",
            text: START,
          },
          {
            t: "list",
            items: [
              "`--root имя=/папка` открывает папку под именем. Можно повторять. Больше ничего на диске недоступно.",
              "`--max-file-size` задаёт самый большой читаемый файл, от 1 до 512 МиБ (по умолчанию 32).",
              "`--online-revocation` разрешает онлайн-проверку отзыва (по умолчанию выключена).",
            ],
          },
          {
            t: "p",
            text: "Сервер завершается сам, когда клиент закрывает соединение. Обычно его не запускают вручную: его запускает ассистент по настройке ниже.",
          },
        ],
      },
      {
        id: "nastrojka",
        h: "Настройка для Claude, Cursor и Codex",
        blocks: [
          {
            t: "p",
            text: "Указывайте полный путь к команде `semna` (его покажет `command -v semna`). Homebrew на Apple Silicon ставит её в `/opt/homebrew/bin/semna`, ручная установка в `/usr/local/bin/semna`. Примеры ниже открывают одну папку, `contracts`.",
          },
          {
            t: "p",
            text: "**Claude Desktop**, в файле `~/Library/Application Support/Claude/claude_desktop_config.json`, затем перезапустите приложение:",
          },
          { t: "code", text: CLAUDE_DESKTOP },
          { t: "p", text: "**Claude Code**, одной командой:" },
          { t: "code", text: CLAUDE_CODE },
          { t: "p", text: "**Cursor**, в `~/.cursor/mcp.json` (все проекты) или `.cursor/mcp.json` (один проект):" },
          { t: "code", text: CURSOR },
          { t: "p", text: "**Codex**, в `~/.codex/config.toml`:" },
          { t: "code", text: CODEX },
        ],
      },
      {
        id: "podpis-bez-cheloveka",
        h: "Подпись без участия человека (выключена по умолчанию)",
        blocks: [
          {
            t: "p",
            text: "Для автоматизации, где у токена никого нет, `sign_document` может подписывать **одним** закреплённым сертификатом, с PIN из Связки ключей macOS. Сервер не запустится, если не задана хотя бы одна из четырёх настроек:",
          },
          {
            t: "list",
            items: [
              "`--allow-unattended-signing`: явное согласие.",
              "`--certificate-sha256`: полный отпечаток единственного сертификата, которому разрешено подписывать.",
              "`--output-dir`: существующая папка, принадлежащая вам, с доступом только для вас (`0700`). Подписанные копии попадают только сюда и никогда поверх существующего файла.",
              "`--pin-source keychain:служба:учётная-запись`: элемент Связки ключей с PIN. Другого источника нет: ни аргумента, ни переменной окружения, ни файла.",
            ],
          },
          {
            t: "steps",
            items: [
              "Если в выходной папке есть файл блокировки `semna-unattended.lock`, подпись отклоняется.",
              "Документ читается и проверяется (в разрешённой папке, обычный файл, подходящий формат).",
              "Проверяется токен: закреплённый сертификат должен быть на месте и действителен, а PIN не должен быть заблокирован или близок к блокировке. PIN ещё не прочитан.",
              "PIN читается из Связки ключей только сейчас.",
              "Записывается файл блокировки, затем PIN проверяется один раз и документ подписывается.",
              "При успехе подписанная копия сохраняется, а блокировка снимается. При неверном PIN или любой ошибке блокировка остаётся, с причиной (никогда не с PIN), пока человек не проверит токен и не удалит её.",
            ],
          },
          { t: "code", text: UNATTENDED },
          {
            t: "note",
            tone: "caution",
            text: "Любой, кто может запустить `semna mcp` с этими настройками под вашей учётной записью, может подписывать этим сертификатом. Используйте подпись без участия человека только на выделенных компьютерах и в процессах, которые вы контролируете.",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Может ли ИИ-ассистент подписать без меня?",
        a: "По умолчанию нет. Ассистент может только открыть документ в Semna, а проверяете его и вводите PIN вы. Подпись без участия человека есть, только если вы явно включите её четырьмя настройками.",
      },
      {
        q: "Попадает ли мой PIN к ассистенту?",
        a: "Нет. Ни один инструмент не принимает PIN, и ни один ответ его не содержит. PIN вы вводите в Semna, а для подписи без участия человека semna читает его из Связки ключей.",
      },
      {
        q: "Какие файлы видит ассистент?",
        a: "Только файлы из папок, заданных через `--root`. Остальной диск недоступен, а проверка не передаёт содержимое документов.",
      },
    ],
  },
  en: {
    slug: "ai-agents-mcp",
    title: "Semna for AI agents: the MCP server for Claude, Cursor and Codex",
    metaTitle: "Semna for AI agents: the MCP server for signed documents",
    description:
      "With semna mcp, an AI assistant checks signed documents and prepares documents for you to sign in Semna, without your PIN and only in folders you choose.",
    lede:
      "`semna mcp` lets an AI assistant (Claude, Cursor, Codex and other MCP clients) check signed documents and open documents in Semna for signing. By default the assistant **cannot sign**: you review the document and enter your PIN in the app.",
    sections: [
      {
        id: "what-it-is",
        h: "What Semna's MCP server is",
        blocks: [
          {
            t: "p",
            text: "MCP ([Model Context Protocol](https://modelcontextprotocol.io)) is how AI assistants use tools on your computer. Semna's server is part of the `semna` command and talks to the assistant locally, over standard input and output, with no network.",
          },
          {
            t: "list",
            items: [
              "The assistant can **verify** the signatures in a PDF, XAdES or CAdES file and gets the verdict.",
              "The assistant can **prepare** a document for signing: Semna opens it on the **Sign** screen, and you decide.",
              "The assistant can list the certificates on your token, public data only.",
            ],
          },
          {
            t: "p",
            text: "You need the `semna` command, see [the semna command line tool](@guides/cli). The server uses the same drivers and settings as the app.",
          },
        ],
      },
      {
        id: "safety",
        h: "Safety: your folders only, no PIN, minimal data",
        blocks: [
          {
            t: "list",
            items: [
              "**Your folders only.** The assistant sees only the folders given with `--root`. Absolute paths, `..`, `~` and symbolic links pointing outside are refused, and so are files with more than one name (hard links) and files over the size limit.",
              "**No PIN crosses the protocol.** No tool takes a PIN, and no result or log line carries one. Signing the assistant asks for goes through the app, where you see the document and type the PIN.",
              "**Minimal data out.** Verification returns verdicts and signer names, not document contents. The personal number (IDNP) and e-mail in a certificate are left out.",
              "**Nothing is overwritten.** Signed copies get a new name, and originals are never modified.",
            ],
          },
          {
            t: "p",
            text: "The server logs one line per request (method, tool, outcome), never file contents, PINs or document data.",
          },
        ],
      },
      {
        id: "tools",
        h: "The tools the assistant sees",
        blocks: [
          {
            t: "list",
            items: [
              "`capabilities`: the folder names, the size limit, the possible verdicts, and whether unattended signing is on.",
              "`list_certificates`: the certificates on the connected token, with name, organization, issuer, SHA-256 and validity.",
              "`verify_document`: checks a file in a shared folder and returns the verdict (`valid`, `invalid`, `untrusted`, `incomplete`, `none`).",
              "`prepare_signing`: opens the file in Semna and answers at once that signing is waiting for a person.",
              "`sign_document`: only listed when unattended signing has been turned on explicitly (below).",
            ],
          },
          {
            t: "note",
            tone: "caution",
            text: "As with the `semna` command, `\"ok\": true` only means the call ran. Whether a document is validly signed is in `verdict`.",
          },
        ],
      },
      {
        id: "prepare-signing",
        h: "prepare_signing: the assistant prepares, you sign",
        blocks: [
          {
            t: "steps",
            items: [
              "The assistant calls `prepare_signing` for a file in a shared folder.",
              "Semna opens with the document on the **Sign** screen. A file that already carries signatures opens on the **Verify** screen instead.",
              "The assistant gets an immediate answer that the document is not signed yet and that you are needed.",
              "You review the document, choose the options, press **Sign** and enter your PIN.",
            ],
          },
          {
            t: "p",
            text: "Nothing gets signed without you seeing the document. This is the default, and the only mode available without special settings.",
          },
        ],
      },
      {
        id: "start",
        h: "Starting the server",
        blocks: [
          {
            t: "code",
            text: START,
          },
          {
            t: "list",
            items: [
              "`--root name=/folder` shares a folder under a name. Repeat it for more folders. Nothing else on disk is reachable.",
              "`--max-file-size` sets the largest file read, from 1 to 512 MiB (default 32).",
              "`--online-revocation` lets verification check revocation online (off by default).",
            ],
          },
          {
            t: "p",
            text: "The server exits when the client closes the connection. You rarely start it by hand: the assistant starts it, after the setup below.",
          },
        ],
      },
      {
        id: "setup",
        h: "Setting it up in Claude, Cursor and Codex",
        blocks: [
          {
            t: "p",
            text: "Use the full path of the `semna` command (`command -v semna` shows it). Homebrew on Apple Silicon puts it in `/opt/homebrew/bin/semna`, manual installs in `/usr/local/bin/semna`. The examples share one folder, `contracts`.",
          },
          {
            t: "p",
            text: "**Claude Desktop**, in `~/Library/Application Support/Claude/claude_desktop_config.json`, then restart the app:",
          },
          { t: "code", text: CLAUDE_DESKTOP },
          { t: "p", text: "**Claude Code**, with one command:" },
          { t: "code", text: CLAUDE_CODE },
          { t: "p", text: "**Cursor**, in `~/.cursor/mcp.json` (all projects) or `.cursor/mcp.json` (one project):" },
          { t: "code", text: CURSOR },
          { t: "p", text: "**Codex**, in `~/.codex/config.toml`:" },
          { t: "code", text: CODEX },
        ],
      },
      {
        id: "unattended-signing",
        h: "Unattended signing (off by default)",
        blocks: [
          {
            t: "p",
            text: "For automation where no person is at the token, `sign_document` can sign with **one** pinned certificate, using a PIN kept in the macOS Keychain. The server refuses to start unless all four of these settings are given:",
          },
          {
            t: "list",
            items: [
              "`--allow-unattended-signing`: the explicit opt-in.",
              "`--certificate-sha256`: the full fingerprint of the only certificate allowed to sign.",
              "`--output-dir`: an existing folder you own, with access for you only (`0700`). Signed copies go only here, and never over an existing file.",
              "`--pin-source keychain:service:account`: the Keychain item that holds the PIN. There is no other PIN source: no argument, no environment variable, no file.",
            ],
          },
          {
            t: "steps",
            items: [
              "If the lock file `semna-unattended.lock` exists in the output folder, signing is refused.",
              "The document is read and checked (inside a shared folder, a regular file, a fitting format).",
              "The token is checked: the pinned certificate must be present and valid, and the PIN must not be locked or close to it. The PIN has not been read yet.",
              "The PIN is read from the Keychain, at this moment only.",
              "The lock file is written, then the PIN is checked with one login and the document is signed.",
              "On success the signed copy is saved and the lock is removed. On a wrong PIN or any failure, the lock stays, with the reason (never the PIN), until a person checks the token and deletes it.",
            ],
          },
          { t: "code", text: UNATTENDED },
          {
            t: "note",
            tone: "caution",
            text: "Anyone who can start `semna mcp` with these settings as your user can sign with that certificate. Keep unattended signing for dedicated machines and processes you control.",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Can the AI assistant sign without me?",
        a: "Not by default. The assistant can only open the document in Semna, and you review it and enter your PIN. Unattended signing exists only if you turn it on explicitly, with four settings.",
      },
      {
        q: "Does my PIN reach the assistant?",
        a: "No. No tool takes a PIN, and no answer carries one. You type the PIN in Semna, or for unattended signing semna reads it from the Keychain.",
      },
      {
        q: "Which files can the assistant see?",
        a: "Only the files in the folders given with `--root`. The rest of the disk is out of reach, and verification does not send document contents.",
      },
    ],
  },
};

export default article;
