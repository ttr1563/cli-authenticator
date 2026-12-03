class CliAuthenticator < Formula
  desc "Generate time-based two-factor authentication codes from your terminal"
  homepage "https://ttr1563.github.io/cli-authenticator/"
  version "1.5.0"
  license "MIT"

  on_macos do
    on_arm do
      url "https://github.com/ttr1563/cli-authenticator/releases/download/v1.5.0/cli-authenticator-macos-apple-silicon.tar.gz"
      sha256 "e863c070a2180f90567e58149c7dbdfa962bfce4712aaec525b3c7cd7562d5fc"
    end

    on_intel do
      url "https://github.com/ttr1563/cli-authenticator/releases/download/v1.5.0/cli-authenticator-macos-intel.tar.gz"
      sha256 "a0ff34a19dcba5cff8de62ccb53e1fb181d03d3ea492e21f46967f652a99057c"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/ttr1563/cli-authenticator/releases/download/v1.5.0/cli-authenticator-linux-arm64.tar.gz"
      sha256 "87e8e8b16ed1e4bf3c98858a0a8afe1e07629b779f8ec7c259ef4b24ddb6693e"
    end

    on_intel do
      url "https://github.com/ttr1563/cli-authenticator/releases/download/v1.5.0/cli-authenticator-linux-x64.tar.gz"
      sha256 "4ccb981ef358feca2cbb1d5144e35defd0548d2b62a370576f4302226139b7ba"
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
