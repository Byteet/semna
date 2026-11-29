<h1 align="center">
  <a href="https://semna.md"><img src="docs/assets/icon.png" alt="Semna" width="64" valign="middle" /></a> Semna
</h1>

<p align="center">
  <a href="https://github.com/Byteet/semna/releases/latest"><img src="https://img.shields.io/badge/release-coming%20soon-1D1B1B?style=flat" alt="Latest release" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-1D1B1B?style=flat" alt="License: MIT" /></a>
  <img src="https://img.shields.io/badge/macOS%2015%2B%20%C2%B7%20Apple%20Silicon%20%C2%B7%20Intel-1D1B1B?style=flat" alt="Platform: macOS 15 or later on Apple Silicon and Intel" />
  <img src="https://img.shields.io/badge/Windows%20%C2%B7%20Linux-soon-A3262A?style=flat" alt="Windows and Linux: not available yet" />
  <img src="https://img.shields.io/badge/languages-RO%20%C2%B7%20RU%20%C2%B7%20EN-1D1B1B?style=flat" alt="Languages: Romanian, Russian, English" />
  <img src="https://img.shields.io/badge/telemetry-none-A3262A?style=flat" alt="No telemetry" />
</p>

<p align="center">
  <sub><b>English</b> · <a href="README.ro.md">Română</a> · <a href="README.ru.md">Русский</a></sub>
</p>

<h2 align="center">Your USB signature token, native on the Mac.</h2>

<p align="center">
  Semna signs with the USB tokens issued by STISC (SafeNet eToken, ePass2003, bit4id), natively on Macs with Apple Silicon or Intel. Sign and verify PDFs and other files, and sign on msign.gov.md: Semna answers on the same local address as MoldSign Server, so the site finds it where it expects to. Free and open source. No Java, no account, and nothing leaves your Mac unless a signature needs a timestamp or a certificate check, apart from a daily update check you can turn off.
</p>

<p align="center"><sub>Works with STISC USB tokens. The electronic ID card (eID) is not supported.</sub></p>

<h3 align="center"><a href="https://github.com/Byteet/semna/releases/latest"><ins>Download for macOS</ins></a> &nbsp;·&nbsp; <a href="https://semna.md/en"><ins>semna.md</ins></a> &nbsp;·&nbsp; <a href="https://semna.md/en/guides"><ins>Guide →</ins></a></h3>

<p align="center">
  <img src="docs/assets/readme-hero.png" alt="Semna on macOS: the connected token with its certificate, and a PDF ready to sign" width="960" />
</p>

## Features

<table>
<tr>
<td width="50%" valign="middle">

### Sign PDFs

PAdES signatures that open in any PDF reader, with an optional trusted timestamp and long-term validation data. Drag to place a visible stamp, follow each signing step as the token works, and add as many signatures as the document needs.

