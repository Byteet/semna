import type { ArticleSet } from "../types";

/**
 * Open source and how to check a download. Matches scripts/release.sh: Developer ID signature, hardened runtime,
 * one entitlement (disable-library-validation, for the token makers' drivers), notarized and stapled DMG, no drivers
 * bundled, SHA-256 published with the release (src/config/release.ts).
 */
const page: ArticleSet = {
  id: "opensource",
  updated: "2026-11-29",
  related: ["guides/install-mac", "security", "privacy", "guides/cli"],
  ro: {
    slug: "cod-deschis",
    title: "Cod deschis și cum verifici descărcarea",
    metaTitle: "Semna, cod deschis: cum verifici fișierul descărcat",
    description:
      "Codul Semna este public, sub licența MIT. Cum verifici suma SHA-256, semnătura dezvoltatorului și notarizarea Apple pentru fișierul descărcat.",
    lede:
      "Tot codul aplicației Semna este public pe GitHub, sub licența MIT. Oricine poate citi ce face aplicația cu tokenul și cu documentele, o poate compila singur și poate verifica dacă fișierul descărcat este cel publicat.",
    sections: [
      {
        id: "de-ce",
        h: "De ce cod deschis",
        blocks: [
          { t: "p", text: "O aplicație de semnare vede documentele tale și vorbește cu tokenul. Cu codul deschis nu trebuie să ne crezi pe cuvânt: poți verifica ce conexiuni face, ce păstrează pe Mac și ce trimite tokenului. Afirmațiile din [politica de confidențialitate](@privacy) și de pe pagina [Securitate](@security) se pot verifica în cod." },
          { t: "p", text: "Licența MIT îți permite să folosești, să copiezi și să modifici codul, inclusiv într-o firmă, cu păstrarea mențiunii despre licență. Driverele tokenurilor nu fac parte din proiect: sunt ale producătorilor și nu sunt incluse în Semna." },
        ],
      },
      {
        id: "lansari",
        h: "Ce primești la fiecare lansare",
        blocks: [
          {
            t: "list",
            items: [
              "Un fișier `.dmg` cu aplicația, pentru Apple Silicon și Intel în același fișier.",
              "Aplicația este semnată cu un certificat Apple Developer ID, cu protecțiile de rulare ale macOS active.",
              "Fișierul este trimis la Apple pentru notarizare, iar biletul de notarizare este atașat fișierului, deci verificarea merge și fără internet.",
              "Suma de control SHA-256 a fișierului, publicată pe această pagină și pe GitHub.",
            ],
          },
          { t: "note", tone: "info", text: "Prima versiune notarizată este în pregătire. Până apare, poți [compila Semna din sursă](https://github.com/Byteet/semna#build-and-run)." },
        ],
      },
      {
        id: "verifica",
        h: "Cum verifici fișierul descărcat",
        blocks: [
          { t: "p", text: "Deschide Terminal și rulează comenzile de mai jos pe fișierul din dosarul Descărcări. Înlocuiește numele cu cel al versiunii descărcate." },
          { t: "steps", items: [
            "Calculează suma SHA-256 și compar-o cu cea publicată la lansare. Trebuie să fie identică, caracter cu caracter.",
            "Verifică semnătura și notarizarea imaginii. Rezultatul corect conține `accepted` și `source=Notarized Developer ID`.",
            "Verifică biletul de notarizare atașat. Rezultatul corect este `The validate action worked!`.",
          ] },
          { t: "code", text: "shasum -a 256 ~/Downloads/Semna-1.0.0.dmg" },
          { t: "code", text: "spctl --assess --type open --context context:primary-signature --verbose=2 ~/Downloads/Semna-1.0.0.dmg" },
          { t: "code", text: "xcrun stapler validate ~/Downloads/Semna-1.0.0.dmg" },
          { t: "p", text: "Dacă suma nu se potrivește sau macOS refuză fișierul, nu-l deschide. Descarcă-l din nou de pe semna.md sau de pe pagina de lansări GitHub și scrie-ne pe GitHub dacă problema rămâne." },
        ],
      },
      {
        id: "permisiuni",
        h: "Singura excepție de securitate pe care o cere aplicația",
        blocks: [
          { t: "p", text: "Semna încarcă driverul tokenului tău în propriul proces. Driverele sunt semnate de producătorii lor (Thales, bit4id, Feitian, ACS), nu de noi, așa că aplicația cere de la macOS o singură excepție: să poată încărca biblioteci semnate de altcineva. Pentru siguranță, driverele găsite automat sunt încărcate doar din locuri pe care contul tău nu le poate modifica." },
          { t: "p", text: "Semna nu cere acces la cameră, microfon, locație sau contacte și nu rulează în fundal decât dacă pornești opțiunile care o cer." },
        ],
      },
      {
        id: "sursa",
        h: "Compilează singur",
        blocks: [
          { t: "p", text: "Ai nevoie de un Mac cu macOS 15 sau mai nou și de Xcode. Instrucțiunile sunt în [README-ul proiectului](https://github.com/Byteet/semna#build-and-run). Greșelile și ideile se trimit ca [probleme pe GitHub](https://github.com/Byteet/semna/issues), iar problemele de securitate după regulile din SECURITY.md, fără să le faci publice." },
        ],
      },
    ],
  },
  ru: {
    slug: "otkrytyj-kod",
    title: "Открытый код и как проверить загрузку",
    metaTitle: "Semna, открытый код: как проверить скачанный файл",
    description:
      "Код Semna открыт под лицензией MIT. Как проверить сумму SHA-256, подпись разработчика и нотаризацию Apple для скачанного файла.",
    lede:
      "Весь код Semna открыт на GitHub под лицензией MIT. Любой может прочитать, что приложение делает с токеном и документами, собрать его сам и проверить, что скачанный файл совпадает с опубликованным.",
    sections: [
      {
        id: "zachem",
        h: "Зачем открытый код",
        blocks: [
          { t: "p", text: "Приложение для подписи видит ваши документы и обращается к токену. С открытым кодом не нужно верить нам на слово: можно проверить, какие соединения оно устанавливает, что хранит на Mac и что отправляет токену. Утверждения из [политики конфиденциальности](@privacy) и со страницы [Безопасность](@security) можно сверить с кодом." },
          { t: "p", text: "Лицензия MIT позволяет использовать, копировать и изменять код, в том числе в компании, сохраняя упоминание лицензии. Драйверы токенов не входят в проект: они принадлежат производителям и в Semna не включены." },
        ],
      },
      {
        id: "vypuski",
        h: "Что входит в каждый выпуск",
        blocks: [
          {
            t: "list",
            items: [
              "Файл `.dmg` с приложением, для Apple Silicon и Intel в одном файле.",
              "Приложение подписано сертификатом Apple Developer ID, защита выполнения macOS включена.",
              "Файл проходит нотаризацию в Apple, а квитанция нотаризации прикреплена к файлу, поэтому проверка работает и без интернета.",
              "Контрольная сумма SHA-256 файла, опубликованная на этой странице и на GitHub.",
            ],
          },
          { t: "note", tone: "info", text: "Первая нотаризованная версия готовится. Пока её нет, можно [собрать Semna из исходников](https://github.com/Byteet/semna#build-and-run)." },
        ],
      },
      {
        id: "proverka",
        h: "Как проверить скачанный файл",
        blocks: [
          { t: "p", text: "Откройте Терминал и выполните команды ниже для файла в папке Загрузки. Подставьте имя скачанной версии." },
          { t: "steps", items: [
            "Посчитайте сумму SHA-256 и сравните её с опубликованной при выпуске. Она должна совпадать до символа.",
            "Проверьте подпись и нотаризацию образа. В правильном результате есть `accepted` и `source=Notarized Developer ID`.",
            "Проверьте прикреплённую квитанцию нотаризации. Правильный результат: `The validate action worked!`.",
          ] },
          { t: "code", text: "shasum -a 256 ~/Downloads/Semna-1.0.0.dmg" },
          { t: "code", text: "spctl --assess --type open --context context:primary-signature --verbose=2 ~/Downloads/Semna-1.0.0.dmg" },
          { t: "code", text: "xcrun stapler validate ~/Downloads/Semna-1.0.0.dmg" },
          { t: "p", text: "Если сумма не совпадает или macOS отказывается открывать файл, не запускайте его. Скачайте файл заново с semna.md или со страницы выпусков на GitHub и напишите нам на GitHub, если проблема останется." },
        ],
      },
      {
        id: "razresheniya",
        h: "Единственное исключение безопасности, которое нужно приложению",
        blocks: [
          { t: "p", text: "Semna загружает драйвер вашего токена в свой процесс. Драйверы подписаны их производителями (Thales, bit4id, Feitian, ACS), а не нами, поэтому приложение просит у macOS одно исключение: загружать библиотеки, подписанные другими. Для надёжности автоматически найденные драйверы загружаются только из мест, которые ваша учётная запись не может изменить." },
          { t: "p", text: "Semna не запрашивает доступ к камере, микрофону, геопозиции или контактам и не работает в фоне, если вы не включили функции, которым это нужно." },
        ],
      },
      {
        id: "sborka",
        h: "Соберите сами",
        blocks: [
          { t: "p", text: "Нужен Mac с macOS 15 или новее и Xcode. Инструкции в [README проекта](https://github.com/Byteet/semna#build-and-run). Ошибки и идеи присылайте как [задачи на GitHub](https://github.com/Byteet/semna/issues), а уязвимости по правилам из SECURITY.md, не публикуя их." },
        ],
      },
    ],
  },
  en: {
    slug: "open-source",
    title: "Open source, and how to check your download",
    metaTitle: "Semna is open source: how to check the file you downloaded",
    description:
      "Semna's code is public under the MIT licence. How to check the SHA-256 checksum, the developer signature and Apple's notarization of the file you downloaded.",
    lede:
      "All of Semna's code is public on GitHub under the MIT licence. Anyone can read what the app does with your token and documents, build it themselves and check that the file they downloaded is the one we published.",
    sections: [
      {
        id: "why",
        h: "Why open source",
        blocks: [
          { t: "p", text: "A signing app sees your documents and talks to your token. With open code you don't have to take our word for it: you can check which connections it makes, what it keeps on your Mac and what it sends to the token. The statements in the [privacy policy](@privacy) and on the [Security](@security) page can be checked against the code." },
          { t: "p", text: "The MIT licence lets you use, copy and change the code, in a company too, as long as the licence notice stays. Token drivers are not part of the project: they belong to their makers and are not included in Semna." },
        ],
      },
      {
        id: "releases",
        h: "What each release contains",
        blocks: [
          {
            t: "list",
            items: [
              "A `.dmg` file with the app, for Apple Silicon and Intel in the same file.",
              "The app is signed with an Apple Developer ID certificate, with macOS runtime protections on.",
              "The file is notarized by Apple and the notarization ticket is attached to it, so the check also works offline.",
              "The file's SHA-256 checksum, published on this page and on GitHub.",
            ],
          },
          { t: "note", tone: "info", text: "The first notarized version is in preparation. Until it is out, you can [build Semna from source](https://github.com/Byteet/semna#build-and-run)." },
        ],
      },
      {
        id: "check",
        h: "How to check the file you downloaded",
        blocks: [
          { t: "p", text: "Open Terminal and run the commands below on the file in your Downloads folder. Use the name of the version you downloaded." },
          { t: "steps", items: [
            "Compute the SHA-256 checksum and compare it with the one published with the release. It must match character for character.",
            "Check the image's signature and notarization. A good result contains `accepted` and `source=Notarized Developer ID`.",
            "Check the attached notarization ticket. A good result is `The validate action worked!`.",
          ] },
          { t: "code", text: "shasum -a 256 ~/Downloads/Semna-1.0.0.dmg" },
          { t: "code", text: "spctl --assess --type open --context context:primary-signature --verbose=2 ~/Downloads/Semna-1.0.0.dmg" },
          { t: "code", text: "xcrun stapler validate ~/Downloads/Semna-1.0.0.dmg" },
          { t: "p", text: "If the checksum does not match or macOS refuses the file, don't open it. Download it again from semna.md or the GitHub releases page, and tell us on GitHub if the problem stays." },
        ],
      },
      {
        id: "entitlements",
        h: "The one security exception the app asks for",
        blocks: [
          { t: "p", text: "Semna loads your token's driver into its own process. Drivers are signed by their makers (Thales, bit4id, Feitian, ACS), not by us, so the app asks macOS for a single exception: to load libraries signed by someone else. To stay safe, drivers found automatically are only loaded from places your account cannot change." },
          { t: "p", text: "Semna does not ask for the camera, microphone, location or contacts, and does not run in the background unless you turn on the options that need it." },
        ],
      },
      {
        id: "build",
        h: "Build it yourself",
        blocks: [
          { t: "p", text: "You need a Mac with macOS 15 or later and Xcode. The instructions are in the [project README](https://github.com/Byteet/semna#build-and-run). Send mistakes and ideas as [GitHub issues](https://github.com/Byteet/semna/issues), and security problems privately, as SECURITY.md describes." },
        ],
      },
    ],
  },
};

export default page;
