import type { Section } from "@/content/types";
import type { Dict } from "./ro";

export const en: Dict = {
  meta: {
    siteName: "Semna",
    homeTitle: "Sign with your USB token on a Mac",
    homeDescription:
      "Semna works with STISC USB tokens on Macs with macOS 15 or later, Apple Silicon or Intel. Sign PDF, XAdES and CAdES, verify signatures and sign on msign.gov.md. Free, open source.",
    ogAlt: "Semna, digital signatures on a Mac with your own token",
    appCategory: "Digital signature",
  },
  nav: {
    guides: "Guides",
    troubleshooting: "Troubleshooting",
    devices: "Tokens",
    moldsign: "From MoldSign",
    signature: "Qualified signature",
    opensource: "Open source",
    drivers: "Drivers",
    faq: "FAQ",
    security: "Security",
    github: "GitHub",
    menu: "Menu",
    close: "Close",
    skip: "Skip to content",
    language: "Language",
    home: "Semna home",
    breadcrumbHome: "Home",
  },
  download: {
    short: "Download",
    soonLabel: "Download for macOS",
    soonTag: "coming soon",
    soonNote: "The first notarized release is being prepared.",
    releases: "Watch releases on GitHub",
    source: "Build from source",
    available: "Download Semna",
    requirements: "macOS 15 or later, Apple Silicon and Intel",
    checksum: "SHA-256 checksum",
    github: "Source code on GitHub",
  },
  independence:
    "Semna is an independent project, not affiliated with STISC. MoldSign is a name of its owner.",
  home: {
    hero: {
      title: "Electronic signatures with your USB token, on a Mac",
      lede: "Semna is a free macOS app. It signs PDFs and files with the token STISC issued you, verifies signatures, and answers websites like msign.gov.md in place of MoldSign Server. Everything runs on your Mac.",
      facts: ["macOS 15 or later", "Apple Silicon and Intel", "Free, open source MIT"],
      photoAlt: "A black USB token plugged into a silver laptop on an old oak desk by a window with a linen curtain",
      shotAlt: "The Semna window with a PDF contract ready to sign and the format, timestamp and stamp options",
      shotCaption: "A contract ready to sign. The certificate in the picture is a test one.",
    },
    audience: {
      title: "For people who sign every day",
      items: [
        {
          who: "Accountants",
          text: "e-Factura asks for the token's signature from the local program that is usually MoldSign Server. Semna can be that program, and you see the document before you enter the PIN. The guide also says what has been tested so far.",
          links: [{ label: "e-Factura on a Mac", ref: "@guides/e-factura-mac" }],
        },
        {
          who: "Lawyers and notaries",
          text: "Contracts and powers of attorney signed PAdES, with a visible stamp placed where you want it, a timestamp and several signatures on the same PDF. Check what you receive offline and export a report.",
          links: [{ label: "Signing a PDF", ref: "@guides/sign-pdf-mac" }, { label: "Verifying a signature", ref: "@guides/verify-signature" }],
        },
        {
          who: "Procurement and tenders",
          text: "When a platform asks for a separately signed file, Semna makes XAdES and CAdES signatures for any kind of file, as .xades, .p7s or .p7m, and can check them before you send them.",
          links: [{ label: "The .xades file", ref: "@guides/xades-file" }, { label: "The .p7s file", ref: "@guides/p7s-file" }],
        },
        {
          who: "MSign, MPass and your bank",
          text: "Semna answers websites that look for MoldSign Server. It is tested on msign.gov.md, and for MPass and maib business the guides show the steps. You approve each request in a window that shows the website and the document.",
          links: [{ label: "msign.gov.md", ref: "@guides/msign-mac" }, { label: "MPass", ref: "@guides/mpass-mac" }, { label: "maib business", ref: "@guides/maib-business-mac" }],
        },
        {
          who: "Companies on new Macs",
          text: "On an Apple Silicon Mac you no longer need Java and two apps. Your token and PIN stay the same, and MoldSign can stay installed until you are sure.",
          links: [{ label: "Switching from MoldSign", ref: "@moldsign" }],
        },
      ],
    },
    flow: {
      title: "What a signature looks like",
      steps: [
        { state: "14-token-panel", title: "Plug in your token", text: "Semna finds it on its own and shows the holder, the issuer and how many days the certificate has left. This is also where you change the PIN or unblock it with the PUK.", alt: "The token panel in Semna with the holder's name, the expiry date and the days left" },
        { state: "04-sign-queued", title: "Drop your documents in the window", text: "Each PDF gets its own signature, with one PIN for all of them. On the right you choose the timestamp, validation data and stamp.", alt: "Three PDFs ready to sign in Semna, with the timestamp and stamp options" },
        { state: "05-sign-progress", title: "The token signs", text: "For any other file, Semna makes XAdES or CAdES. The stages show what is happening: the token, the PIN, the signature, the timestamp, saving.", alt: "The XAdES signing stages shown in Semna while the token signs" },
        { state: "07-verify-valid", title: "Check what you signed or received", text: "The file is unchanged, who signed and when, whether the certificate is on Moldova's trusted list. Export a PDF report.", alt: "The verification result in Semna: all signatures valid, the signers on a timeline" },
      ],
      cta: "The PDF signing guide",
    },
    features: {
      title: "What else it does",
      indexLabel: "Features",
      items: [
        { id: "sign-pdf", name: "PDF signing", title: "PAdES signed PDFs with a visible stamp", text: "Add a trusted timestamp and a neutral, configurable stamp you place with a click. The signing stages show what the token is doing, and the same document can carry several signatures." },
        { id: "batch", name: "Batch signing", title: "Several PDFs, one PIN", text: "Drop several files and sign them together. You see the result for each, existing files are never replaced, and a copy of each signed file can also go to a folder you choose." },
        { id: "sign-files", name: "Any file", title: "XAdES and CAdES, detached or with the file inside", text: "A detached signature or one that wraps the file, as .xades, .p7s or .p7m, plus adding a signature to an existing one. Or right-click a file in Finder and choose Sign with Semna." },
        { id: "verify", name: "Verification", title: "No 15 MB limit, with a PDF report", text: "Semna shows whether the file is unchanged, who signed it and whether the certificate is on Moldova's trusted list, with every signature on a timeline. You can export a PDF report too." },
        { id: "websites", name: "Website signing", title: "msign.gov.md without MoldSign Server", text: "Semna answers on the same local address websites look for. You approve each signature in a window that shows the website and the document, and you can add a stamp to PDFs signed for websites." },
        { id: "token", name: "Token", title: "PIN, PUK and expiry in plain sight", text: "The token card shows the certificate and the time left until it expires. Change the PIN, unblock it with the PUK and, if you like, keep the PIN in the Keychain for Touch ID." },
        { id: "protect", name: "Encryption", title: "With a password or for a certificate", text: "In the Tools menu: MoldSign's password format and CMS for a certificate holder. Secure delete overwrites a file before removing it." },
        { id: "history", name: "History", title: "A local log without document contents", text: "Search signed documents, see whether a file changed since signing and export CSV. It keeps no document contents, you can turn it off, and you can let Spotlight find what you signed." },
      ],
      macTitle: "And the rest of your Mac",
      macText: "Right-click in Finder, Shortcuts, Spotlight, Touch ID for a saved PIN, opening when you plug in your token, and a command line tool with an MCP server for AI agents. Anything that changes how your Mac behaves stays off until you turn it on.",
      macCta: "The command line and AI agents",
      cta: "All guides",
    },
    switch: {
      title: "Used MoldSign before? Your token stays the same.",
      lede: "Semna does in one native app what MoldSign and MoldSign Server did, without Java. It can replace MoldSign Server for websites and put it back with one button.",
      cols: ["", "MoldSign and MoldSign Server", "Semna"],
      rows: [
        ["Apps to install", "two", "one"],
        ["Java", "required", "no"],
        ["Mac processors", "depends on version and drivers", "Apple Silicon and Intel, native"],
        ["Website signing", "starts when you log in", "built in, off until you turn it on"],
        ["Source code", "not published", "open, MIT licence"],
      ],
      note: "What Semna does not do: certificate renewal, which goes through STISC, and operations that can erase the token.",
      cta: "The steps to switch from MoldSign",
    },
    tokens: {
      title: "The tokens it works with",
      lede: "Semna uses the driver from your token's maker, installed from its official source. Semna does not include drivers.",
      device: "Token",
      eid: "The electronic ID card (eID) is not supported. Semna is made for USB tokens issued by STISC and only works with RSA keys.",
      cta: "All tokens",
      ctaDrivers: "Where to get the drivers",
    },
    privacy: {
      title: "Nothing leaves your Mac without a reason",
      text: "Semna has no accounts, no server and no telemetry, and we collect no data. Your documents, PIN and history stay on your Mac. These are the only connections the app makes:",
      rows: [
        { what: "Timestamp", where: "The timestamp server in Settings, the national one by default", why: "It receives only the document's fingerprint, not the document." },
        { what: "Revocation check", where: "OCSP and CRL addresses from certificates on the trusted list", why: "Only when you verify or add long-term validation data." },
        { what: "Website signing", where: "127.0.0.1, which is only your Mac", why: "Off by default. It answers only websites you allow." },
        { what: "Update check", where: "semna.md, once a day", why: "It asks only for the newest version number. You can turn it off." },
        { what: "Website icons", where: "Straight from each allowed website", why: "Downloaded from that website and kept on your Mac." },
      ],
      photoAlt: "Hand-woven undyed linen with a band of red, black and gold cross-stitch, next to a few white sheets and a USB token",
      cta: "Privacy policy",
      ctaSecurity: "How security works",
    },
    legal: {
      title: "A signature carries your certificate's weight",
      text: "Under Law No. 124/2022 on electronic identification and trust services, a qualified electronic signature has the same legal effect as a handwritten one. That effect comes from the qualified certificate STISC issued on your token. Semna prepares the document and saves the signature in the standard format, but issues no certificates.",
      cta: "What a qualified signature is",
    },
    open: {
      title: "Open source, and checkable",
      text: "All the code is public on GitHub under the MIT licence. Every release will be signed with a Developer ID, notarized by Apple and published with its SHA-256 checksum, so you can check the file you download.",
      cta: "How to check your download",
      ctaRepo: "The code on GitHub",
    },
    closing: {
      title: "The first notarized version is in preparation",
      titleReady: "Download Semna",
      text: "Until then, you can build Semna from source. Windows and Linux are next.",
      textReady: "Free, for macOS 15 or later, on Macs with Apple Silicon and Intel. Windows and Linux are next.",
      photoAlt: "A fountain pen with a steel nib on a sheet of cream paper next to a USB token, on an oak desk in afternoon light",
    },
    platforms: {
      title: "On the Mac now. Windows and Linux are next.",
      mac: { name: "macOS", text: "macOS 15 or later, on Macs with Apple Silicon or Intel." },
      windows: { name: "Windows", text: "The Windows version is in progress." },
      linux: { name: "Linux", text: "The Linux version is in progress." },
      soon: "Coming soon",
      available: "Available",
      inPrep: "In preparation",
      cta: "Follow the project on GitHub",
    },
    faq: {
      title: "Frequently asked questions",
      cta: "All questions",
    },
  },
  hubs: {
    guides: {
      title: "Guides for digital signatures on a Mac",
      metaTitle: "Semna guides: signing with a USB token on a Mac",
      description: "Step by step guides for electronic signatures on a Mac: installing, drivers, signing PDFs, XAdES and CAdES, verifying, msign.gov.md, MPass and e-Factura.",
      lede: "Step by step instructions with the exact names used in the app. Start with installation, then pick what you want to do.",
      groups: { start: "Getting started", files: "Documents and files", web: "Signing on websites" },
    },
    troubleshooting: {
      title: "Digital signature problems on a Mac",
      metaTitle: "MoldSign or token not working on a Mac? Fixes",
      description: "Causes and fixes when MoldSign Server does not work on a Mac, the token is not detected, no certificate is found or msign shows an unknown error.",
      lede: "The most common token and signing problems on a Mac, with the exact message, the likely cause and what to do next.",
    },
    devices: {
      title: "USB tokens that work on a Mac",
      metaTitle: "USB tokens on a Mac: ePass2003, eToken, bit4id",
      description: "Tokens used with MoldSign on a Mac: ePass2003, SafeNet eToken, CryptoMate64, bit4id and IDPrime. Driver, installation and signing with Semna, on Apple Silicon and Intel.",
      lede: "Semna talks to your token through its manufacturer's driver. Pick your device to see the driver, where it installs and what to check.",
    },
  },
  article: {
    updated: "Updated",
    onThisPage: "On this page",
    related: "Read next",
    faq: "Questions",
    copy: "Copy",
    copied: "Copied",
    errorShown: "Message shown",
    report: "Found a mistake or a new case? Tell us on GitHub.",
    reportCta: "Open an issue on GitHub",
  },
  drivers: {
    title: "Token drivers for the Mac",
    metaTitle: "Token drivers for Mac (Apple Silicon and Intel)",
    description: "Which driver your USB token needs on a Mac with Apple Silicon or Intel: ePass2003, SafeNet eToken, bit4id, IDPrime, CryptoMate64. Official sources and compatibility.",
    lede: "Semna includes no drivers. Your token works through its manufacturer's driver, installed from the official source. After installing it, plug the token in again and Semna finds it by itself.",
    columns: { device: "Device", driver: "Driver", source: "Source", arm: "Apple Silicon", intel: "Intel", path: "Installs to" },
    arm: { yes: "native", no: "no native version", unknown: "unconfirmed" },
    intel: { yes: "works", no: "no Intel version", unknown: "unconfirmed" },
    official: "Official source",
    pending: "The list of official links is being completed. Until then, download a driver only from your token manufacturer's website or from your certificate issuer.",
    caution: "A driver runs inside Semna and sees the PINs you type, so only install drivers from your device's manufacturer.",
    check: "How to check",
    checkText: "In Semna, open Settings, then Drivers, or choose Token drivers in the Tools menu. Each driver shows as Ready, Not found or Failed, and a driver made only for Intel says that it works when Semna runs on an Intel Mac. The Copy report button gives you text you can attach to a GitHub issue.",
    verifyOfficial: "Check on the manufacturer's official page.",
    noPublic: "The manufacturer offers no public download.",
    bundleNote: "If MoldSign is installed, its drivers live in /Applications/STISC/MoldSign/native_lib. Semna looks there last, and on administrator accounts asks you to choose that folder in Settings, so it never loads a file another program could have replaced.",
    deviceLink: "Device page",
  },
  windows: {
    title: "Semna for Windows",
    metaTitle: "Semna for Windows, coming soon",
    description: "Semna for Windows is in progress. Until then, Semna runs on Macs with Apple Silicon and Intel. Watch releases on GitHub.",
    lede: "The Windows version is in progress. We do not collect email addresses, so the simplest way to hear when it lands is to watch releases on GitHub.",
    body: "Until then, on Windows keep using the STISC apps. On a Mac, Semna already works.",
  },
  linux: {
    title: "Semna for Linux",
    metaTitle: "Semna for Linux, coming soon",
    description: "Semna for Linux is in progress. Until then, Semna runs on Macs with Apple Silicon and Intel. Watch releases on GitHub.",
    lede: "The Linux version is in progress. We do not collect email addresses, so the simplest way to hear when it lands is to watch releases on GitHub.",
    body: "The code is open. If you want to help with the port, start a discussion on GitHub.",
  },
  notFound: {
    title: "Page not found",
    text: "The address may be wrong, or the page has moved.",
    cta: "Back to the home page",
  },
  footer: {
    tagline: "Digital signatures on a Mac, with your own token.",
    product: "Product",
    help: "Help",
    legal: "Legal",
    projectOf: "A project by",
    rights: "Code under the MIT licence.",
    contact: "Contact",
  },
  legal: {
    updated: "Last updated: 28 November 2026",
  },
  privacy: {
    title: "Privacy policy",
    metaTitle: "Privacy policy",
    description: "Semna runs only on your Mac and stores no data on any server. The semna.md website uses no cookies and no analytics.",
    lede: "In short: the Semna app sends your documents and data nowhere, and this website uses no cookies and no analytics.",
    sections: [
      {
        id: "operator",
        h: "Who is responsible for the site and the app",
        blocks: [
          { t: "p", text: "The semna.md website and the Semna app are a project of „BYTEET SYSTEMS” S.R.L., IDNO 1026600013920, Chișinău, Republic of Moldova. For questions about personal data, write to [info@byteet.md](mailto:info@byteet.md). For technical issues, use [GitHub](https://github.com/Byteet/semna/issues)." },
        ],
      },
      {
        id: "app",
        h: "The app runs only on your Mac",
        blocks: [
          { t: "p", text: "Semna has no accounts and sends no telemetry, and there is no analytics of any kind. We never receive your documents, certificates, PIN or history, because the app does not send them anywhere." },
          { t: "list", items: [
            "**Your PIN** goes only to the token. If you choose to save it, it stays in this Mac's Keychain, opens only with Touch ID or your login password, and is never sent anywhere. A saved PIN the token rejects is deleted at once.",
            "**Signing history** is kept on the Mac: the file's name and location, date, signer, format, and SHA-256 fingerprints of the file and the certificate. It holds no document contents. You can turn it off in Settings and clear it at any time.",
            "**The website request log** is kept on the Mac too, without document contents.",
            "**Spotlight.** If you turn it on, Semna adds the file name, signing date and format of the documents you sign to the Mac's own Spotlight index. The index stays on the Mac, and turning the option off removes the entries.",
            "**The token helper.** If you choose to open Semna when a token is plugged in, a small helper starts with your Mac and waits for a USB token or card reader. It runs only on the Mac, connects to nothing and does nothing else.",
            "**Updates.** Semna does not update itself. It only tells you when a new version exists, as described below.",
          ] },
        ],
      },
      {
        id: "network",
        h: "The only network connections the app makes",
        blocks: [
          { t: "list", items: [
            "**Timestamp (TSA).** When you choose to add a timestamp, Semna sends the timestamp server the document's fingerprint and a random number, never the document. The national server is the default, and you can change it in Settings.",
            "**Revocation check (OCSP and CRL).** When verifying (on by default, you can turn it off in Settings) and when adding long-term validation data, Semna asks the certificate's issuer whether it was revoked. Addresses come only from certificates that chain to the Moldovan trust list. The issuer learns which certificate was checked.",
            "**Website signing.** Off by default. When you turn it on, Semna listens only on 127.0.0.1, your own Mac, on ports 18443 and 18480, and answers only the websites you allow. The signature you approve goes to that website, whose own privacy policy then applies.",
            "**Update check.** Once a day, unless you turn it off in Settings, Semna asks semna.md/latest.json for the newest version number. Nothing about you, your token or your documents is sent. Vercel, our host, sees the request's IP address like any visit to a website, as described under Hosting provider logs below.",
            "**Website icons.** In Websites, Semna downloads each allowed website's icon directly from that website, never through another service, and keeps it on the Mac.",
            "**Proxy.** If you set a proxy in Semna or in macOS, the connections above go through it.",
          ] },
          { t: "p", text: "The code is open, so anyone can check these statements on [GitHub](https://github.com/Byteet/semna). Technical details are on the [Security](@security) page." },
        ],
      },
      {
        id: "website",
        h: "This website: no cookies, no analytics",
        blocks: [
          { t: "p", text: "semna.md sets no cookies, does not use the browser's local storage, and has no analytics, tracking pixels or third party scripts. Fonts are served from the same server, so your browser contacts no other service. That is why we do not ask for cookie consent and you see no banner." },
        ],
      },
      {
        id: "hosting",
        h: "Hosting provider logs",
        blocks: [
          { t: "p", text: "The site is hosted by Vercel Inc. Like any web server, Vercel processes technical request data such as your IP address, browser type, requested page and time, to deliver the site and protect it from abuse. We do not use this data for profiling or advertising. Vercel keeps it and may process it outside the Republic of Moldova, under its [privacy policy](https://vercel.com/legal/privacy-policy). The same applies to the app's daily update check, which is a request to semna.md." },
          { t: "p", text: "The legal basis is our legitimate interest in running a safe, working website, under the personal data protection law of the Republic of Moldova, including Law no. 133/2011, and for visitors in the European Union, Article 6(1)(f) of Regulation (EU) 2016/679 (GDPR)." },
        ],
      },
      {
        id: "links",
        h: "Links to other websites",
        blocks: [
          { t: "p", text: "When you open GitHub, a driver manufacturer's site or any other external site, that site's own privacy policy applies." },
        ],
      },
      {
        id: "rights",
        h: "Your rights",
        blocks: [
          { t: "p", text: "You have the right to access, rectify, erase, restrict and object to the processing of your personal data, and to complain to the National Center for Personal Data Protection of the Republic of Moldova or, if you are in the European Union, to the supervisory authority of your country. We hold no visitor data beyond the hosting logs described above. For any request, write to [info@byteet.md](mailto:info@byteet.md)." },
        ],
      },
      {
        id: "changes",
        h: "Changes",
        blocks: [
          { t: "p", text: "If anything changes, we update this page and the date above." },
        ],
      },
    ] as Section[],
  },
  terms: {
    title: "Terms of use",
    metaTitle: "Terms of use",
    description: "Semna is free, open source under the MIT licence and provided as is. It issues no certificates, is not a trust service provider and is not affiliated with STISC.",
    lede: "Semna is free and open source. You use it at your own risk, and the legal effect of a signature comes from your qualified certificate, not from the app.",
    sections: [
      {
        id: "what",
        h: "What Semna is",
        blocks: [
          { t: "p", text: "Semna is a macOS app and a command-line tool that use your USB token to sign, verify, encrypt and decrypt files. Both are developed by Byteet („BYTEET SYSTEMS” S.R.L.) and published with their source code on [GitHub](https://github.com/Byteet/semna)." },
        ],
      },
      {
        id: "license",
        h: "Licence and no warranty",
        blocks: [
          { t: "p", text: "Semna is distributed free of charge under the [MIT licence](https://github.com/Byteet/semna/blob/main/LICENSE). The software is provided \"as is\", without warranty of any kind, express or implied, including but not limited to the warranties of merchantability, fitness for a particular purpose and noninfringement. To the extent permitted by law, the authors and copyright holders are not liable for any claim, damages or other liability arising from the use of the software." },
        ],
      },
      {
        id: "trust",
        h: "Semna is not a trust service provider",
        blocks: [
          { t: "p", text: "Semna issues no certificates, holds no keys and is not a trust service provider within the meaning of Law no. 124/2022 on electronic identification and trust services. The legal effect of an electronic signature comes from the qualified certificate issued by an authorized provider, such as STISC, and from the device that holds your key, which is your token. Semna is only the program that asks your token to sign the document you chose, in the standard PAdES, XAdES and CAdES formats." },
          { t: "p", text: "We do not claim that Semna is certified or approved by any authority. If a recipient or an institution requires a particular program or format, check their requirements." },
        ],
      },
      {
        id: "responsibility",
        h: "What remains your responsibility",
        blocks: [
          { t: "list", items: [
            "You are responsible for the documents you sign. Read the document before entering your PIN.",
            "Keep your PIN and PUK secret. Semna never sends them anywhere and cannot recover them. If you save the PIN in the Keychain, anyone who can unlock your Mac account can sign with it, so only do this on a Mac that is yours alone.",
            "If you turn on unattended signing in the semna command-line tool, anything that can start it with those settings can sign with that certificate. Keep it for machines and processes you control.",
            "Approve a request from a website only if you started it on that website.",
            "Install drivers only from your token's manufacturer. Drivers are the manufacturers' programs, under their own licences, and are not part of Semna.",
          ] },
        ],
      },
      {
        id: "independence",
        h: "Independence and trademarks",
        blocks: [
          { t: "p", text: "Semna is an independent project, not affiliated with or endorsed by STISC, MSign, MPass, maib or any public authority. STISC's terms (section 10.4) state that STISC is not responsible for damage caused by applications other than its own. Semna is one of those: its code is open so anyone can inspect it, and it is provided as is." },
          { t: "p", text: "MoldSign is a name of its owner. macOS, Finder, Spotlight, Shortcuts and Touch ID are trademarks of Apple Inc., Windows of Microsoft Corporation, Linux of Linus Torvalds. Other names belong to their owners. We use them only to describe compatibility." },
        ],
      },
      {
        id: "site",
        h: "Information on this website",
        blocks: [
          { t: "p", text: "The guides and answers on this website are for orientation. They may contain mistakes or fall behind changes on other websites, and they are not legal advice. If you spot a mistake, tell us on [GitHub](https://github.com/Byteet/semna/issues)." },
        ],
      },
      {
        id: "law",
        h: "Governing law and contact",
        blocks: [
          { t: "p", text: "These terms are governed by the law of the Republic of Moldova, without limiting the rights that mandatory rules of your country give you. Contact: [info@byteet.md](mailto:info@byteet.md)." },
        ],
      },
    ] as Section[],
  },
};