[Docs →](https://semna.md/en/guides#sign-pdf)

</td>
<td width="50%"><img src="docs/assets/features/sign-pdf.png" alt="Placing a visible signature stamp on a PDF page" width="100%" /></td>
</tr>
<tr>
<td width="50%"><img src="docs/assets/features/sign-files.png" alt="Signing several files with one XAdES signature" width="100%" /></td>
<td width="50%" valign="middle">

### Sign any file

XAdES-BES, XAdES-T and XAdES-C, detached, embedded or added to an existing signature, plus CAdES (.p7s and .p7m). RSA with SHA-256, SHA-384 or SHA-512, and RSA-PSS when the token supports it. Or right-click a file in Finder and choose Sign with Semna.

[Docs →](https://semna.md/en/guides#sign-files)

</td>
</tr>
<tr>
<td width="50%" valign="middle">

### Verify

Checks PDF, XAdES and CAdES signatures for integrity, the Moldovan trust list, timestamps and, optionally, online revocation, and shows the result as a certificate with every signature on a timeline. Export a PDF report or save the exact version that was signed.

[Docs →](https://semna.md/en/guides#verify)

</td>
<td width="50%"><img src="docs/assets/features/verify.png" alt="A verified signature with signer, timestamp and trust check" width="100%" /></td>
</tr>
<tr>
<td width="50%"><img src="docs/assets/features/websites.png" alt="Approving a signature requested by a website" width="100%" /></td>
<td width="50%" valign="middle">

### Sign on websites

Off by default. When turned on, Semna answers where websites expect MoldSign Server. You see the site and the document and confirm every signature, and only websites on your list can ask. Each site shows with its own icon, and PDFs signed for websites can carry a stamp if you want one.

[Docs →](https://semna.md/en/guides#websites)

</td>
</tr>
<tr>
<td width="50%" valign="middle">

### Your token

Detected within seconds, and Semna can open by itself when you plug it in. The token card shows your certificate and the time left, with token details, change PIN or PUK, unblock a locked PIN with the PUK, and an optional saved PIN in the Keychain for Touch ID.

[Docs →](https://semna.md/en/guides#token)

</td>
<td width="50%"><img src="docs/assets/features/token.png" alt="The connected token with its certificates and expiry date" width="100%" /></td>
</tr>
<tr>
<td width="50%"><img src="docs/assets/features/batch.png" alt="Signing a batch of PDFs with per-file results" width="100%" /></td>
<td width="50%" valign="middle">

### Batch signing

Sign many PDFs with one PIN entry and see the result for each file. Existing files are never replaced, and a copy of every signed file can also go to a folder you choose.

[Docs →](https://semna.md/en/guides#batch)

</td>
</tr>
<tr>
<td width="50%" valign="middle">

### Encrypt and secure delete

Encrypt with a password in MoldSign's AES format or for a certificate holder (CMS). Overwrite files before deleting them, with an honest note about what that can and cannot do on an SSD.

[Docs →](https://semna.md/en/guides#protect)

</td>
<td width="50%"><img src="docs/assets/features/protect.png" alt="Encrypting a file for the holder of a certificate" width="100%" /></td>
</tr>
<tr>
<td width="50%"><img src="docs/assets/features/history.png" alt="The local, searchable signing history" width="100%" /></td>
<td width="50%" valign="middle">

### History

A local, searchable and sortable log of what you signed, with a check for files changed since and CSV export. It stores no document contents and can be turned off. Signed documents can also be found with Spotlight, if you turn that on.

[Docs →](https://semna.md/en/guides#history)

</td>
</tr>
</table>

Also part of your Mac:

- **Finder:** right-click a file and choose Sign with Semna or Verify with Semna, or drop files on the Dock icon (signed files go to Verify, others to Sign).
- **Shortcuts:** Sign with Semna, Verify signatures and Open signing history actions.
- **`semna://` links:** `semna://sign?file=…`, `semna://verify?file=…` and `semna://history` open a screen with the files on it. Signing still needs your review and PIN.
- **Spotlight** search of signed documents (file name, signing date and format only), off by default.
- **Open when a token is plugged in**, off by default. A small helper waits for the token and does nothing else.
- **Saved PIN** in the Mac's Keychain, confirmed with Touch ID or your login password, off by default and never sent anywhere.
- **Update check:** once a day Semna asks semna.md for the newest version number. You can turn it off, and it never updates by itself.
- **Command line and AI agents:** the [`semna` tool](docs/cli.md) signs and verifies from the terminal, and [`semna mcp`](docs/mcp.md) lets an AI assistant check documents and hand them to you for signing.
- Designed for the latest macOS, with Liquid Glass, and an interface in Romanian, Russian and English.

## Privacy

Everything happens on your Mac. Semna has no telemetry, no analytics and no accounts, and we collect no data. The only network connections it makes are:

- **Timestamps**, when you ask for one, to the timestamp server set in Settings (the national server by default).
- **OCSP and CRL** certificate status checks, to addresses taken only from certificates that chain to the Moldovan trust list.
- **The website bridge**, only if you turn it on. It listens on this Mac (127.0.0.1) and never connects out.
- **The update check**, once a day unless you turn it off: a request to `https://semna.md/latest.json` for the newest version number. Nothing about you, your token or your documents is sent. Vercel, which hosts semna.md, sees the IP address like any website visit.
- **Website icons** in Websites, downloaded directly from each allowed website, never through another service, and kept on the Mac.

The signing history and the website activity log stay on your Mac and hold no document contents. Your PIN goes only to the token. If you choose to save it, it stays in the Mac's Keychain, opens only with Touch ID or your login password, and is never sent anywhere. The Spotlight index is local, and the helper that watches for tokens runs only on your Mac.

## Install

1. Download `Semna-<version>.dmg` from [GitHub Releases](https://github.com/Byteet/semna/releases/latest) or [semna.md](https://semna.md/en). Each release lists the DMG's SHA-256. [How to check the download](https://semna.md/en/open-source).
2. Open it and drag Semna to Applications. Releases are signed with a Developer ID and notarized by Apple.
3. Install the driver for your token (below), plug the token in, and open Semna.

Coming from MoldSign? Your token and PIN stay the same: [switching from MoldSign](https://semna.md/en/switch-from-moldsign).

Requires macOS 15 or later, on a Mac with Apple Silicon or Intel (one universal app).

### Token drivers

Semna talks to your token through the PKCS#11 driver made by the token's manufacturer, and does not include any. Install the driver for your token from its official source. The [driver guide on semna.md](https://semna.md/en/drivers) explains which one you need, and [`docs/drivers.json`](docs/drivers.json) lists every library, install path and source we know of.

| Token | Driver | Apple Silicon | Intel |
| --- | --- | --- | --- |
| SafeNet eToken, Thales IDPrime | SafeNet Authentication Client | Yes | Yes |
| bit4id | bit4id middleware | Yes | Yes |
| Feitian ePass2003 | EnterSafe Castle | Yes | Yes |
| ACS CryptoMate64, CryptoMate Nano | ACOS5 PKCS#11 | No, the only known macOS driver is Intel only | Yes |

Semna finds drivers by itself. It looks, in this order, in the driver folder you chose in Settings (optional), inside the app (local development builds only), and where the official installers put them, including MoldSign's own driver folder. The first copy found for each driver wins, and Settings shows where each one was found.

A driver runs inside Semna and sees the PIN, so drivers found automatically are only loaded from places your user account cannot change. Admin accounts can change `/Applications`, so for them a copy inside `/Applications` (MoldSign's `native_lib`, for example) is listed but not loaded until you choose its folder in Settings yourself.

## What Semna replaces

| | MoldSign Desktop and Server | Semna |
| --- | --- | --- |
| Runtime | Java, with its own runtime | Native Swift and SwiftUI, universal (Apple Silicon and Intel) |
| Sign PDF (PAdES) | Yes | Yes |
| XAdES | Yes | Yes |
| CAdES (.p7s, .p7m) | No | Yes |
| Verify signatures | Yes | Yes |
| Signing on websites | MoldSign Server, a separate app | Built in, off until you turn it on |
| Password encryption | Yes | Yes, same AES format |
| Secure delete | Yes | Yes |
| Certificate renewal through STISC | Yes | No, links to STISC |
| Card management (initialize, reset, import, CSR) | Yes | No, on purpose |
| Windows | Yes | Not yet |

Semna and MoldSign Server cannot answer websites at the same time, because both use `localhost.cts.md:18443`. Semna can stop MoldSign Server's login item and move it aside, and can restore it.

## Signing on websites

Off by default. Turn it on from Websites in the toolbar. Semna then answers on `https://localhost.cts.md:18443`, where sites expect MoldSign Server, and on `http://localhost.cts.md:18480`, which some sites such as business.maib.md use. Safeguards, in [`BrowserBridge.swift`](Sources/SemnaCore/BrowserBridge.swift) and [`LocalIdentity.swift`](Sources/SemnaCore/LocalIdentity.swift):

- Its own self-signed certificate, valid for `localhost.cts.md` only and not a certificate authority. The key is created non-extractable. STISC's key is never used.
- Listens on 127.0.0.1 only, TLS 1.2 or later on the secure port.
- An exact allowlist of https origins with no wildcards, starting with msign.gov.md and extended by you. CORS only for that origin, and a Host check against DNS rebinding.
- A Semna window shows the site and the document for every signature. The PIN is never kept in memory between signatures: each one needs the PIN, or Touch ID if you saved it in the Keychain. One request at a time, 10 minute expiry.
- Results stay in memory, are returned once, and only to the site that asked. `httpCallBackURL` is ignored.

## Network details

- **Timestamps:** https is tried first. The national server only serves port 80, so Semna falls back to http. A reply is accepted only if it matches the document digest and a random nonce, is correctly signed, and comes from a timestamp authority on the trust list. Someone on the network can block a timestamp or see that one was requested along with the document hash, but cannot forge one.
- **OCSP and CRL:** addresses come only from certificates that chain to the trust list, so a signed file cannot make your Mac call an address of its choosing. Everything fetched over http is signed by its issuer and checked before use.
- **Proxy:** set in Settings, otherwise the macOS proxy is followed. It is never used for the local website bridge.

## Build from source

Requires Xcode 26 or later. The app runs on macOS 15 or later.

```sh
./scripts/build-app.sh      # builds build/Semna.app, universal (arm64 + x86_64)
open build/Semna.app
swift build -c release --product semna-cli   # the command-line tool, see docs/cli.md
```

`SEMNA_ARCHS=arm64 ./scripts/build-app.sh` builds one architecture, which is quicker while iterating.

`build-app.sh` signs with the first Apple Development identity in your keychain, so macOS treats each rebuild as the same app and keychain access survives. `SEMNA_SIGN_ID` picks another identity and `SEMNA_SIGN_ID=-` signs ad-hoc. Hardened runtime is off in these local builds.

For development you can put drivers in an optional `Vendor/drivers` folder. It is ignored by git, and when it exists `build-app.sh` copies its contents into `Semna.app/Contents/Frameworks`. Never distribute such a build: vendor drivers are proprietary.

`./scripts/release.sh` builds a public release: no drivers bundled, hardened runtime with only the `disable-library-validation` entitlement (so drivers signed by their makers can load), Developer ID signature, a DMG, notarization and stapling. It needs a Developer ID Application certificate and notary credentials stored once in the keychain as the profile `semna-notary`, from either an App Store Connect API key or an Apple ID with an app-specific password. The script header shows both commands.

### Layout

- `Sources/CPKCS11`: C declarations for PKCS#11, and the PC/SC reader check
- `Sources/SemnaCore`: tokens, driver discovery, DER, CMS, timestamps, PDF, XAdES, encryption, secure delete. No UI.
- `Sources/Semna`: the SwiftUI app
- `Sources/SemnaLauncher`: the optional login helper that opens Semna when a token is plugged in
- `Sources/SemnaCLIKit`, `Sources/SemnaCLI`: the `semna` command-line tool and its MCP server
- `Sources/MockToken`: test-only PKCS#11 module with a software key, never bundled
- `scripts/gen-trust.mjs`: regenerates the embedded list of Moldovan certificate authorities

## Tests

```sh
./scripts/test.sh                # unit suite against a mock PKCS#11 token
node scripts/check-strings.mjs   # every UI string in English, Romanian and Russian
node scripts/check-link.mjs      # whether the local website bridge answers, and in which formats
./interop/run.sh                 # optional: cross-checks output with MoldSign's own libraries
```

None of them touches a real token. `interop/run.sh` is optional and needs MoldSign installed by you (it reads the Java libraries MoldSign ships, from `/Applications/STISC/MoldSign/lib` or `MOLDSIGN_LIB`), an arm64 JDK and OpenSSL. It validates Semna's PDFs, XAdES and CAdES with MoldSign's iText, BouncyCastle and IAIK libraries and the JDK. The test PKI it creates under `interop/work` is disposable and ignored by git.

## Security

Please report vulnerabilities privately through [GitHub Security Advisories](https://github.com/Byteet/semna/security/advisories/new), not in public issues. See [SECURITY.md](SECURITY.md).

## Known gaps

- **Browser signing** was tested on msign.gov.md only, and is not an official STISC integration.
- **Certificate renewal** through STISC's service is not implemented. MoldSign's version deletes keys and certificates from the token before generating new ones, which cannot be tested safely. Semna warns before expiry and links to STISC instead.
- **Card operations not implemented:** reset card, initialize card, delete certificates, delete uncertified keys, import certificate, create CSR. They can destroy what is on a token.
- **Left out on purpose:** keeping the PIN in memory between signatures (a saved PIN lives only in the Keychain, behind Touch ID or your password), SHA-1 signing except as noted below, wildcard or http website origins, updating itself (Semna only tells you about a new version), and the local file routes MoldSign offers to websites.
- **Long-term validation and XAdES-C** are tested against a local OpenSSL certificate authority and MoldSign's iText and IAIK libraries, not yet against the live Moldovan OCSP and CRL services. When those services fail, long-term data is skipped and Semna says so. XAdES-C stops instead, as MoldSign does.
- **Older password files** (3DES, DES, RC2) can be read but are never created. These formats have no integrity check, so about 1 wrong password in 256 produces garbage instead of an error.
- **SHA-1** is used only when a website explicitly asks for it, on a request of 4 KB or less that is not a PDF, as mpass.gov.md does at sign-in. The approval window says so. PDFs, longer data and the Sign screen always use SHA-256 or stronger.
- **RSA keys only.**
- **The electronic ID card (eID)** is not supported, only STISC USB tokens.
- **ACS CryptoMate tokens** work when Semna runs on an Intel Mac. On Apple Silicon they cannot, because their only known macOS driver has no Apple Silicon version, and Semna says so.
- **The command-line tool** is not released yet. Build it from source for now.
- **Driver install paths** for Feitian and ACS are not all confirmed by public sources. See `docs/drivers.json`, and use the driver folder in Settings if yours is elsewhere.
- Files are processed in memory, so very large files need matching RAM.
- **Windows and Linux** versions are not available yet.

## Not affiliated

Semna is an independent project. It is not affiliated with, endorsed by or supported by STISC or any token manufacturer. MoldSign is a name of its owner, and other product names belong to their owners. They are used here only to describe compatibility. For certificates, renewals and blocked PUKs, contact STISC.

## License

[MIT](LICENSE). Token drivers are not part of this repository and keep their makers' licenses.

<br />

<p align="center">
  <a href="https://byteet.md">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="docs/assets/byteet_light_logo.svg" />
      <img src="docs/assets/byteet_dark_logo.svg" alt="Byteet" width="120" />
    </picture>
  </a>
  <br />
  <sub>Made by Byteet</sub>
</p>
