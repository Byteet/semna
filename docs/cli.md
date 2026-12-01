# semna command-line tool

`semna` signs, verifies, encrypts and decrypts documents with a Moldovan STISC USB token from the terminal,
using the same code as the Semna app. It runs on macOS 15 or later, on Apple Silicon and Intel.

It needs the PKCS#11 driver of your token, installed from the token's maker or STISC, exactly as the app
does. Run `semna drivers` to see what is found.

## Install

```sh
# Homebrew (once the tap is published)
brew install byteet/tap/semna

# Or from the release archive
tar -xzf semna-1.0.0-macos.tar.gz
sudo install -m 755 semna-1.0.0-macos/semna /usr/local/bin/semna
semna --version
```

Building from source: `swift build -c release --product semna-cli`, then copy `.build/release/semna-cli` to a
folder on your `PATH` as `semna`. (The build product is called `semna-cli` so it does not clash with the
app's `Semna` binary on a case-insensitive disk.)

To skip `sudo`, add an alias instead. Run this in the `semna` folder after building:

```sh
echo "alias semna='$PWD/.build/release/semna-cli'" >> ~/.zshrc
source ~/.zshrc
semna --version
```

The alias only exists in your interactive shell, so give MCP clients the full path to `semna-cli`.

## Quick start

```sh
semna drivers                    # which token drivers are installed and loading
semna tokens                     # connected tokens
semna certs                      # certificates with their SHA-256
semna sign contract.pdf          # PAdES, timestamped, saved as contract-signed.pdf
semna verify contract-signed.pdf
```

The PIN is asked on the terminal with echo off.

## Commands

| Command | What it does |
| --- | --- |
| `semna drivers` | Each known driver: where it was found, whether it loads, Cryptoki version, slots. Copies that this account could modify are listed as refused. |
| `semna tokens` | Connected tokens: label, maker, serial, PIN state. |
| `semna certs [--token <serial-or-label>]` | Certificates with SHA-256, subject, issuer, validity, key usage. |
| `semna export-cert --cert <sha256> --out me.cer [--pem]` | Saves a certificate from the token (DER, or PEM with `--pem`). |
| `semna sign <input> [output] [options]` | Signs a file (see below). |
| `semna verify <file> [--original <file-or-folder>] [--online-revocation]` | Checks a signed PDF, XAdES `.xml` or CAdES `.p7s`/`.p7m`. |
| `semna encrypt <in> <out> [--password-stdin \| --cert recipient.cer]` | Encrypts for a password (MoldSign's format) or for a certificate (CMS `.p7m`). |
| `semna decrypt <in> <out> [--password-stdin \| --token [--cert <sha256>]]` | Decrypts with the password or with the token. |
| `semna capabilities [--json]` | What this build supports, including exit codes. |
| `semna mcp --root name=/folder` | Runs the MCP server for AI assistants, see [mcp.md](mcp.md). |
| `semna --version` | Prints the version. |

Every command accepts `--json` for machine-readable output on stdout, and `--help`.

### Choosing the certificate

`--cert` takes the certificate's SHA-256 from `semna certs`, either in full or as a unique prefix of at least
8 hex digits. It can be left out when the connected tokens hold exactly one certificate that can sign (or
decrypt). Expired certificates and CA certificates are never chosen for signing.

### sign

```sh
semna sign report.pdf                                  # PAdES-T: report-signed.pdf
semna sign report.pdf --stamp --reason "Aprobat" --location "Chișinău"   # visible stamp, lower right of page 1
semna sign report.pdf --stamp --page 3 --ltv           # stamp on page 3, add long-term validation data (PAdES-LT)
semna sign invoice.xml                                 # XAdES detached: invoice-signature.xml
semna sign invoice.xml --enveloping                    # XAdES with the file inside the signature
semna sign invoice.xml --xades-c                       # XAdES-C (certificate and revocation references)
semna sign data.zip --format cades                     # CAdES detached: data.zip.p7s
semna sign data.zip --format cades --enveloping        # CAdES attached: data.zip.p7m
semna sign report.pdf signed/report.pdf --cert 3fa4c1d2 --no-timestamp
```

| Option | Meaning |
| --- | --- |
| `--format pades\|xades\|cades` | Default: `pades` for a PDF, `xades` for anything else (as in the app). |
| `--cert <sha256>`, `--token <serial-or-label>` | Which certificate, and optionally which token. |
| `--no-timestamp` | Sign without a timestamp. By default every signature is timestamped. |
| `--tsa <url>` | Timestamp server. Default: the one set in the Semna app, else `http://tsp.pki.gov.md/moldsign2/`. |
| `--ltv` | PAdES only: add long-term validation data. Needs a timestamp. |
| `--xades-c` | XAdES only: add complete certificate and revocation references. Needs a timestamp. |
| `--enveloping` | XAdES: embed the file. CAdES: attached `.p7m`. |
| `--stamp [--page <n>]` | PAdES only: visible stamp in the lower right of page n (default 1). |
| `--reason`, `--location` | Signature reason and location. Defaults come from the app's settings. |
| `--pin-stdin` | Read the PIN from the first line of standard input. |

The output name defaults to the app's suggestion beside the input (`report-signed.pdf`, `data.zip.p7s`,
`invoice-signature.xml`), numbered `-2`, `-3`... if taken. **An existing file is never overwritten**: an
explicit output path that exists is an error, and the file is written to a temporary name and moved into
place only if that name is still free.

Before the token is touched, the inputs, options and output are checked. Then the PIN is checked with one
login. A wrong PIN stops the command (exit 3) with nothing written, and it is **never retried**. If the
timestamp server cannot be reached, nothing is written (exit 6); sign again with `--no-timestamp` if that is
acceptable.

### verify

```sh
semna verify contract-signed.pdf
semna verify invoice-signature.xml --original ~/Documents/invoices/   # folder holding the signed file
semna verify data.zip.p7s --original data.zip
semna verify contract-signed.pdf --online-revocation --json
```

A detached signature (XAdES detached, `.p7s`) is checked against the signed file. By default it is looked up
beside the signature under the name the signature refers to; `--original` points at the file or its folder.

Revocation is not checked online unless `--online-revocation` is given (the app checks it by default).

The result is a **verdict**:

| Verdict | Meaning | Exit |
| --- | --- | --- |
| `valid` | Every signature is intact, made with a certificate that chains to the Moldovan trust list, and any timestamp is valid. | 0 |
| `invalid` | At least one signature does not match the signed bytes. | 2 |
| `untrusted` | Intact, but a certificate or timestamp is not trusted (unknown issuer, expired at signing time, revoked). | 2 |
| `incomplete` | A signature could not be fully checked, usually because the signed file is missing. | 2 |
| `none` | No signature found. | 2 |

In JSON output, `"ok": true` only means the check ran. Read `"verdict"` (or the convenience boolean
`"valid"`), never `"ok"`, to decide whether a document is validly signed. Each signature also lists
`status`, `problems` (what set the status) and `warnings` (notes that do not change it, such as
`changed_after_signing` when later PDF revisions follow a signature).

```json
{
  "ok": true,
  "verdict": "valid",
  "valid": true,
  "type": "pdf",
  "signature_count": 1,
  "signatures": [
    { "index": 1, "status": "valid", "format": "PAdES-T", "problems": [], "warnings": [],
      "signer": { "common_name": "Ion Popescu", "sha256": "…", "issuer": "…" },
      "signed_at": "2026-11-28T10:15:00Z",
      "timestamp": { "present": true, "valid": true, "time": "2026-11-28T10:15:02Z" } }
  ]
}
```

`--trust-anchor <root.cer>` adds a root certificate to the trust list, for example a test PKI.

### encrypt and decrypt

```sh
semna encrypt offer.pdf offer.pdf.p7m --cert colleague.cer        # only the colleague's token can open it
semna decrypt offer.pdf.p7m offer.pdf                             # uses your token, asks for the PIN
semna encrypt notes.txt notes.txt.symmetric.p7m                   # asks for a password twice
printf '%s\n' "$PASSWORD" | semna decrypt notes.txt.symmetric.p7m notes.txt --password-stdin
```

Without an option, `decrypt` uses the token for a file encrypted for a certificate and asks for the password
otherwise. Decrypted files are written with mode 0600. MoldSign's password format has no authentication tag:
a wrong password is reported as exit 3 in nearly every case, but cannot be detected with certainty.

## PINs and passwords

- On a terminal, the PIN is prompted with echo off (`readpassphrase`).
- In scripts, pipe it on standard input with `--pin-stdin` (`--password-stdin` for passwords). Only the
  first line is read.
- A PIN is **never** accepted as an argument (`--pin` is refused with an explanation) or from an environment
  variable, because both are visible to other programs.
- Without a terminal and without `--pin-stdin`, the command stops instead of guessing.
- On a wrong PIN the command stops at once. Nothing retries automatically, so a script cannot lock the token.

```sh
# A script that keeps the PIN in the macOS keychain:
security find-generic-password -s semna-pin -a token -w | semna sign report.pdf --pin-stdin --json
```

## Drivers and settings

By default `semna` uses the same drivers as the app: the folder chosen in the app's Settings, then the
official install locations (copies this user account could modify are refused), then drivers added one by one
in Settings. It also reads the app's timestamp server, default reason, location and signature algorithm. It
never writes the app's settings.

- `--driver /path/to/libdriver.dylib` uses exactly that driver (repeatable) and skips the search.
- `--no-app-settings` ignores the app's settings.

## Exit codes

| Code | Meaning |
| --- | --- |
| 0 | Success. For `verify`: every signature is valid. |
| 1 | Usage or input error, refused overwrite, unreadable file, or any other failure. |
| 2 | `verify`: verdict is `invalid`, `untrusted`, `incomplete` or `none`. |
| 3 | Wrong PIN or password. Never retried. |
| 4 | PIN (or PUK) locked. Unlock it with the PUK in the Semna app. |
| 5 | No driver, no token, or the certificate or its key is not on a connected token. |
| 6 | Timestamp server or revocation service failure. Nothing was written. |
| 7 | Certificate expired, revoked, or not meant for this operation. |

With `--json`, errors are printed on stdout as
`{"ok": false, "error": {"code": 3, "kind": "wrong_pin", "message": "…"}}`, and the message also goes to stderr.

## Development

```sh
scripts/test.sh                                # builds MockToken and semna-cli, runs all tests
swift build --product MockToken
MOCK_TOKEN_DIR=interop/work/cli/pki .build/debug/semna-cli certs --driver "$PWD/.build/debug/libMockToken.dylib"
scripts/package-cli.sh --unsigned              # local universal archive, no signature
```

MockToken is a test-only PKCS#11 module with a software key (user PIN 1234). It is never shipped.
