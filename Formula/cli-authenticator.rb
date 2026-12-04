class CliAuthenticator < Formula
  desc "Generate time-based two-factor authentication codes from your terminal"
  homepage "https://ttr1563.github.io/cli-authenticator/"
  version "1.7.0"
  license "MIT"

  on_macos do
    on_arm do
      url "https://github.com/ttr1563/cli-authenticator/releases/download/v1.7.0/cli-authenticator-macos-apple-silicon.tar.gz"
      sha256 "96b5bc286d0af5e3178b7ed3a28faf67a3e8649770f8723ef75a8ced386ee206"
    end

    on_intel do
      url "https://github.com/ttr1563/cli-authenticator/releases/download/v1.7.0/cli-authenticator-macos-intel.tar.gz"
      sha256 "48677211c316ff6d96950265a1a48762180bf1986ab4efcd3b8bc9a980d201da"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/ttr1563/cli-authenticator/releases/download/v1.7.0/cli-authenticator-linux-arm64.tar.gz"
      sha256 "884e69c7a8924381ebca28dc8c692b482ff2ae7017e25a9ec46e7f1d6d518050"
    end

    on_intel do
      url "https://github.com/ttr1563/cli-authenticator/releases/download/v1.7.0/cli-authenticator-linux-x64.tar.gz"
      sha256 "e4ddba1d812a6061f39f8ae9be24ce91ad8de835d94cdaecc18acaa6f1ba175e"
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
