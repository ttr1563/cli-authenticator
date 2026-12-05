class CliAuthenticator < Formula
  desc "Generate time-based two-factor authentication codes from your terminal"
  homepage "https://ttr1563.github.io/cli-authenticator/"
  version "1.7.3"
  license "MIT"

  on_macos do
    on_arm do
      url "https://github.com/ttr1563/cli-authenticator/releases/download/v1.7.3/cli-authenticator-macos-apple-silicon.tar.gz"
      sha256 "f159bd8ff81377a1d37e48e3527431390dc4b344d5dc9d41369d77f99088cf26"
    end

    on_intel do
      url "https://github.com/ttr1563/cli-authenticator/releases/download/v1.7.3/cli-authenticator-macos-intel.tar.gz"
      sha256 "1c0aa4647d8d7616418f50bd66fbf3b7cfac34c5af34bc48938dc100b8d6e452"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/ttr1563/cli-authenticator/releases/download/v1.7.3/cli-authenticator-linux-arm64.tar.gz"
      sha256 "b2e3f010ee0e2c7d1120c8deab3b409c8a03527a35a7c3825cb59021a1c5ef70"
    end

    on_intel do
      url "https://github.com/ttr1563/cli-authenticator/releases/download/v1.7.3/cli-authenticator-linux-x64.tar.gz"
      sha256 "3e22076ff12895d0a6c46a00071117316ed2894c550a3d1f21b407f8afb7e3a6"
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
