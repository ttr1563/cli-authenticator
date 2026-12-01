# CLI Authenticator

Windows、macOS、Linuxのターミナルで、2段階認証に使うワンタイムコード（TOTP）を生成・表示します。登録済みのアカウントの認証コードと、切り替えまでの残り時間をオフラインで確認できます。

[ダウンロード・使い方](https://ttr1563.github.io/cli-authenticator/) · [Windows x64版](https://github.com/ttr1563/cli-authenticator/releases/tag/v1.2.0) · [macOS・Linux版](https://github.com/ttr1563/cli-authenticator/releases/tag/v1.1.0)

WindowsではPowerShellから導入できます。macOS・Linuxでは、OSに応じてHomebrew、dnf／yum、シェルインストーラーを利用できます。 [コマンドでインストール](https://ttr1563.github.io/cli-authenticator/#install)

OSに合うファイルをダウンロードして展開し、そのフォルダーで `otp.cmd list`（Windows）または `./otp list`（macOS・Linux）を実行します。必要な実行環境は同梱されています。

Windowsでは初回に15文字以上の解除用パスフレーズを設定します。旧版から更新すると、登録済みのアカウントとIDを引き継げます。パスフレーズを忘れた場合は、元の認証アプリや各サービスの復旧コードから再設定してください。

既存の登録は、Google Authenticatorの移行用QRから取り込めます。PCのカメラで読み取る方法と、ローカルのQR画像を指定する方法があります。

[MITライセンス](LICENSE)
