class CliAuthenticator < Formula
  desc "Generate time-based two-factor authentication codes from your terminal"
  homepage "https://ttr1563.github.io/cli-authenticator/"
  version "1.7.6"
  license "MIT"

  on_macos do
    on_arm do
      url "https://github.com/ttr1563/cli-authenticator/releases/download/v1.7.6/cli-authenticator-macos-apple-silicon.tar.gz"
      sha256 "09d896c922aef2b02fc7202f232e2aa1ba5ea4473f8eba766e252cd3e0fdaa43"
    end

    on_intel do
      url "https://github.com/ttr1563/cli-authenticator/releases/download/v1.7.6/cli-authenticator-macos-intel.tar.gz"
      sha256 "4fa7c9a2e70b2696959dea6f5015549f88dfd430b995ae32495ba46aeff76915"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/ttr1563/cli-authenticator/releases/download/v1.7.6/cli-authenticator-linux-arm64.tar.gz"
      sha256 "401d66ce6f82ff9e6728e881e4aba55063b2b5d28887f014ab769cab95288a2f"
    end

    on_intel do
      url "https://github.com/ttr1563/cli-authenticator/releases/download/v1.7.6/cli-authenticator-linux-x64.tar.gz"
      sha256 "0f7864715b75049e7fe88fe02931c3ba9d4f53518556c50d8ddabfd46992a288"
    end
  end

  def install
    libexec.install "otp", "otp.pyz"
    if OS.mac?
      # Let Homebrew finish its Mach-O relocation before unpacking the portable runtime.
      system "tar", "-cf", libexec/"runtime.tar", "runtime"
      (libexec/"install-runtime").write <<~'SH'
        #!/bin/sh
        set -eu
        root="$1"
        archive="$root/runtime.tar"
        [ -f "$archive" ] || exit 0
        if [ ! -d "$root/runtime" ]; then
          scratch=$(mktemp -d "$root/.runtime.XXXXXX")
          trap 'rm -rf -- "$scratch"' EXIT
          tar -xf "$archive" -C "$scratch"
          mv "$scratch/runtime" "$root/runtime"
        fi
        rm -f -- "$archive"
      SH
      chmod 0755, libexec/"install-runtime"
    else
      libexec.install "runtime"
    end
    pkgshare.install "LICENSE", "LICENSE-jsQR.txt"
    bin.write_exec_script libexec/"otp"
  end

  if OS.mac?
    if respond_to?(:post_install_steps)
      post_install_steps do
        run "install-runtime", base: :libexec, args: ["{{libexec}}"]
      end
    else
      def post_install
        system libexec/"install-runtime", libexec
      end
    end
  end

  test do
    assert_match "usage: otp", shell_output("#{bin}/otp --help")
    system libexec/"runtime/bin/python3.12", "-I", "-B", "-c",
           "from Crypto.Cipher import AES; from PIL import Image; import zxingcpp"
  end
end
