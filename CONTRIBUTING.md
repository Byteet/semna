# Contributing

Thanks for helping with Semna. Bug reports, token compatibility reports, translations and pull requests are welcome.

- **Security problems:** do not open an issue. See [SECURITY.md](SECURITY.md).
- **Bug reports:** include the Semna and macOS versions, your token type, and the driver report from Settings > Drivers > Copy report. Never attach real signed documents, certificates of real people, PINs or keys.
- **A token that Semna does not find:** tell us the token model, which driver you installed and from where, and the path of its `.dylib` file. That helps keep [`docs/drivers.json`](docs/drivers.json) accurate.

## Pull requests

1. Build and test before sending:
   ```sh
   ./scripts/test.sh
   node scripts/check-strings.mjs
   SEMNA_SIGN_ID=- ./scripts/build-app.sh
   ```
2. Every UI string needs English, Romanian and Russian text in `Sources/Semna/Strings.swift`. `check-strings.mjs` enforces this.
3. Keep changes focused, and add a test for behavior changes. Tests run against the mock token in `Sources/MockToken`, never a real one.
4. Never commit vendor drivers (`Vendor/` is ignored), signing material, real certificates or documents.

By contributing you agree that your contribution is licensed under the [MIT License](LICENSE).
