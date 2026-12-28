# Homebrew formula for kern, for the tap getkern/homebrew-tap (Formula/kern.rb):
#
#   brew install getkern/tap/kern
#
# Filled by `scripts/homebrew-formula.sh <tag> <dir>`, which `scripts/sign-release.sh` runs on the
# release files it has just checked and signed: every digest below is of a signed file.
#
# kern is a Linux runtime. On a Mac it runs in a small Lima VM: this formula installs Lima and a
# `kern` command, and the first `kern` (and the first after an upgrade) makes the VM and installs kern
# 0.63.8 in it with the release's own install.sh, the same as the one-line install. On Linux the
# release's static binary is installed as is.
class Kern < Formula
  desc "Rootless container runtime and sandbox for AI agents"
  homepage "https://getkern.dev"
  license "Apache-2.0"

  on_macos do
    on_arm do
      url "https://github.com/getkern/kern/releases/download/v0.63.8/install.sh"
      sha256 "f413d185da976db30f652ffa186318440758fde61531d5fd2f47595469975436"
    end
    on_intel do
      url "https://github.com/getkern/kern/releases/download/v0.63.8/install.sh"
      sha256 "f413d185da976db30f652ffa186318440758fde61531d5fd2f47595469975436"
    end
    depends_on "lima"
  end

  on_linux do
    on_intel do
      url "https://github.com/getkern/kern/releases/download/v0.63.8/kern-x86_64-unknown-linux-musl.tar.gz"
      sha256 "cbce2e82dd80d6ae44d2c01c19a8ae6f910e0c93d90b4c2d4dd9e79a2b037de5"
    end
    on_arm do
      url "https://github.com/getkern/kern/releases/download/v0.63.8/kern-aarch64-unknown-linux-musl.tar.gz"
      sha256 "18d2c18d78131dae6ce82ba88ae9189b853603718d907784ec74d238d164ef98"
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
            echo "kern: its Lima VM is made by the first other command (about a minute on Apple silicon, once)" >&2
            exit 0
          fi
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
        The first `kern` command makes kern's Lima VM (Ubuntu, about 200 MB, once). Your home
        folder is shared with the VM, writable, so kern runs in the directory you are in.
        Lima is a dependency: brew installs it, or upgrades the one already here.
        To remove kern with its VM and images (it shows what it removes; --yes removes it,
        this package included):
          kern uninstall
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
