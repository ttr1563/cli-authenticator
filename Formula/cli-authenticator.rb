class CliAuthenticator < Formula
  desc "Generate time-based two-factor authentication codes from your terminal"
  homepage "https://ttr1563.github.io/cli-authenticator/"
  version "1.7.5"
  license "MIT"

  on_macos do
    on_arm do
      url "https://github.com/ttr1563/cli-authenticator/releases/download/v1.7.5/cli-authenticator-macos-apple-silicon.tar.gz"
      sha256 "0c7334eccdaf2a8cefa527bb53b1f2d5078823fd3b8873d6f95766e979a9e267"
    end

    on_intel do
      url "https://github.com/ttr1563/cli-authenticator/releases/download/v1.7.5/cli-authenticator-macos-intel.tar.gz"
      sha256 "ac1243b0d235d9b52a76ab49a48565605aaad3debda4ddedf7c510f2d0fc6ec5"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/ttr1563/cli-authenticator/releases/download/v1.7.5/cli-authenticator-linux-arm64.tar.gz"
      sha256 "2dfa210411487fd759062ddf183225fddb1105a350a15f5ac707b57d7f3fb7c8"
    end

    on_intel do
      url "https://github.com/ttr1563/cli-authenticator/releases/download/v1.7.5/cli-authenticator-linux-x64.tar.gz"
      sha256 "29be3874682fb2bbaa8d29e1a887a8f010f0f48e4146128f662c882a41799655"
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
