%global debug_package %{nil}
%global _build_id_links none
# The release already contains upstream binaries and their notices.
%global __os_install_post %{nil}

Name:           cli-authenticator
Version:        1.7.0
Release:        1%{?dist}
Summary:        Command-line time-based one-time password generator
License:        MIT
URL:            https://ttr1563.github.io/cli-authenticator/
ExclusiveArch:  x86_64 aarch64
%ifarch x86_64
Source0:        https://github.com/ttr1563/cli-authenticator/releases/download/v%{version}/cli-authenticator-linux-x64.tar.gz
%global archive_sha256 e4ddba1d812a6061f39f8ae9be24ce91ad8de835d94cdaecc18acaa6f1ba175e
%endif
%ifarch aarch64
Source0:        https://github.com/ttr1563/cli-authenticator/releases/download/v%{version}/cli-authenticator-linux-arm64.tar.gz
%global archive_sha256 884e69c7a8924381ebca28dc8c692b482ff2ae7017e25a9ec46e7f1d6d518050
%endif
Source1:        cli-authenticator
AutoReqProv:    no
Requires:       /bin/sh
Requires:       /usr/bin/dirname
Requires:       glibc >= 2.28
Requires:       libgcc
Requires:       libstdc++

%description
Generate and display time-based one-time passwords in a terminal.
The portable runtime and its third-party license notices are included.

%prep
echo '%{archive_sha256}  %{SOURCE0}' | sha256sum -c -
%setup -q -n cli-authenticator

%install
install -d "%{buildroot}%{_libexecdir}/cli-authenticator"
cp -a otp otp.pyz runtime LICENSE-jsQR.txt "%{buildroot}%{_libexecdir}/cli-authenticator/"
install -Dm755 "%{SOURCE1}" "%{buildroot}%{_bindir}/otp"

%files
%license LICENSE
%{_bindir}/otp
%{_libexecdir}/cli-authenticator/
