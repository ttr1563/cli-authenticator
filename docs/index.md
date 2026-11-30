---
layout: null
title: CLI Authenticator
permalink: /
---
{% capture guide %}
# CLI Authenticator

Google Authenticatorでエクスポートしたアカウントを取り込み、端末の時刻からワンタイムコード（TOTP）を表示します。登録とコード生成はオフラインで行います。

**[v1.0.0 のダウンロード（otp.pyc）](./otp.pyc)**

配布ファイルはCPython 3.12用のコンパイル済みバイトコードです。対応環境はWindows x64、macOS 11以降のIntel・Appleシリコン、glibc 2.28以降のLinux x64・ARM64です。

## インストール

`otp.pyc` を専用フォルダーに保存し、そのフォルダーをターミナルで開きます。依存パッケージの取得にはインターネット接続が必要です。

### Windows（コマンドプロンプト）

```bat
py -3.12 -m venv .venv
.venv\Scripts\python.exe -m pip install --only-binary=:all: protobuf==7.36.2 Pillow==13.0.0 zxing-cpp==3.2.0.post1 pywin32==312
.venv\Scripts\python.exe -I otp.pyc --help
```

### macOS / Linux

```sh
python3.12 -m venv .venv
.venv/bin/python -m pip install --only-binary=:all: protobuf==7.36.2 Pillow==13.0.0 zxing-cpp==3.2.0.post1 pycryptodome==4.6.0
.venv/bin/python -I otp.pyc --help
```

### カメラを使う場合

仮想環境にカメラ用の依存を追加します。

```bat
.venv\Scripts\python.exe -m pip install --only-binary=:all: numpy==2.5.5 opencv-python==4.13.0.92
```

```sh
.venv/bin/python -m pip install --only-binary=:all: numpy==2.5.5 opencv-python==4.13.0.92
```

上のコマンドはWindows用、下はmacOS / Linux用です。macOSでカメラを使うにはAppleシリコンでは13以降、Intelでは14以降が必要です。LinuxではX11またはXWaylandとOpenCVのGUI用共有ライブラリが必要です。

## 登録とコード表示

1. スマホでGoogle Authenticatorの「アカウントを移行」または「コードを移行」から「エクスポート」を開きます。
2. `--help` を `import` に替えて実行し、スマホのQRをPCのカメラに向けます。複数ページは同じ操作内で順に読み取ります。画像の場合は `import page1.png page2.jpg` のように同じエクスポートの全ファイルを指定します。
3. `list` で登録IDを確認し、`show 1` のようにIDを指定してコードと残り時間を表示します。

```sh
.venv/bin/python -I otp.pyc import
.venv/bin/python -I otp.pyc list
.venv/bin/python -I otp.pyc show 1
```

Windowsでは先頭を `.venv\Scripts\python.exe` に替えます。カメラ取り込みではフレームを保存しません。QR画像には認証用の秘密鍵が含まれるため、クラウド同期の対象外に保存し、登録を確認したら削除してください。

WindowsではDPAPIで登録情報を保護します。macOSとLinuxでは、初回に設定するパスフレーズを保存済みの登録を開くときに入力します。各端末でOSの時刻自動同期を有効にしてください。対応するのは移行QR形式バージョン1のTOTP（6桁または8桁）です。

## ファイルの確認

`otp.pyc` のSHA-256

```text
e1f4aac5aecad782e9857cdce83188d4d45292f422d13916b7c0dc285add19ef
```

[GitHubリポジトリ](https://github.com/ttr1563/cli-authenticator) · [GitHub Issues](https://github.com/ttr1563/cli-authenticator/issues) · [Google公式のエクスポート手順](https://support.google.com/accounts/answer/1066447?hl=ja)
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
