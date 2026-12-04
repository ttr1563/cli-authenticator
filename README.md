# CLI Authenticator

Windows、macOS、Linuxのターミナルで、2段階認証に使うワンタイムコード（TOTP）を登録・表示します。登録済みのアカウントの認証コードと、切り替えまでの残り時間をオフラインで確認できます。

[ダウンロード・使い方](https://ttr1563.github.io/cli-authenticator/) · [配布ファイル一覧](https://github.com/ttr1563/cli-authenticator/releases/tag/v1.7.0)

WindowsではPowerShellから導入できます。macOS・Linuxでは、OSに応じてHomebrew、dnf／yum、シェルインストーラーを利用できます。 [コマンドでインストール](https://ttr1563.github.io/cli-authenticator/#install)

OSに合うファイルをダウンロードして展開し、そのフォルダーで `.\otp.cmd --help`（Windows PowerShell）または `./otp --help`（macOS・Linux）を実行して起動を確認できます。必要な実行環境は同梱されています。

v1.6.0以降では、Windows・macOS・Linuxの保管庫を数字4桁のPINで解除します。以前のパスフレーズ方式から更新するときは、従来の方法で保管庫を開いてからPINを設定します。 [解除・移行手順](https://ttr1563.github.io/cli-authenticator/#vault-unlock)

v1.7.0以降は `otp update --list` で利用できる新版を確認できます。 [更新方法](https://ttr1563.github.io/cli-authenticator/#update)

各サービスのセットアップキー・登録リンクは `otp add` で登録します。設定用QRは `otp import` でカメラまたはPNG・JPEGから読み取ります。登録したら `otp list` でIDを確認し、`otp show 1` のように実行します。

既存の登録は、Google Authenticatorの移行用QRから取り込めます。PCのカメラで読み取る方法と、ローカルのQR画像を指定する方法があります。

[MITライセンス](LICENSE)
