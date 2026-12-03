class CliAuthenticator < Formula
  desc "Generate time-based two-factor authentication codes from your terminal"
  homepage "https://ttr1563.github.io/cli-authenticator/"
  version "1.5.0"
  license "MIT"

  on_macos do
    on_arm do
      url "https://github.com/ttr1563/cli-authenticator/releases/download/v1.5.0/cli-authenticator-macos-apple-silicon.tar.gz"
      sha256 "f7aca30a62eb6b8a36728535305005752ad8bfca83f996cccc5e5fec3093a357"
    end

    on_intel do
      url "https://github.com/ttr1563/cli-authenticator/releases/download/v1.5.0/cli-authenticator-macos-intel.tar.gz"
      sha256 "e6b43a7cd9737b271f037bdd96197aa981fb79ec054567f78c921968bc568aa0"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/ttr1563/cli-authenticator/releases/download/v1.5.0/cli-authenticator-linux-arm64.tar.gz"
      sha256 "1e8ee77551bef1774a81204d3f46abadb08da3478b0d1a0f00bcf9d660223aaa"
    end

    on_intel do
      url "https://github.com/ttr1563/cli-authenticator/releases/download/v1.5.0/cli-authenticator-linux-x64.tar.gz"
      sha256 "9f87f433957819dcbccf99c0fb5ee964d6a46aaab5df27396c259826813c4848"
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
