class CliAuthenticator < Formula
  desc "Generate time-based two-factor authentication codes from your terminal"
  homepage "https://ttr1563.github.io/cli-authenticator/"
  version "1.1.0"
  license "MIT"

  on_macos do
    on_arm do
      url "https://github.com/ttr1563/cli-authenticator/releases/download/v1.1.0/cli-authenticator-macos-apple-silicon.tar.gz"
      sha256 "cb9c700639c32ff1895de663890014ba0d123570ea8efd7b3e91d98a44112869"
    end

    on_intel do
      url "https://github.com/ttr1563/cli-authenticator/releases/download/v1.1.0/cli-authenticator-macos-intel.tar.gz"
      sha256 "2e60620436c7b40c5dcf1d4bb261786732ae2b2efda22f3e3163f822c8079e43"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/ttr1563/cli-authenticator/releases/download/v1.1.0/cli-authenticator-linux-arm64.tar.gz"
      sha256 "5968d8bb57bd4c168349b6519b1ece360886a7440ca1665805e1141b36a7a1fd"
    end

    on_intel do
      url "https://github.com/ttr1563/cli-authenticator/releases/download/v1.1.0/cli-authenticator-linux-x64.tar.gz"
      sha256 "bb1766fef6d08e48c387451d311d5b6db6dd7905256075cd306a5964003fc0cb"
    end
  end

  def install
    libexec.install "otp", "otp.pyz", "runtime"
    pkgshare.install "LICENSE", "LICENSE-jsQR.txt"
    bin.write_exec_script libexec/"otp"
  end

  test do
    assert_match "usage: otp", shell_output("#{bin}/otp --help")
  end
end
