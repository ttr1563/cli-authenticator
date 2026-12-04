# 配布後の確認

各OS向け配布物と `SHA256SUMS.txt` を用意し、次のコマンドでPowerShell、シェル、Homebrew、RPM設定のバージョンとSHA-256を更新します。ZIP・tar.gzは、同じ内容を各OSで検証してからGitHub Releasesに公開します。

```sh
python3 packaging/release-pins.py update 1.4.0 /path/to/SHA256SUMS.txt
python3 packaging/release-pins.py check
```

GitHub Actionsの「Portable release verification」で、Windows、macOS、Linuxの各配布物を検証します。導入と登録に加え、実際の端末で対話画面を開き、検索・選択・コードの自動更新・終了を確認します。

更新コマンドが使うバージョンは配布アーカイブのビルド時に指定します。タグと `otp --version` が一致し、GitHub Releases APIがOS別の資産にSHA-256を返すことを確認してください。ドキュメント専用タグは配布一覧に表示されません。

更新の結合テストでは、CPython 3.12でコンパイルした `otp_application.pyc`（CLI本体）と `otp_update.pyc` を含むZIPを下書きリリースに置きます。`DRAFT_RELEASE_URLS` のJSONに短時間有効なURLを `update_fixture`、SHA-256を `update_sha256` として設定し、`DRAFT_RELEASE_BRANCH` で対象ブランチを指定します。既存ランタイムと一時プロファイルで一覧、指定更新、失敗時の保管庫保持を確認します。検証後はシークレット、変数、下書きを削除します。

公開前は下書きリリースに検証済みSHA-256の配布候補を置きます。短時間有効なGitHubアセットのダウンロードURLを取得して、配布対象名をキーとしたJSONをActionsシークレット `DRAFT_RELEASE_URLS` に設定します。検証対象の短期ブランチをリポジトリ変数 `DRAFT_RELEASE_BRANCH` に設定し、検証後に両方を削除します。公開後は `main` を指定してワークフローを手動実行すると、公開URLから取得できます。

公開版で問題が見つかった場合は、前版のインストーラー設定と配布先をPRで戻します。v1.4.0からv1.3.0へ戻すときは既存の保存ファイルを利用できます。
