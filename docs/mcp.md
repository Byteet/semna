# Semna MCP server

`semna mcp` lets an AI assistant (Claude Desktop, Claude Code, Cursor, Codex and other MCP clients) check
signed documents and hand documents to the Semna app for signing. It speaks the
[Model Context Protocol](https://modelcontextprotocol.io) over stdio: JSON-RPC 2.0, one message per line.

By default the assistant **cannot sign**. It can open a document on the Semna app's Sign screen, where the
person reviews it, enters the PIN and signs. Unattended signing exists for narrow automation and is off
unless the operator turns it on with four explicit settings (see below).

## Start

```sh
semna mcp --root contracts=/Users/me/Documents/Contracts --root inbox=/Users/me/Downloads/Semna
```

Install `semna` first ([cli.md](cli.md)). The server logs one line per request to stderr (method, tool,
outcome; never paths' contents, PINs or document data) and exits when its input closes.

| Option | Meaning |
| --- | --- |
| `--root <name>=<abs-folder>` | Share a folder under a name (repeatable). Nothing else on disk is reachable. |
| `--max-file-size <MiB>` | Largest file read, 1-512. Default 32. |
| `--online-revocation` | Let `verify_document` check revocation online (off by default). |
| `--driver <path>`, `--trust-anchor <cert>`, `--no-app-settings` | As in the CLI. |

## Tools

| Tool | Arguments | Does |
| --- | --- | --- |
| `capabilities` | none | Root names, file size limit, verify verdicts, whether unattended signing is on (and locked). |
| `list_certificates` | none | Certificates on the connected token: common name, organization, issuer, SHA-256, validity, usage, token label. Public data only. The subject serial number (in Moldova usually the IDNP) and e-mail are left out. |
| `verify_document` | `root`, `path` | Checks a PDF, XAdES or CAdES file and returns the verdict (`valid`, `invalid`, `untrusted`, `incomplete`, `none`) with minimal signer metadata per signature. A detached signature is checked against the file it names in the same folder of the same root. No document content is returned. |
| `prepare_signing` | `root`, `path` | Opens the file in the Semna app (`open -b app.semna.mac <file>`) and returns at once with `"signed": false, "human_action_required": true`. The person finishes in the app. A file that already carries signatures opens on the Verify screen instead. |
| `sign_document` | `root`, `path`, `format` (`pades`, `xades`, `cades`) | Only listed when unattended signing is enabled. See below. |

`path` is relative to the named root, for example `{"root": "contracts", "path": "2026/offer.pdf"}`.
Results come both as `structuredContent` and as JSON text. Problems with a call (bad path, unreadable file,
locked signing) are tool results with `isError: true`; an unknown tool or malformed request is a JSON-RPC error.
As in the CLI, `"ok": true` only means the call ran: read `verdict` to know whether a document is validly signed.

## Safety model

- **Folders.** Only the `--root` folders are reachable, each canonicalised at start. Paths must be relative;
  `..`, absolute paths and `~` are refused. The resolved real path must stay inside the root, so a symbolic
  link pointing outside is refused. Only regular files are read: folders, FIFOs, devices and sockets are
  refused, and so are files with more than one hard link (another name for the same file could live outside
  the root). Files are opened without following links and checked again on the open descriptor. Files over
  the size limit are refused.
- **No secrets cross the protocol.** No tool takes a PIN, and no result or log line carries one. Signing by
  the assistant goes through the app, where the person sees the document and types the PIN.
- **Minimal data out.** Verification returns verdicts and signer names, not document contents. Personal
  identifiers in certificates are omitted.
- **Nothing is overwritten.** Signed copies get a new name; originals are never modified.

## Unattended signing (off by default)

For automation where no person is at the token, `sign_document` can sign with **one** pinned certificate,
using a PIN kept in the macOS keychain. The server refuses to start unless **all** of these are given:

| Option | Requirement |
| --- | --- |
| `--allow-unattended-signing` | Explicit opt-in. |
| `--certificate-sha256 <64 hex>` | The only certificate allowed to sign (full SHA-256 from `semna certs`). |
| `--output-dir <folder>` | Existing real folder (not a link), owned by the user running semna, mode `0700`. Signed copies are written here, never next to the original and never over an existing file. |
| `--pin-source keychain:<service>:<account>` | The keychain item holding the PIN. No other PIN source exists: no argument, no environment variable, no file. |

Optional: `--tsa <url>` or `--no-timestamp` (default: the app's timestamp server).

Each `sign_document` call:

1. Refuses if the lock file `<output-dir>/semna-unattended.lock` exists.
2. Reads and checks the document (inside a root, regular file, format fits).
3. Scans the token and requires the pinned certificate to be present, valid and usable. It also refuses
   when the token reports a locked PIN or few PIN attempts left. **The PIN has not been read yet.**
4. Reads the PIN from the keychain, at this moment only.
5. Writes the lock file, then checks the PIN with one login and signs.
6. On success, saves the signed copy and removes the lock. On a wrong PIN or **any** failure after step 5,
   the lock stays, with the reason (never the PIN) inside, and no further automatic attempt runs until a
   person checks the token and deletes the lock file.

Set it up:

```sh
mkdir -m 700 ~/SemnaSigned
semna certs                                        # copy the full SHA-256 of the signing certificate
security add-generic-password -s semna-pin -a token -T "$(command -v semna)" -w
# (-w as the last option prompts for the PIN, so it never appears on a command line)
semna mcp --root inbox=/Users/me/SemnaInbox \
  --allow-unattended-signing \
  --certificate-sha256 3fa4c1d2...64 hex... \
  --output-dir /Users/me/SemnaSigned \
  --pin-source keychain:semna-pin:token
```

`-T` lets `semna` read the item without a keychain prompt; leave it out to approve each access in a dialog.
Anyone who can start `semna mcp` with these settings as your user can sign with that certificate, so keep
unattended signing for dedicated machines and processes you control.

## Client configuration

Use the absolute path of `semna` (`command -v semna`; Homebrew on Apple Silicon puts it in
`/opt/homebrew/bin/semna`, manual installs in `/usr/local/bin/semna`).

### Claude Desktop

`~/Library/Application Support/Claude/claude_desktop_config.json`:

```json
{
  "mcpServers": {
    "semna": {
      "command": "/opt/homebrew/bin/semna",
      "args": ["mcp", "--root", "contracts=/Users/me/Documents/Contracts"]
    }
  }
}
```

Restart Claude Desktop after editing.

### Claude Code

```sh
claude mcp add semna --scope user -- /opt/homebrew/bin/semna mcp --root contracts=/Users/me/Documents/Contracts
```

Or in a project's `.mcp.json`:

```json
{
  "mcpServers": {
    "semna": {
      "type": "stdio",
      "command": "/opt/homebrew/bin/semna",
      "args": ["mcp", "--root", "contracts=/Users/me/Documents/Contracts"]
    }
  }
}
```

### Cursor

`~/.cursor/mcp.json` (all projects) or `.cursor/mcp.json` (one project):

```json
{
  "mcpServers": {
    "semna": {
      "command": "/opt/homebrew/bin/semna",
      "args": ["mcp", "--root", "contracts=/Users/me/Documents/Contracts"]
    }
  }
}
```

### Codex

`~/.codex/config.toml`:

```toml
[mcp_servers.semna]
command = "/opt/homebrew/bin/semna"
args = ["mcp", "--root", "contracts=/Users/me/Documents/Contracts"]
```

Or: `codex mcp add semna -- /opt/homebrew/bin/semna mcp --root contracts=/Users/me/Documents/Contracts`

## Protocol

- Current revision `2026-07-28`: stateless, every request carries `_meta`
  `io.modelcontextprotocol/protocolVersion` and `io.modelcontextprotocol/clientCapabilities`;
  `server/discover` lists the supported versions. Other versions get `-32022` (UnsupportedProtocolVersion)
  with the supported list.
- Earlier revisions `2025-11-25`, `2025-06-18`, `2025-03-26` and `2024-11-05` through the `initialize`
  handshake. An unknown version in `initialize` is answered with `2025-11-25`.
- Methods: `initialize`, `server/discover`, `ping`, `tools/list`, `tools/call`. Notifications are accepted and
  not answered. Batches are refused.

Try it by hand:

```sh
printf '%s\n' \
  '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-11-25","capabilities":{},"clientInfo":{"name":"sh","version":"1"}}}' \
  '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"verify_document","arguments":{"root":"contracts","path":"offer-signed.pdf"}}}' \
  | semna mcp --root contracts=/Users/me/Documents/Contracts
```
