# 配布後の確認

各OS向け配布物と `SHA256SUMS.txt` を用意し、次のコマンドでPowerShell、シェル、Homebrew、RPM設定のバージョンとSHA-256を更新します。ZIP・tar.gzは、同じ内容を各OSで検証してからGitHub Releasesに公開します。

```sh
python3 packaging/release-pins.py update 1.3.0 /path/to/SHA256SUMS.txt
python3 packaging/release-pins.py check
```

GitHub Actionsの「Portable release verification」で、Windows、macOS、Linuxの各配布物を確認できます。公開後は `main` を指定して手動実行すると、公開URLから取得できます。公開前の候補を検証する場合は、SHA-256を確定した候補アーカイブのURLをリポジトリ変数 `RELEASE_CANDIDATE_BASE` と `WINDOWS_RELEASE_CANDIDATE_URL` に設定し、検証後に解除します。

公開版で問題が見つかった場合は、前版のインストーラー設定と配布先をPRで戻します。新しい周期を持つアカウントを登録済みの場合は、前版に戻す前に同じ端末で更新前の保存ファイルを復元するか、セットアップキーや元の認証アプリから再登録します。
