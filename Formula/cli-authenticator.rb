class CliAuthenticator < Formula
  desc "Generate time-based two-factor authentication codes from your terminal"
  homepage "https://ttr1563.github.io/cli-authenticator/"
  version "1.7.4"
  license "MIT"

  on_macos do
    on_arm do
      url "https://github.com/ttr1563/cli-authenticator/releases/download/v1.7.4/cli-authenticator-macos-apple-silicon.tar.gz"
      sha256 "0b8aeaed1e0d4299b21c2ced66e66da667b218d713c2e62c807470d425342924"
    end

    on_intel do
      url "https://github.com/ttr1563/cli-authenticator/releases/download/v1.7.4/cli-authenticator-macos-intel.tar.gz"
      sha256 "94840a873c07cdc91fd2f00ebf44adf8724107b80832993425c1dab726794cbe"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/ttr1563/cli-authenticator/releases/download/v1.7.4/cli-authenticator-linux-arm64.tar.gz"
      sha256 "252f4bf1bff9e7975b09dcab74a2c1a518e2c11c31a63002766895591fc6643c"
    end

    on_intel do
      url "https://github.com/ttr1563/cli-authenticator/releases/download/v1.7.4/cli-authenticator-linux-x64.tar.gz"
      sha256 "d1d528ef67258858adf0a50d5ad546f257882f1086f77b2b9b60f73e03e506af"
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
