import type { ArticleSet } from "../../types";

const article: ArticleSet = {
  id: "moldsign-2-4-14",
  updated: "2026-11-28",
  related: [
    "guides/maib-business-mac",
    "troubleshooting/moldsign-server-not-working",
    "guides/msign-mac",
    "guides/install-mac",
  ],
  ro: {
    slug: "moldsign-2-4-14",
    title: "MoldSign 2.4.14: ce se știe și ce faci pe Mac",
    metaTitle: "MoldSign 2.4.14 pe Mac: ce se știe și ce faci",
    description:
      "MoldSign 2.4.14 există pentru Windows, iar pe macOS versiunea e 2.4.12. maib business a recomandat la 20.11.2026 să nu actualizezi la 2.4.14. Ce faci pe Mac.",
    lede:
      "La momentul scrierii, MoldSign 2.4.14 este versiunea pentru Windows, iar pentru macOS ultima versiune este 2.4.12. Pe 20.11.2026, maib business și-a sfătuit clienții să nu actualizeze MoldSign la 2.4.14.",
    sections: [
      {
        id: "ce-se-stie",
        h: "Ce se știe despre MoldSign 2.4.14",
        blocks: [
          {
            t: "p",
            text: "MoldSign 2.4.14 a apărut pentru Windows. Versiunea pentru macOS a rămas la 2.4.12 la data acestei pagini, 28.11.2026, deci pe un Mac nu există o versiune 2.4.14 oficială de instalat.",
          },
          {
            t: "p",
            text: "Versiunea pentru macOS a rămas și înainte în urma celei pentru Windows, iar instalarea pe Mac a avut nevoie uneori de o soluție în Terminal. Dacă vezi pe undeva un „MoldSign 2.4.14 pentru Mac”, verifică întâi dacă vine de la STISC.",
          },
        ],
      },
      {
        id: "maib-business",
        h: "maib business și MoldSign 2.4.14: recomandarea din 20.11.2026",
        blocks: [
          {
            t: "p",
            text: "Pe 20.11.2026, maib business și-a sfătuit clienții să nu actualizeze MoldSign la versiunea 2.4.14. Separat, de la 01.07.2026 banca nu mai oferă autentificarea prin SMS.",
          },
          {
            t: "p",
            text: "Pentru motive și pentru momentul în care actualizarea devine sigură, urmărește comunicările oficiale ale băncii și ale STISC. Această pagină nu ține locul lor.",
          },
        ],
      },
      {
        id: "pe-mac",
        h: "Ce faci pe Mac",
        blocks: [
          {
            t: "list",
            items: [
              "**Dacă MoldSign îți funcționează, păstrează-l așa.** Nu căuta versiuni din alte surse decât cele oficiale.",
              "**Dacă ai nevoie de semnarea pe site-uri și MoldSign Server nu merge,** vezi întâi [MoldSign Server nu funcționează](@troubleshooting/moldsign-server-not-working).",
              "**Sau folosești Semna pentru semnarea pe site-uri.** Semna răspunde pe aceeași adresă locală pe care o așteaptă site-urile: `https://localhost.cts.md:18443` și adresa simplă `http://localhost.cts.md:18480`, pe care o folosește business.maib.md.",
            ],
          },
          {
            t: "steps",
            items: [
              "Instalează Semna după [ghidul de instalare](@guides/install-mac) și driverul tokenului din sursa oficială, vezi [driverele](@drivers).",
              "În Semna, alege **Site-uri** în bara de instrumente și pornește **Permite semnarea de pe site-uri**.",
              "În **Site-uri permise**, adaugă `business.maib.md`. Semna acceptă doar adrese https exacte, fără metacaractere.",
              "Intră pe business.maib.md și semnează. Semna îți arată site-ul și documentul, iar tu confirmi cu codul PIN.",
            ],
          },
          {
            t: "note",
            tone: "info",
            text: "Semnarea pe site-uri în Semna a fost testată pe msign.gov.md. Pentru maib business, Semna este făcută să răspundă pe aceeași adresă locală pe care o folosește banca. Dacă ceva nu merge, scrie-ne pe [GitHub](https://github.com/Byteet/semna/issues). Pașii completi sunt în [ghidul pentru maib business](@guides/maib-business-mac).",
          },
        ],
      },
      {
        id: "semna-si-moldsign",
        h: "Pot păstra MoldSign și folosi Semna pe același Mac?",
        blocks: [
          {
            t: "p",
            text: "Da, dar pentru site-uri răspunde doar unul dintre ele, pentru că amândouă folosesc aceeași adresă locală. Când pornești semnarea pe site-uri, Semna oprește elementul de login al MoldSign Server și îl mută deoparte, fără să șteargă ceva. Cât timp e mutat, MoldSign Desktop nu funcționează.",
          },
          {
            t: "p",
            text: "Te întorci oricând cu butonul **Restaurează MoldSign Server** din **Site-uri**. Semna semnează și fișiere pe Mac: PDF, XAdES și CAdES, deci poți acoperi cu ea și ce făceai în MoldSign Desktop.",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Există MoldSign 2.4.14 pentru Mac?",
        a: "La momentul scrierii, nu. Versiunea 2.4.14 este pentru Windows, iar cea pentru macOS este 2.4.12.",
      },
      {
        q: "Ce a recomandat maib business despre MoldSign 2.4.14?",
        a: "Pe 20.11.2026, maib business și-a sfătuit clienții să nu actualizeze MoldSign la 2.4.14. Urmărește comunicările băncii pentru noutăți.",
      },
      {
        q: "Semna merge cu business.maib.md?",
        a: "Semna este făcută să răspundă pe adresa locală pe care o folosește business.maib.md, dar semnarea pe site-uri a fost testată pe msign.gov.md. Adaugă business.maib.md la site-urile permise și spune-ne pe GitHub dacă ceva nu merge.",
      },
    ],
  },
  ru: {
    slug: "moldsign-2-4-14",
    title: "MoldSign 2.4.14: что известно и что делать на Mac",
    metaTitle: "MoldSign 2.4.14 на Mac: что известно и что делать",
    description:
      "MoldSign 2.4.14 вышел для Windows, для macOS актуальна версия 2.4.12. 20.11.2026 maib business посоветовал не обновляться до 2.4.14. Что делать на Mac.",
    lede:
      "На момент написания MoldSign 2.4.14 это версия для Windows, а для macOS последняя версия 2.4.12. 20.11.2026 maib business посоветовал клиентам не обновлять MoldSign до 2.4.14.",
    sections: [
      {
        id: "chto-izvestno",
        h: "Что известно о MoldSign 2.4.14",
        blocks: [
          {
            t: "p",
            text: "MoldSign 2.4.14 вышел для Windows. Версия для macOS на дату этой страницы, 28.11.2026, остаётся 2.4.12, так что официальной версии 2.4.14 для установки на Mac нет.",
          },
          {
            t: "p",
            text: "Версия для macOS и раньше отставала от Windows, а установка на Mac иногда требовала обходного решения в Терминале. Если вам попадётся «MoldSign 2.4.14 для Mac», сначала проверьте, что он от STISC.",
          },
        ],
      },
      {
        id: "maib-business",
        h: "maib business и MoldSign 2.4.14: рекомендация от 20.11.2026",
        blocks: [
          {
            t: "p",
            text: "20.11.2026 maib business посоветовал клиентам не обновлять MoldSign до версии 2.4.14. Отдельно: с 01.07.2026 банк больше не предлагает вход по SMS.",
          },
          {
            t: "p",
            text: "О причинах и о том, когда обновление станет безопасным, узнавайте из официальных сообщений банка и STISC. Эта страница их не заменяет.",
          },
        ],
      },
      {
        id: "na-mac",
        h: "Что делать на Mac",
        blocks: [
          {
            t: "list",
            items: [
              "**Если MoldSign у вас работает, оставьте как есть.** Не ищите версии из неофициальных источников.",
              "**Если нужна подпись на сайтах, а MoldSign Server не работает,** сначала посмотрите [MoldSign Server не работает](@troubleshooting/moldsign-server-not-working).",
              "**Или используйте Semna для подписи на сайтах.** Semna отвечает по тому же локальному адресу, который ждут сайты: `https://localhost.cts.md:18443` и простой адрес `http://localhost.cts.md:18480`, который использует business.maib.md.",
            ],
          },
          {
            t: "steps",
            items: [
              "Установите Semna по [инструкции по установке](@guides/install-mac) и драйвер токена из официального источника, см. [драйверы](@drivers).",
              "В Semna выберите **Сайты** на панели инструментов и включите **Разрешить подпись с сайтов**.",
              "В списке **Разрешённые сайты** добавьте `business.maib.md`. Semna принимает только точные адреса https, без шаблонов.",
              "Зайдите на business.maib.md и подпишите. Semna покажет сайт и документ, а вы подтвердите PIN-кодом.",
            ],
          },
          {
            t: "note",
            tone: "info",
            text: "Подпись на сайтах в Semna проверена на msign.gov.md. Для maib business Semna рассчитана отвечать по тому же локальному адресу, который использует банк. Если что-то не работает, напишите нам на [GitHub](https://github.com/Byteet/semna/issues). Все шаги есть в [инструкции для maib business](@guides/maib-business-mac).",
          },
        ],
      },
      {
        id: "semna-i-moldsign",
        h: "Можно ли оставить MoldSign и пользоваться Semna на одном Mac?",
        blocks: [
          {
            t: "p",
            text: "Да, но сайтам отвечает только одна из программ, потому что обе используют один локальный адрес. Когда вы включаете подпись на сайтах, Semna останавливает объект входа MoldSign Server и перемещает его в сторону, ничего не удаляя. Пока он перемещён, MoldSign Desktop не работает.",
          },
          {
            t: "p",
            text: "Вернуться можно в любой момент кнопкой **Восстановить MoldSign Server** в разделе **Сайты**. Semna подписывает и файлы на Mac: PDF, XAdES и CAdES, так что она закрывает и то, что вы делали в MoldSign Desktop.",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Есть ли MoldSign 2.4.14 для Mac?",
        a: "На момент написания нет. Версия 2.4.14 вышла для Windows, а для macOS актуальна 2.4.12.",
      },
      {
        q: "Что maib business рекомендовал насчёт MoldSign 2.4.14?",
        a: "20.11.2026 maib business посоветовал клиентам не обновлять MoldSign до 2.4.14. Следите за сообщениями банка.",
      },
      {
        q: "Работает ли Semna с business.maib.md?",
        a: "Semna рассчитана отвечать по локальному адресу, который использует business.maib.md, но подпись на сайтах проверена на msign.gov.md. Добавьте business.maib.md в разрешённые сайты и сообщите нам на GitHub, если что-то не работает.",
      },
    ],
  },
  en: {
    slug: "moldsign-2-4-14",
    title: "MoldSign 2.4.14: what is known and what to do on a Mac",
    metaTitle: "MoldSign 2.4.14 on a Mac: what is known, what to do",
    description:
      "MoldSign 2.4.14 is out for Windows, while macOS is at 2.4.12. On 20.11.2026 maib business advised clients not to update to 2.4.14. What to do on a Mac.",
    lede:
      "At the time of writing, MoldSign 2.4.14 is the Windows version and the latest macOS version is 2.4.12. On 20.11.2026, maib business advised its clients not to update MoldSign to 2.4.14.",
    sections: [
      {
        id: "what-is-known",
        h: "What is known about MoldSign 2.4.14",
        blocks: [
          {
            t: "p",
            text: "MoldSign 2.4.14 was released for Windows. The macOS version is still 2.4.12 as of this page's date, 28.11.2026, so there is no official 2.4.14 to install on a Mac.",
          },
          {
            t: "p",
            text: "The macOS version has lagged behind Windows before, and the Mac install has sometimes needed a workaround in Terminal. If you come across a \"MoldSign 2.4.14 for Mac\", check first that it comes from STISC.",
          },
        ],
      },
      {
        id: "maib-business",
        h: "maib business and MoldSign 2.4.14: the advice of 20.11.2026",
        blocks: [
          {
            t: "p",
            text: "On 20.11.2026, maib business advised its clients not to update MoldSign to version 2.4.14. Separately, the bank ended SMS login on 01.07.2026.",
          },
          {
            t: "p",
            text: "For the reasons, and for when updating becomes safe, follow the official announcements from the bank and from STISC. This page doesn't replace them.",
          },
        ],
      },
      {
        id: "on-a-mac",
        h: "What to do on a Mac",
        blocks: [
          {
            t: "list",
            items: [
              "**If MoldSign works for you, keep it as it is.** Don't look for versions from anywhere other than the official sources.",
              "**If you need website signing and MoldSign Server isn't working,** start with [MoldSign Server not working](@troubleshooting/moldsign-server-not-working).",
              "**Or use Semna for website signing.** Semna answers on the same local address sites expect: `https://localhost.cts.md:18443`, and the plain `http://localhost.cts.md:18480` that business.maib.md uses.",
            ],
          },
          {
            t: "steps",
            items: [
              "Install Semna following the [install guide](@guides/install-mac), and your token's driver from its official source, see [drivers](@drivers).",
              "In Semna, choose **Websites** in the toolbar and turn on **Allow signing from websites**.",
              "Under **Allowed websites**, add `business.maib.md`. Semna only accepts exact https addresses, with no wildcards.",
              "Go to business.maib.md and sign. Semna shows you the site and the document, and you confirm with your PIN.",
            ],
          },
          {
            t: "note",
            tone: "info",
            text: "Website signing in Semna was tested on msign.gov.md. For maib business, Semna is designed to answer on the same local address the bank uses. If something doesn't work, tell us on [GitHub](https://github.com/Byteet/semna/issues). The full steps are in the [maib business guide](@guides/maib-business-mac).",
          },
        ],
      },
      {
        id: "semna-and-moldsign",
        h: "Can I keep MoldSign and use Semna on the same Mac?",
        blocks: [
          {
            t: "p",
            text: "Yes, but only one of them answers websites, because both use the same local address. When you turn on website signing, Semna stops MoldSign Server's login item and moves it aside without deleting anything. While it is moved aside, MoldSign Desktop doesn't work.",
          },
          {
            t: "p",
            text: "You can go back at any time with the **Restore MoldSign Server** button in **Websites**. Semna also signs files on the Mac, PDF, XAdES and CAdES, so it covers what you used MoldSign Desktop for as well.",
          },
        ],
      },
    ],
    faq: [
      {
        q: "Is there a MoldSign 2.4.14 for Mac?",
        a: "Not at the time of writing. Version 2.4.14 is for Windows, and the macOS version is 2.4.12.",
      },
      {
        q: "What did maib business advise about MoldSign 2.4.14?",
        a: "On 20.11.2026, maib business advised its clients not to update MoldSign to 2.4.14. Follow the bank's announcements for news.",
      },
      {
        q: "Does Semna work with business.maib.md?",
        a: "Semna is designed to answer on the local address business.maib.md uses, and website signing was tested on msign.gov.md. Add business.maib.md to your allowed websites and tell us on GitHub if something doesn't work.",
      },
    ],
  },
};

export default article;
