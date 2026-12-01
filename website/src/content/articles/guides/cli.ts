import type { ArticleSet } from "../../types";

const article: ArticleSet = {
  id: "cli",
  updated: "2026-11-28",
  related: ["guides/mcp", "guides/install-mac", "guides/sign-pdf-mac", "guides/verify-signature", "drivers"],
  ro: {
    slug: "linie-de-comanda-semna",
    title: "Comanda semna: semnare și verificare din Terminal pe Mac",
    metaTitle: "Comanda semna: semnezi cu tokenul USB din Terminal pe Mac",
    description:
      "Comanda semna semnează PDF, XAdES și CAdES cu tokenul STISC din Terminal, verifică semnături și criptează fișiere, cu același cod ca aplicația Semna.",
    lede:
      "`semna` este instrumentul de linie de comandă al Semna: semnează, verifică, criptează și decriptează documente cu tokenul USB STISC direct din Terminal, cu același cod ca aplicația. Funcționează pe macOS 15 sau mai nou, pe Mac-uri cu Apple Silicon și Intel.",
    howTo: true,
    sections: [
      {
        id: "ce-face",
        h: "Ce face comanda semna",
        blocks: [
          {
            t: "p",
            text: "Comanda folosește aceleași drivere, același server de marcă temporală și aceleași reguli ca aplicația Semna. Este utilă pentru scripturi, pentru multe fișiere deodată și pentru cine lucrează des în Terminal.",
          },
          {
            t: "list",
            items: [
              "`semna drivers` arată driverele de token găsite și dacă se încarcă.",
              "`semna tokens` și `semna certs` listează tokenurile conectate și certificatele, cu amprenta SHA-256.",
              "`semna sign` semnează un PDF (PAdES) sau orice alt fișier (XAdES sau CAdES).",
              "`semna verify` verifică un PDF semnat, un fișier XAdES `.xml` sau CAdES `.p7s` și `.p7m`.",
              "`semna encrypt` și `semna decrypt` criptează cu o parolă sau pentru un certificat și decriptează cu parola sau cu tokenul.",
              "`semna export-cert` salvează un certificat de pe token, iar `semna mcp` pornește serverul pentru asistenți AI.",
            ],
          },
          {
            t: "p",
            text: "Ai nevoie de driverul PKCS#11 al tokenului, instalat de la producător sau de la STISC, exact ca pentru aplicație. Vezi [driverele pentru tokenuri pe Mac](@drivers).",
          },
        ],
      },
      {
        id: "instalare",
        h: "Instalare: vine odată cu prima versiune",
        blocks: [
          {
            t: "note",
            tone: "info",
            text: "Arhiva descărcabilă și instalarea cu Homebrew (`brew install byteet/tap/semna`) vin odată cu prima versiune publicată a Semna. Până atunci, dezvoltatorii pot compila comanda din codul sursă.",
          },
          {
            t: "p",
            text: "Pentru compilare ai nevoie de Xcode sau de instrumentele de linie de comandă Swift. Produsul se numește `semna-cli`, ca să nu se confunde cu aplicația `Semna` pe un disc care nu face diferența între majuscule și minuscule.",
          },
          {
            t: "steps",
            items: [
              "Descarcă codul sursă: `git clone https://github.com/Byteet/semna.git` și intră în dosarul `semna`.",
              "Compilează: `swift build -c release --product semna-cli`.",
              "Copiază rezultatul într-un dosar din `PATH`, sub numele `semna`: `sudo install -m 755 .build/release/semna-cli /usr/local/bin/semna`.",
              "Verifică instalarea: `semna --version`.",
            ],
          },
          {
            t: "code",
            text: "git clone https://github.com/Byteet/semna.git\ncd semna\nswift build -c release --product semna-cli\nsudo install -m 755 .build/release/semna-cli /usr/local/bin/semna\nsemna --version",
          },
          {
            t: "p",
            text: "Fără `sudo`, poți folosi un alias. Rulează comenzile de mai jos în dosarul `semna`: comanda `semna` va porni `semna-cli` din dosarul unde ai compilat. Aliasul funcționează doar în Terminal, așa că pentru serverul MCP folosește calea completă a fișierului.",
          },
          {
            t: "code",
            text: "echo \"alias semna='$PWD/.build/release/semna-cli'\" >> ~/.zshrc\nsource ~/.zshrc\nsemna --version",
          },
        ],
      },
      {
        id: "primii-pasi",
        h: "Primii pași: driver, token, certificat, semnătură",
        blocks: [
          {
            t: "code",
            text: "semna drivers                    # driverele instalate și dacă se încarcă\nsemna tokens                     # tokenurile conectate\nsemna certs                      # certificatele, cu SHA-256\nsemna sign contract.pdf          # PAdES cu marcă temporală, salvat ca contract-signed.pdf\nsemna verify contract-signed.pdf",
          },
          {
            t: "p",
            text: "PIN-ul este cerut în Terminal, fără să apară pe ecran. Fiecare comandă acceptă `--json` pentru un rezultat citibil de programe și `--help` pentru ajutor.",
          },
        ],
      },
      {
        id: "semnare",
        h: "Semnare: PDF, XAdES și CAdES",
        blocks: [
          {
            t: "code",
            text: "semna sign report.pdf                                   # PAdES-T: report-signed.pdf\nsemna sign report.pdf --stamp --reason \"Aprobat\" --location \"Chișinău\"\nsemna sign report.pdf --stamp --page 3 --ltv            # ștampilă pe pagina 3, PAdES-LT\nsemna sign invoice.xml                                  # XAdES detașat: invoice-signature.xml\nsemna sign data.zip --format cades                      # CAdES detașat: data.zip.p7s\nsemna sign data.zip --format cades --enveloping         # CAdES atașat: data.zip.p7m",
          },
          {
            t: "list",
            items: [
              "Formatul implicit este PAdES pentru PDF și XAdES pentru orice alt fișier, ca în aplicație. Îl schimbi cu `--format pades`, `xades` sau `cades`.",
              "Certificatul îl alegi cu `--cert` și amprenta SHA-256 din `semna certs` (întreagă sau primele 8 caractere, dacă sunt unice). Dacă tokenurile conectate au un singur certificat de semnare, nu trebuie ales.",
              "Fiecare semnătură primește marcă temporală. `--no-timestamp` o oprește, iar `--tsa` alege alt server.",
              "`--stamp` pune o ștampilă vizibilă în colțul din dreapta jos al paginii 1 (sau al paginii din `--page`). `--ltv` adaugă datele de validare pe termen lung.",
            ],
          },
          {
            t: "p",
            text: "Fișierul semnat primește numele propus de aplicație, lângă original (`report-signed.pdf`, `data.zip.p7s`). **Un fișier existent nu este suprascris niciodată.** Un PIN greșit oprește comanda fără să scrie nimic și nu se reîncearcă automat, deci un script nu poate bloca tokenul.",
          },
        ],
      },
      {
        id: "verificare",
        h: "Verificarea unei semnături din Terminal",
        blocks: [
          {
            t: "code",
            text: "semna verify contract-signed.pdf\nsemna verify invoice-signature.xml --original ~/Documents/invoices/\nsemna verify data.zip.p7s --original data.zip\nsemna verify contract-signed.pdf --online-revocation --json",
          },
          {
            t: "p",
            text: "Rezultatul este un verdict: `valid` când toate semnăturile sunt intacte și certificatele țin de lista de încredere a Moldovei, `invalid` când o semnătură nu mai corespunde fișierului, `untrusted` când certificatul sau marca temporală nu sunt de încredere, `incomplete` când lipsește fișierul semnat și `none` când nu există semnătură.",
          },
          {
            t: "note",
            tone: "caution",
            text: "În rezultatul JSON, `\"ok\": true` înseamnă doar că verificarea a rulat. Ca să știi dacă documentul este semnat valabil, citește `verdict` (sau `valid`).",
          },
          {
            t: "p",
            text: "O semnătură detașată se verifică împreună cu fișierul semnat, căutat lângă semnătură sau indicat cu `--original`. Revocarea se verifică online doar cu `--online-revocation`.",
          },
        ],
      },
      {
        id: "criptare",
        h: "Criptare și decriptare",
        blocks: [
          {
            t: "code",
            text: "semna encrypt offer.pdf offer.pdf.p7m --cert colleague.cer     # doar tokenul colegului îl deschide\nsemna decrypt offer.pdf.p7m offer.pdf                          # cu tokenul tău, cere PIN-ul\nsemna encrypt notes.txt notes.txt.symmetric.p7m                # cere o parolă de două ori",
          },
          {
            t: "p",
            text: "Fișierele decriptate se scriu cu acces doar pentru tine. Formatul cu parolă al MoldSign nu are un control de autenticitate, așa că o parolă greșită este semnalată aproape mereu, dar nu cu certitudine.",
          },
        ],
      },
      {
        id: "pin-in-scripturi",
        h: "PIN-ul în scripturi",
        blocks: [
          {
            t: "list",
            items: [
              "În Terminal, PIN-ul se tastează fără să apară pe ecran.",
              "Într-un script, PIN-ul vine pe intrarea standard cu `--pin-stdin` (pentru parole, `--password-stdin`). Se citește doar primul rând.",
              "PIN-ul nu este acceptat niciodată ca argument sau din variabile de mediu, pentru că acestea sunt vizibile altor programe.",
              "Fără Terminal și fără `--pin-stdin`, comanda se oprește în loc să ghicească.",
            ],
          },
          {
            t: "code",
            text: "# PIN-ul păstrat în Keychain-ul macOS:\nsecurity find-generic-password -s semna-pin -a token -w | semna sign report.pdf --pin-stdin --json",
          },
        ],
      },
      {
        id: "drivere-setari",
        h: "Drivere și setările aplicației",
        blocks: [
          {
            t: "p",
            text: "Comanda folosește aceleași drivere ca aplicația: dosarul ales în setări, apoi locurile oficiale de instalare și driverele adăugate manual. Citește și serverul de marcă temporală, motivul, locația și algoritmul din setările aplicației, dar nu le modifică niciodată.",
          },
          {
            t: "list",
            items: [
              "`--driver /cale/libdriver.dylib` folosește exact acel driver și sare peste căutare.",
              "`--no-app-settings` ignoră setările aplicației.",
            ],
          },
        ],
      },
      {
        id: "coduri-iesire",
        h: "Codurile de ieșire",
        blocks: [
          {
            t: "list",
            items: [
              "**0** succes. La `verify`, toate semnăturile sunt valabile.",
              "**1** eroare de utilizare sau de fișier, inclusiv refuzul de a suprascrie.",
              "**2** la `verify`, verdictul este `invalid`, `untrusted`, `incomplete` sau `none`.",
              "**3** PIN sau parolă greșită. Nu se reîncearcă.",
              "**4** PIN-ul (sau PUK-ul) este blocat. Îl deblochezi cu PUK în aplicația Semna.",
              "**5** lipsește driverul, tokenul sau certificatul.",
              "**6** serverul de marcă temporală sau de revocare nu răspunde. Nu s-a scris nimic.",
              "**7** certificatul a expirat, a fost revocat sau nu este pentru această operație.",
            ],
          },
          {
            t: "p",
            text: "Pentru asistenți AI care lucrează cu documente semnate, vezi [Semna pentru agenți AI: serverul MCP](@guides/mcp).",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Pot descărca deja comanda semna?",
        a: "Încă nu. Arhiva și Homebrew vin odată cu prima versiune publicată. Până atunci o poți compila din codul sursă de pe GitHub.",
      },
      {
        q: "Funcționează pe Mac cu Intel?",
        a: "Da. Comanda rulează pe macOS 15 sau mai nou, pe Apple Silicon și pe Intel, ca aplicația.",
      },
      {
        q: "Poate un script să-mi blocheze tokenul?",
        a: "Nu din greșeală. La un PIN greșit comanda se oprește imediat și nimic nu reîncearcă automat.",
      },
    ],
  },
  ru: {
    slug: "komandnaya-stroka-semna",
    title: "Команда semna: подпись и проверка из Терминала на Mac",
    metaTitle: "Команда semna: подпись USB-токеном из Терминала на Mac",
    description:
      "Утилита командной строки semna подписывает PDF, XAdES и CAdES токеном STISC из Терминала, проверяет подписи и шифрует файлы тем же кодом, что и приложение.",
    lede:
      "`semna` это утилита командной строки Semna: она подписывает, проверяет, шифрует и расшифровывает документы USB-токеном STISC прямо из Терминала, тем же кодом, что и приложение. Работает на macOS 15 и новее, на Mac с Apple Silicon и Intel.",
    howTo: true,
    sections: [
      {
        id: "chto-delaet",
        h: "Что умеет команда semna",
        blocks: [
          {
            t: "p",
            text: "Команда использует те же драйверы, тот же сервер меток времени и те же правила, что и приложение Semna. Она удобна для скриптов, для большого числа файлов и для тех, кто много работает в Терминале.",
          },
          {
            t: "list",
            items: [
              "`semna drivers` показывает найденные драйверы токенов и загружаются ли они.",
              "`semna tokens` и `semna certs` выводят подключённые токены и сертификаты с отпечатком SHA-256.",
              "`semna sign` подписывает PDF (PAdES) или любой другой файл (XAdES или CAdES).",
              "`semna verify` проверяет подписанный PDF, файл XAdES `.xml` или CAdES `.p7s` и `.p7m`.",
              "`semna encrypt` и `semna decrypt` шифруют паролем или для сертификата и расшифровывают паролем или токеном.",
              "`semna export-cert` сохраняет сертификат с токена, а `semna mcp` запускает сервер для ИИ-ассистентов.",
            ],
          },
          {
            t: "p",
            text: "Нужен драйвер PKCS#11 вашего токена от производителя или STISC, как и для приложения. См. [драйверы токенов для Mac](@drivers).",
          },
        ],
      },
      {
        id: "ustanovka",
        h: "Установка: появится с первым выпуском",
        blocks: [
          {
            t: "note",
            tone: "info",
            text: "Архив для скачивания и установка через Homebrew (`brew install byteet/tap/semna`) появятся вместе с первым опубликованным выпуском Semna. До тех пор разработчики могут собрать команду из исходного кода.",
          },
          {
            t: "p",
            text: "Для сборки нужен Xcode или инструменты командной строки Swift. Продукт называется `semna-cli`, чтобы не путаться с приложением `Semna` на диске, где регистр букв не различается.",
          },
          {
            t: "steps",
            items: [
              "Скачайте исходный код: `git clone https://github.com/Byteet/semna.git` и перейдите в папку `semna`.",
              "Соберите: `swift build -c release --product semna-cli`.",
              "Скопируйте результат в папку из `PATH` под именем `semna`: `sudo install -m 755 .build/release/semna-cli /usr/local/bin/semna`.",
              "Проверьте установку: `semna --version`.",
            ],
          },
          {
            t: "code",
            text: "git clone https://github.com/Byteet/semna.git\ncd semna\nswift build -c release --product semna-cli\nsudo install -m 755 .build/release/semna-cli /usr/local/bin/semna\nsemna --version",
          },
          {
            t: "p",
            text: "Без `sudo` можно обойтись алиасом. Выполните команды ниже в папке `semna`: команда `semna` будет запускать `semna-cli` из папки сборки. Алиас работает только в Терминале, поэтому для сервера MCP указывайте полный путь к файлу.",
          },
          {
            t: "code",
            text: "echo \"alias semna='$PWD/.build/release/semna-cli'\" >> ~/.zshrc\nsource ~/.zshrc\nsemna --version",
          },
        ],
      },
      {
        id: "pervye-shagi",
        h: "Первые шаги: драйвер, токен, сертификат, подпись",
        blocks: [
          {
            t: "code",
            text: "semna drivers                    # установленные драйверы и загружаются ли они\nsemna tokens                     # подключённые токены\nsemna certs                      # сертификаты с SHA-256\nsemna sign contract.pdf          # PAdES с меткой времени, сохраняется как contract-signed.pdf\nsemna verify contract-signed.pdf",
          },
          {
            t: "p",
            text: "PIN запрашивается в Терминале и не отображается на экране. Каждая команда принимает `--json` для машиночитаемого вывода и `--help` для справки.",
          },
        ],
      },
      {
        id: "podpis",
        h: "Подпись: PDF, XAdES и CAdES",
        blocks: [
          {
            t: "code",
            text: "semna sign report.pdf                                   # PAdES-T: report-signed.pdf\nsemna sign report.pdf --stamp --reason \"Согласовано\" --location \"Кишинёв\"\nsemna sign report.pdf --stamp --page 3 --ltv            # штамп на странице 3, PAdES-LT\nsemna sign invoice.xml                                  # XAdES, отдельная подпись: invoice-signature.xml\nsemna sign data.zip --format cades                      # CAdES, отдельная подпись: data.zip.p7s\nsemna sign data.zip --format cades --enveloping         # CAdES, присоединённая: data.zip.p7m",
          },
          {
            t: "list",
            items: [
              "По умолчанию PDF получает PAdES, а любой другой файл XAdES, как в приложении. Формат меняется через `--format pades`, `xades` или `cades`.",
              "Сертификат выбирается через `--cert` по отпечатку SHA-256 из `semna certs` (полностью или первые 8 символов, если они уникальны). Если на подключённых токенах один сертификат для подписи, выбирать его не нужно.",
              "Каждая подпись получает метку времени. `--no-timestamp` её отключает, а `--tsa` задаёт другой сервер.",
              "`--stamp` ставит видимый штамп в правом нижнем углу страницы 1 (или страницы из `--page`). `--ltv` добавляет данные долгосрочной проверки.",
            ],
          },
          {
            t: "p",
            text: "Подписанный файл получает имя, которое предложило бы приложение, рядом с оригиналом (`report-signed.pdf`, `data.zip.p7s`). **Существующий файл никогда не перезаписывается.** Неверный PIN останавливает команду, ничего не записав, и повторной попытки нет, поэтому скрипт не может заблокировать токен.",
          },
        ],
      },
      {
        id: "proverka",
        h: "Проверка подписи из Терминала",
        blocks: [
          {
            t: "code",
            text: "semna verify contract-signed.pdf\nsemna verify invoice-signature.xml --original ~/Documents/invoices/\nsemna verify data.zip.p7s --original data.zip\nsemna verify contract-signed.pdf --online-revocation --json",
          },
          {
            t: "p",
            text: "Результат это вердикт: `valid`, если все подписи целы и сертификаты восходят к списку доверия Молдовы, `invalid`, если подпись не совпадает с файлом, `untrusted`, если сертификату или метке времени нельзя доверять, `incomplete`, если нет подписанного файла, и `none`, если подписи нет.",
          },
          {
            t: "note",
            tone: "caution",
            text: "В выводе JSON `\"ok\": true` означает только, что проверка выполнилась. Действительна ли подпись, смотрите в поле `verdict` (или `valid`).",
          },
          {
            t: "p",
            text: "Отдельная подпись проверяется вместе с подписанным файлом, который ищется рядом с подписью или указывается через `--original`. Отзыв проверяется онлайн только с `--online-revocation`.",
          },
        ],
      },
      {
        id: "shifrovanie",
        h: "Шифрование и расшифровка",
        blocks: [
          {
            t: "code",
            text: "semna encrypt offer.pdf offer.pdf.p7m --cert colleague.cer     # откроет только токен коллеги\nsemna decrypt offer.pdf.p7m offer.pdf                          # вашим токеном, с запросом PIN\nsemna encrypt notes.txt notes.txt.symmetric.p7m                # дважды спросит пароль",
          },
          {
            t: "p",
            text: "Расшифрованные файлы доступны только вам. В формате MoldSign с паролем нет проверки подлинности, поэтому неверный пароль распознаётся почти всегда, но не со стопроцентной уверенностью.",
          },
        ],
      },
      {
        id: "pin-v-skriptah",
        h: "PIN в скриптах",
        blocks: [
          {
            t: "list",
            items: [
              "В Терминале PIN вводится без отображения на экране.",
              "В скрипте PIN передаётся на стандартный ввод с `--pin-stdin` (для паролей `--password-stdin`). Читается только первая строка.",
              "PIN никогда не принимается как аргумент или из переменной окружения, потому что их видят другие программы.",
              "Без Терминала и без `--pin-stdin` команда останавливается, а не угадывает.",
            ],
          },
          {
            t: "code",
            text: "# PIN хранится в Связке ключей macOS:\nsecurity find-generic-password -s semna-pin -a token -w | semna sign report.pdf --pin-stdin --json",
          },
        ],
      },
      {
        id: "drajvery-nastrojki",
        h: "Драйверы и настройки приложения",
        blocks: [
          {
            t: "p",
            text: "Команда использует те же драйверы, что и приложение: папку из настроек, затем официальные места установки и драйверы, добавленные вручную. Она также читает сервер меток времени, причину, место и алгоритм из настроек приложения, но никогда их не меняет.",
          },
          {
            t: "list",
            items: [
              "`--driver /путь/libdriver.dylib` использует ровно этот драйвер и пропускает поиск.",
              "`--no-app-settings` не учитывает настройки приложения.",
            ],
          },
        ],
      },
      {
        id: "kody-vyhoda",
        h: "Коды завершения",
        blocks: [
          {
            t: "list",
            items: [
              "**0** успех. Для `verify` все подписи действительны.",
              "**1** ошибка использования или файла, в том числе отказ перезаписать файл.",
              "**2** для `verify` вердикт `invalid`, `untrusted`, `incomplete` или `none`.",
              "**3** неверный PIN или пароль. Повторной попытки нет.",
              "**4** PIN (или PUK) заблокирован. Разблокируйте его PUK-кодом в приложении Semna.",
              "**5** нет драйвера, токена или сертификата.",
              "**6** сервер меток времени или проверки отзыва не отвечает. Ничего не записано.",
              "**7** сертификат истёк, отозван или не предназначен для этой операции.",
            ],
          },
          {
            t: "p",
            text: "Для ИИ-ассистентов, которые работают с подписанными документами, см. [Semna для ИИ-агентов: сервер MCP](@guides/mcp).",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Можно ли уже скачать команду semna?",
        a: "Пока нет. Архив и Homebrew появятся с первым опубликованным выпуском. До тех пор её можно собрать из исходного кода на GitHub.",
      },
      {
        q: "Работает ли она на Mac с Intel?",
        a: "Да. Команда работает на macOS 15 и новее, на Apple Silicon и Intel, как и приложение.",
      },
      {
        q: "Может ли скрипт заблокировать мой токен?",
        a: "Случайно нет. При неверном PIN команда сразу останавливается, и ничего не повторяется автоматически.",
      },
    ],
  },
  en: {
    slug: "semna-command-line",
    title: "The semna command line tool: sign and verify from Terminal on Mac",
    metaTitle: "semna command line: sign with a USB token from Terminal",
    description:
      "The semna command signs PDF, XAdES and CAdES with a STISC token from Terminal, verifies signatures and encrypts files, using the same code as the Semna app.",
    lede:
      "`semna` is Semna's command line tool: it signs, verifies, encrypts and decrypts documents with your STISC USB token straight from Terminal, using the same code as the app. It runs on macOS 15 or later, on Apple Silicon and Intel Macs.",
    howTo: true,
    sections: [
      {
        id: "what-it-does",
        h: "What the semna command does",
        blocks: [
          {
            t: "p",
            text: "The command uses the same drivers, the same timestamp server and the same rules as the Semna app. It suits scripts, many files at once, and anyone who works in Terminal a lot.",
          },
          {
            t: "list",
            items: [
              "`semna drivers` shows the token drivers it finds and whether they load.",
              "`semna tokens` and `semna certs` list connected tokens and certificates, with their SHA-256 fingerprint.",
              "`semna sign` signs a PDF (PAdES) or any other file (XAdES or CAdES).",
              "`semna verify` checks a signed PDF, a XAdES `.xml` or a CAdES `.p7s` or `.p7m` file.",
              "`semna encrypt` and `semna decrypt` encrypt for a password or a certificate and decrypt with the password or the token.",
              "`semna export-cert` saves a certificate from the token, and `semna mcp` runs the server for AI assistants.",
            ],
          },
          {
            t: "p",
            text: "You need your token's PKCS#11 driver from its maker or STISC, exactly as for the app. See [token drivers for Mac](@drivers).",
          },
        ],
      },
      {
        id: "install",
        h: "Install: coming with the first release",
        blocks: [
          {
            t: "note",
            tone: "info",
            text: "The download archive and the Homebrew install (`brew install byteet/tap/semna`) come with Semna's first published release. Until then, developers can build the command from source.",
          },
          {
            t: "p",
            text: "Building needs Xcode or the Swift command line tools. The build product is called `semna-cli` so it does not clash with the `Semna` app on a disk that ignores letter case.",
          },
          {
            t: "steps",
            items: [
              "Get the source: `git clone https://github.com/Byteet/semna.git`, then go into the `semna` folder.",
              "Build it: `swift build -c release --product semna-cli`.",
              "Copy the result to a folder on your `PATH` as `semna`: `sudo install -m 755 .build/release/semna-cli /usr/local/bin/semna`.",
              "Check it: `semna --version`.",
            ],
          },
          {
            t: "code",
            text: "git clone https://github.com/Byteet/semna.git\ncd semna\nswift build -c release --product semna-cli\nsudo install -m 755 .build/release/semna-cli /usr/local/bin/semna\nsemna --version",
          },
          {
            t: "p",
            text: "To skip `sudo`, use an alias instead. Run the commands below in the `semna` folder: the `semna` command then runs `semna-cli` from the folder you built it in. The alias only works in Terminal, so give the MCP server the full path to the file.",
          },
          {
            t: "code",
            text: "echo \"alias semna='$PWD/.build/release/semna-cli'\" >> ~/.zshrc\nsource ~/.zshrc\nsemna --version",
          },
        ],
      },
      {
        id: "quick-start",
        h: "Quick start: driver, token, certificate, signature",
        blocks: [
          {
            t: "code",
            text: "semna drivers                    # which token drivers are installed and loading\nsemna tokens                     # connected tokens\nsemna certs                      # certificates with their SHA-256\nsemna sign contract.pdf          # PAdES, timestamped, saved as contract-signed.pdf\nsemna verify contract-signed.pdf",
          },
          {
            t: "p",
            text: "The PIN is asked for in Terminal with nothing shown on screen. Every command accepts `--json` for machine-readable output and `--help`.",
          },
        ],
      },
      {
        id: "sign",
        h: "Signing: PDF, XAdES and CAdES",
        blocks: [
          {
            t: "code",
            text: "semna sign report.pdf                                   # PAdES-T: report-signed.pdf\nsemna sign report.pdf --stamp --reason \"Approved\" --location \"Chisinau\"\nsemna sign report.pdf --stamp --page 3 --ltv            # stamp on page 3, PAdES-LT\nsemna sign invoice.xml                                  # XAdES detached: invoice-signature.xml\nsemna sign data.zip --format cades                      # CAdES detached: data.zip.p7s\nsemna sign data.zip --format cades --enveloping         # CAdES attached: data.zip.p7m",
          },
          {
            t: "list",
            items: [
              "A PDF gets PAdES and any other file gets XAdES by default, as in the app. Change it with `--format pades`, `xades` or `cades`.",
              "Pick the certificate with `--cert` and its SHA-256 from `semna certs` (in full, or the first 8 characters if they are unique). With exactly one signing certificate on the connected tokens, you can leave it out.",
              "Every signature is timestamped. `--no-timestamp` turns that off and `--tsa` picks another server.",
              "`--stamp` adds a visible stamp in the lower right of page 1 (or the page given with `--page`). `--ltv` adds long-term validation data.",
            ],
          },
          {
            t: "p",
            text: "The signed file gets the name the app would suggest, next to the original (`report-signed.pdf`, `data.zip.p7s`). **An existing file is never overwritten.** A wrong PIN stops the command with nothing written, and it is never retried, so a script cannot lock your token.",
          },
        ],
      },
      {
        id: "verify",
        h: "Verifying a signature from Terminal",
        blocks: [
          {
            t: "code",
            text: "semna verify contract-signed.pdf\nsemna verify invoice-signature.xml --original ~/Documents/invoices/\nsemna verify data.zip.p7s --original data.zip\nsemna verify contract-signed.pdf --online-revocation --json",
          },
          {
            t: "p",
            text: "The result is a verdict: `valid` when every signature is intact and its certificate chains to the Moldovan trust list, `invalid` when a signature no longer matches the file, `untrusted` when a certificate or timestamp is not trusted, `incomplete` when the signed file is missing, and `none` when there is no signature.",
          },
          {
            t: "note",
            tone: "caution",
            text: "In JSON output, `\"ok\": true` only means the check ran. To know whether a document is validly signed, read `verdict` (or `valid`).",
          },
          {
            t: "p",
            text: "A detached signature is checked against the signed file, looked up next to the signature or given with `--original`. Revocation is checked online only with `--online-revocation`.",
          },
        ],
      },
      {
        id: "encrypt",
        h: "Encrypting and decrypting",
        blocks: [
          {
            t: "code",
            text: "semna encrypt offer.pdf offer.pdf.p7m --cert colleague.cer     # only the colleague's token can open it\nsemna decrypt offer.pdf.p7m offer.pdf                          # uses your token, asks for the PIN\nsemna encrypt notes.txt notes.txt.symmetric.p7m                # asks for a password twice",
          },
          {
            t: "p",
            text: "Decrypted files are readable only by you. MoldSign's password format has no authentication tag, so a wrong password is reported in nearly every case, but not with certainty.",
          },
        ],
      },
      {
        id: "pins-in-scripts",
        h: "The PIN in scripts",
        blocks: [
          {
            t: "list",
            items: [
              "In Terminal, you type the PIN with nothing shown on screen.",
              "In a script, pass it on standard input with `--pin-stdin` (`--password-stdin` for passwords). Only the first line is read.",
              "A PIN is never accepted as an argument or from an environment variable, because other programs can see both.",
              "Without a terminal and without `--pin-stdin`, the command stops instead of guessing.",
            ],
          },
          {
            t: "code",
            text: "# A script that keeps the PIN in the macOS Keychain:\nsecurity find-generic-password -s semna-pin -a token -w | semna sign report.pdf --pin-stdin --json",
          },
        ],
      },
      {
        id: "drivers-settings",
        h: "Drivers and the app's settings",
        blocks: [
          {
            t: "p",
            text: "The command uses the same drivers as the app: the folder chosen in Settings, then the official install locations and drivers added by hand. It also reads the app's timestamp server, reason, location and signature algorithm, and never changes them.",
          },
          {
            t: "list",
            items: [
              "`--driver /path/to/libdriver.dylib` uses exactly that driver and skips the search.",
              "`--no-app-settings` ignores the app's settings.",
            ],
          },
        ],
      },
      {
        id: "exit-codes",
        h: "Exit codes",
        blocks: [
          {
            t: "list",
            items: [
              "**0** success. For `verify`, every signature is valid.",
              "**1** usage or file error, including a refused overwrite.",
              "**2** for `verify`, the verdict is `invalid`, `untrusted`, `incomplete` or `none`.",
              "**3** wrong PIN or password. Never retried.",
              "**4** PIN (or PUK) locked. Unlock it with the PUK in the Semna app.",
              "**5** no driver, no token, or the certificate is not on a connected token.",
              "**6** the timestamp or revocation service failed. Nothing was written.",
              "**7** the certificate expired, was revoked, or is not meant for this operation.",
            ],
          },
          {
            t: "p",
            text: "For AI assistants that work with signed documents, see [Semna for AI agents: the MCP server](@guides/mcp).",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Can I download the semna command yet?",
        a: "Not yet. The archive and Homebrew come with the first published release. Until then you can build it from the source code on GitHub.",
      },
      {
        q: "Does it work on Intel Macs?",
        a: "Yes. The command runs on macOS 15 or later, on Apple Silicon and Intel, like the app.",
      },
      {
        q: "Can a script lock my token?",
        a: "Not by accident. On a wrong PIN the command stops at once, and nothing retries automatically.",
      },
    ],
  },
};

export default article;
