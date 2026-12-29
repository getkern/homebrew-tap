# Homebrew formula for kern, for the tap getkern/homebrew-tap (Formula/kern.rb):
#
#   brew install getkern/tap/kern
#
# Filled by `scripts/homebrew-formula.sh <tag> <dir>`, which `scripts/sign-release.sh` runs on the
# release files it has just checked and signed: every digest below is of a signed file.
#
# kern is a Linux runtime. On a Mac it runs in a small Lima VM: this formula installs Lima and a
# `kern` command, and the first `kern` (and the first after an upgrade) makes the VM and installs kern
# 0.64.0 in it with the release's own install.sh, the same as the one-line install. On Linux the
# release's static binary is installed as is.
class Kern < Formula
  desc "Rootless container runtime and sandbox for AI agents"
  homepage "https://getkern.dev"
  license "Apache-2.0"

  on_macos do
    on_arm do
      url "https://github.com/getkern/kern/releases/download/v0.64.0/install.sh"
      sha256 "181b94b909ff0bc746ed35d2be9e9ddfd94862ab4be3fb1622736df25aefc254"
    end
    on_intel do
      url "https://github.com/getkern/kern/releases/download/v0.64.0/install.sh"
      sha256 "181b94b909ff0bc746ed35d2be9e9ddfd94862ab4be3fb1622736df25aefc254"
    end
    depends_on "lima"
  end

  on_linux do
    on_intel do
      url "https://github.com/getkern/kern/releases/download/v0.64.0/kern-x86_64-unknown-linux-musl.tar.gz"
      sha256 "d0d47b0b8074955363002c6d0bef0a7f242e184151067948485142683956b506"
    end
    on_arm do
      url "https://github.com/getkern/kern/releases/download/v0.64.0/kern-aarch64-unknown-linux-musl.tar.gz"
      sha256 "09bd28df344f0ee5370b67e2ff9803bbd36aac294ecb6f3130bd98151dde3a04"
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
        # `kern uninstall` before anything is set up: it removes the VM, so it must not make one first.
        if [ "${1:-}" = uninstall ]; then
          shift
          KERN_UNINSTALL=1 exec sh "#{libexec}/install.sh" "$@"
        fi
        if [ ! -x "$dir/kern" ] || [ "$(cat "$dir/version" 2>/dev/null)" != "$v" ]; then
          # `kern --version` answers at once: run to check the install, it made the whole VM first
          # (about a minute, seen on a new Mac, 13/12). The VM's kern is this same version.
          if [ "$#" -eq 1 ] && { [ "$1" = "--version" ] || [ "$1" = "-V" ]; }; then
            echo "kern $v"
            if [ -d "${LIMA_HOME:-$HOME/.lima}/${KERN_VM:-kern}" ]; then
              echo "kern: your images and volumes are kept" >&2
            else
              echo "kern: the next command sets it up (about a minute, only the first time)" >&2
            fi
            exit 0
          fi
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
        Try: kern run --rm alpine echo hello
        The first time takes about a minute. kern can read and write your home folder.
        To remove kern with its images and volumes: kern uninstall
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
