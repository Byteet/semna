# Template for the future tap Byteet/homebrew-tap (Formula/semna.rb).
# Fill in url and sha256 from the output of scripts/package-cli.sh after the release archive is published:
#   build/cli/semna-<version>-macos.tar.gz   and the SHA-256 the script prints.
# Users then install with:  brew install byteet/tap/semna
class Semna < Formula
  desc "Sign and verify documents with Moldovan STISC USB tokens (CLI and MCP server)"
  homepage "https://semna.md"
  url "https://github.com/Byteet/semna/releases/download/vVERSION/semna-VERSION-macos.tar.gz" # placeholder
  version "VERSION" # placeholder, e.g. 1.0.0
  sha256 "SHA256_OF_THE_TARBALL" # placeholder
  license "MIT"

  # One universal binary (arm64 + x86_64), signed with Developer ID and notarized.
  depends_on macos: :sequoia

  def install
    bin.install "semna"
    doc.install "docs/cli.md", "docs/mcp.md"
  end

  def caveats
    <<~EOS
      semna needs the PKCS#11 driver of your token, installed from the token's maker or STISC.
      Check what is found with:  semna drivers

      To use semna from an AI assistant, see:
        #{doc}/mcp.md
    EOS
  end

  test do
    assert_match "semna #{version}", shell_output("#{bin}/semna --version")
    assert_match "\"verdict\" : \"none\"", shell_output("#{bin}/semna verify #{test_fixtures("test.pdf")} --json", 2)
  end
end
