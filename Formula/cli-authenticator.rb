class CliAuthenticator < Formula
  desc "Generate time-based two-factor authentication codes from your terminal"
  homepage "https://ttr1563.github.io/cli-authenticator/"
  version "1.3.0"
  license "MIT"

  on_macos do
    on_arm do
      url "https://github.com/ttr1563/cli-authenticator/releases/download/v1.3.0/cli-authenticator-macos-apple-silicon.tar.gz"
      sha256 "1b0e2b9bd79899ab93806c3859e1dbc9b280d9e7a04d1277deb8d1ee171c276e"
    end

    on_intel do
      url "https://github.com/ttr1563/cli-authenticator/releases/download/v1.3.0/cli-authenticator-macos-intel.tar.gz"
      sha256 "79710325f228bddf85391747abd489244183512d134c445ded93957c66eaa522"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/ttr1563/cli-authenticator/releases/download/v1.3.0/cli-authenticator-linux-arm64.tar.gz"
      sha256 "3c1bd7bbdaf9019494b0b02fec27bd2f23dab0a46332ac26db8a5fd2fa9b043a"
    end

    on_intel do
      url "https://github.com/ttr1563/cli-authenticator/releases/download/v1.3.0/cli-authenticator-linux-x64.tar.gz"
      sha256 "1024fc176a3d9d4f4a851da5639c25e1e75249a9838ed8b1ebc1614b3eaefc8c"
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
