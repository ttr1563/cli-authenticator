---
layout: null
title: CLI Authenticator
permalink: /
---
{% capture guide %}
# CLI Authenticator

Windows、macOS、Linuxのターミナルで、2段階認証に使うワンタイムコード（TOTP）を生成・表示します。コードは30秒ごとに更新され、切り替えまでの残り時間と一緒にオフラインで確認できます。

## ダウンロード

使う端末に合うファイルを選んで展開してください。実行環境は同梱されています。

| OS | ダウンロード |
| --- | --- |
| Windows | [x64（ZIP）](https://github.com/ttr1563/cli-authenticator/releases/download/v1.1.0/cli-authenticator-windows-x64.zip) |
| macOS | [Appleシリコン](https://github.com/ttr1563/cli-authenticator/releases/download/v1.1.0/cli-authenticator-macos-apple-silicon.tar.gz) · [Intel](https://github.com/ttr1563/cli-authenticator/releases/download/v1.1.0/cli-authenticator-macos-intel.tar.gz) |
| Linux | [x64](https://github.com/ttr1563/cli-authenticator/releases/download/v1.1.0/cli-authenticator-linux-x64.tar.gz) · [ARM64](https://github.com/ttr1563/cli-authenticator/releases/download/v1.1.0/cli-authenticator-linux-arm64.tar.gz) |

対応環境はWindows 10/11 x64、macOS 11以降、glibc 2.28以降のLinuxです。[SHA-256の一覧](https://github.com/ttr1563/cli-authenticator/releases/download/v1.1.0/SHA256SUMS.txt)で配布ファイルを確認できます。

## 認証コードを表示する

展開したフォルダーでターミナルを開きます。登録が済んだら、`list` でIDを確認し、`show 1` のようにIDを指定してコードを表示します。初めて使う場合は、下の登録手順から始めてください。

| 操作 | Windows（コマンドプロンプト） | macOS / Linux |
| --- | --- | --- |
| 登録一覧 | `otp.cmd list` | `./otp list` |
| ID 1のコードを表示 | `otp.cmd show 1` | `./otp show 1` |

PowerShellでは `.\otp.cmd` を使います。OSの時刻自動同期を有効にしてください。

## Google Authenticatorから登録を取り込む

1. ターミナルで `otp.cmd import`（Windows）または `./otp import`（macOS・Linux）を実行します。
2. 開いたブラウザーで「カメラを開始」を押し、スマホのGoogle Authenticatorの「エクスポート」に表示された移行QRをカメラに向けます。複数ページは同じ操作内で順に読み取ります。
3. 読み取りが完了したらターミナルに戻り、登録結果を確認します。macOSとLinuxでは初回に保存用のパスフレーズを設定します。

QRの読み取りはPC内で行います。カメラを利用できない場合は、`import page1.png page2.jpg` のように同じエクスポートの全画像を指定できます。移行QRの形式バージョン1に含まれる6桁・8桁のTOTPに対応します。

WindowsではDPAPIで、macOSとLinuxでは設定したパスフレーズで登録情報を暗号化します。保存された登録を別の端末でも使う場合は、その端末で移行QRを読み取ってください。

[Google公式のエクスポート手順](https://support.google.com/accounts/answer/1066447?hl=ja) · [GitHubリポジトリ](https://github.com/ttr1563/cli-authenticator)
{% endcapture %}
{::nomarkdown}
<!doctype html>
<html lang="ja">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta name="robots" content="noindex">
  <title>CLI Authenticator</title>
  <link rel="canonical" href="https://ttr1563.github.io/cli-authenticator/">
  <style>
    :root { color-scheme: light dark; }
    body { margin: 0; font-family: system-ui, sans-serif; line-height: 1.7; }
    main { max-width: 46rem; margin: 0 auto; padding: 2rem 1.25rem 4rem; }
    h1, h2, h3 { line-height: 1.3; }
    h2 { margin-top: 2rem; }
    pre { padding: 0.85rem; overflow: auto; border: 1px solid GrayText; border-radius: 0.5rem; }
    code { font-family: ui-monospace, monospace; }
  </style>
</head>
<body>
<main>{{ guide | markdownify }}</main>
</body>
</html>
{:/nomarkdown}
