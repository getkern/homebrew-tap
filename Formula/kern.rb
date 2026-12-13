# Homebrew formula for kern, for the tap getkern/homebrew-tap (Formula/kern.rb):
#
#   brew install getkern/tap/kern
#
# Filled by `scripts/homebrew-formula.sh <tag> <dir>`, which `scripts/sign-release.sh` runs on the
# release files it has just checked and signed: every digest below is of a signed file.
#
# kern is a Linux runtime. On a Mac it runs in a small Lima VM: this formula installs Lima and a
# `kern` command, and the first `kern` (and the first after an upgrade) makes the VM and installs kern
# 0.63.1 in it with the release's own install.sh, the same as the one-line install. On Linux the
# release's static binary is installed as is.
class Kern < Formula
  desc "Rootless container runtime and sandbox for AI agents"
  homepage "https://getkern.dev"
  license "Apache-2.0"

  on_macos do
    on_arm do
      url "https://github.com/getkern/kern/releases/download/v0.63.1/install.sh"
      sha256 "32cd20d5b03a2503abd2a69064a12ce9ebb0fd88a6e99c39ef4b20839d355db9"
    end
    on_intel do
      url "https://github.com/getkern/kern/releases/download/v0.63.1/install.sh"
      sha256 "32cd20d5b03a2503abd2a69064a12ce9ebb0fd88a6e99c39ef4b20839d355db9"
    end
    depends_on "lima"
  end

  on_linux do
    on_intel do
      url "https://github.com/getkern/kern/releases/download/v0.63.1/kern-x86_64-unknown-linux-musl.tar.gz"
      sha256 "2fea1ae3313b6512b30bf7000f792c95f57217de9c7937529e2d21a9ded6f7ac"
    end
    on_arm do
      url "https://github.com/getkern/kern/releases/download/v0.63.1/kern-aarch64-unknown-linux-musl.tar.gz"
      sha256 "0f4ca58538680e2b58be7a35257ff7352191b69ab7f9a83098e6088d6b43b617"
    end
  end

  def install
    if OS.mac?
      libexec.install "install.sh"
      (bin/"kern").write <<~SH
        #!/bin/sh
        # kern from Homebrew: the Lima VM and kern #{version} in it are made by the first command (and
        # again after an upgrade), with the release's install.sh; then every command runs there.
        set -eu
        v="#{version}"
        dir="$HOME/.kern/brew"
        if [ ! -x "$dir/kern" ] || [ "$(cat "$dir/version" 2>/dev/null)" != "$v" ]; then
          echo "kern: setting up kern $v in its Lima VM (once; after an upgrade, a few seconds)" >&2
          KERN_INSTALL_DIR="$dir" KERN_VERSION="v$v" sh "#{libexec}/install.sh" >&2
          printf '%s\\n' "$v" > "$dir/version"
        fi
        exec "$dir/kern" "$@"
      SH
    else
      bin.install "kern"
    end
  end

  def caveats
    on_macos do
      <<~EOS
        The first `kern` makes kern's Lima VM (Ubuntu, about 200 MB, once).
        `brew uninstall kern` leaves the VM and its images; to remove them too:
          limactl delete --force kern && rm -r ~/.kern/brew
      EOS
    end
  end

  test do
    if OS.mac?
      system "sh", "-n", libexec/"install.sh"
      system "sh", "-n", bin/"kern"
    else
      assert_match version.to_s, shell_output("#{bin}/kern --version")
    end
  end
end
