---
layout: null
title: CLI Authenticator
permalink: /
---
{::nomarkdown}
<!doctype html>
<html lang="ja">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta name="robots" content="noindex">
  <meta name="description" content="Windows、macOS、Linuxで使えるターミナル用の2段階認証アプリ。セットアップキーやQRを登録し、ワンタイムコードを表示します。">
  <title>CLI Authenticator — ターミナルの2段階認証アプリ</title>
  <link rel="canonical" href="https://ttr1563.github.io/cli-authenticator/">
  <link rel="stylesheet" href="./site.css">
  <script src="./site.js" defer></script>
</head>
<body>
  <a class="skip-link" href="#main">本文へ移動</a>
  <header class="shell site-header">
    <a class="brand" href="./"><span aria-hidden="true">&gt;_</span> CLI Authenticator</a>
    <nav aria-label="メインナビゲーション">
      <a href="#install">インストール</a>
      <a href="#usage">使い方</a>
      <a href="https://github.com/ttr1563/cli-authenticator">GitHub</a>
    </nav>
  </header>

  <main class="shell" id="main">
    <section class="hero" aria-labelledby="title">
      <div class="hero-copy">
        <h1 id="title">CLI<br>Authenticator<span aria-hidden="true">.</span></h1>
        <p class="lead">2段階認証を、ターミナルで。</p>
        <p class="muted">キーやQRから登録し、コードをオフラインで表示できます。Windows・macOS・Linux対応です。</p>
        <div class="actions">
          <a class="primary" href="#install">インストール</a>
          <a href="#download">配布ファイルを見る</a>
        </div>
      </div>

      <figure class="terminal">
        <fieldset class="demo">
          <legend class="visually-hidden">操作デモ</legend>
          <input class="visually-hidden" type="radio" id="demo-show" name="demo" checked>
          <input class="visually-hidden" type="radio" id="demo-list" name="demo">
          <div class="terminal-bar">
            <span>実行例</span>
            <div class="demo-options">
              <label for="demo-show">otp show</label>
              <label for="demo-list">otp list</label>
            </div>
          </div>
          <div class="terminal-screen">
            <div class="demo-show">
              <div class="prompt"><span aria-hidden="true">$ </span><code>otp show 1</code></div>
              <div class="terminal-result"><strong>420381</strong><span>(18s remaining)</span></div>
            </div>
            <div class="demo-list">
              <div class="prompt"><span aria-hidden="true">$ </span><code>otp list</code></div>
              <pre>1  Example / dev@example.com
2  Example / work@example.com</pre>
            </div>
          </div>
        </fieldset>
        <figcaption>架空のアカウントを使った操作デモです。</figcaption>
      </figure>
    </section>

    <section class="docs-section" id="install" aria-labelledby="install-title">
      <div class="section-heading">
        <h2 id="install-title">インストール</h2>
        <p>実行環境を同梱しています。Pythonの別途インストールは不要です。</p>
      </div>
      <div class="install-methods">
        <details id="powershell" data-platform="windows" open>
          <summary><span>Windows</span><span>PowerShell</span></summary>
          <div class="method">
            <p>x64のユーザー領域に導入し、<code>otp</code> をPATHに追加します。管理者権限は不要です。</p>
            <div class="snippet">
              <button class="copy" type="button" hidden>コピー</button>
              <pre tabindex="0"><code>&amp; {
    $installer = Join-Path $env:TEMP 'cli-authenticator-install.ps1'
    Invoke-WebRequest -UseBasicParsing 'https://ttr1563.github.io/cli-authenticator/install.ps1' -OutFile $installer -ErrorAction Stop
    &amp; $installer
}
otp --help</code></pre>
            </div>
            <p>同じ手順で更新できます。スクリプトの実行が制限されている場合は、<a href="#download">Windows版ZIP</a>を使います。</p>
          </div>
        </details>
        <details id="homebrew" data-platform="macos">
          <summary><span>macOS</span><span>Homebrew</span></summary>
          <div class="method">
            <div class="snippet">
              <button class="copy" type="button" hidden>コピー</button>
              <pre tabindex="0"><code>brew tap ttr1563/cli-authenticator https://github.com/ttr1563/cli-authenticator.git
brew install ttr1563/cli-authenticator/cli-authenticator
otp --help</code></pre>
            </div>
          </div>
        </details>
        <details id="shell" data-platform="linux">
          <summary><span>macOS・Linux</span><span>シェル</span></summary>
          <div class="method">
            <p>ユーザー領域に導入します。管理者権限は不要です。</p>
            <div class="snippet">
              <button class="copy" type="button" hidden>コピー</button>
              <pre tabindex="0"><code>curl -fLO https://ttr1563.github.io/cli-authenticator/install.sh
sh install.sh
"$HOME/.local/bin/otp" --help</code></pre>
            </div>
            <p><code>otp</code> だけで起動するには <code>~/.local/bin</code> をPATHに追加します。</p>
          </div>
        </details>
        <details id="rpm">
          <summary><span>Linux</span><span>dnf / yum</span></summary>
          <div class="method">
            <div class="snippet">
              <button class="copy" type="button" hidden>コピー</button>
              <pre tabindex="0"><code>sudo dnf install \
  "https://github.com/ttr1563/cli-authenticator/releases/download/v1.3.0/cli-authenticator-1.3.0-1.$(uname -m).rpm"</code></pre>
            </div>
            <p><code>yum</code> を使う環境では <code>dnf</code> を置き換えます。RPM署名を必須にしている環境では、<a href="#shell">シェルインストーラー</a>を使います。<a href="https://github.com/ttr1563/cli-authenticator/releases/download/v1.3.0/RPM-SHA256SUMS.txt">RPMのSHA-256</a></p>
          </div>
        </details>
        <p class="visually-hidden" id="copy-status" role="status"></p>
      </div>
    </section>

    <section class="docs-section" id="usage" aria-labelledby="usage-title">
      <div class="section-heading">
        <h2 id="usage-title">使い方</h2>
        <p>導入後は <code>otp</code> を使います。アーカイブを展開した場合は、展開先で <code>.\otp.cmd</code>（Windows PowerShell）または <code>./otp</code> を使います。</p>
      </div>
      <div class="guide-steps">
        <article id="register">
          <h3>サービスの2段階認証を登録する</h3>
          <p>サービスの認証設定を開き、セットアップキー、登録リンク、設定用QRのいずれかを用意します。初回は解除用パスフレーズを設定します。Windowsでは15文字以上です。</p>
          <dl>
            <div><dt><code>otp add</code></dt><dd>セットアップキーや <code>otpauth://totp</code> リンクを非表示の入力欄に入力します。</dd></div>
            <div><dt><code>otp import</code></dt><dd>設定用QRをカメラで読み取ります。PNG・JPEG画像は <code>otp import setup.png</code> のように指定します。</dd></div>
          </dl>
        </article>
        <article>
          <h3>コードを表示する</h3>
          <p><code>otp list</code> で登録IDを確認し、<code>otp show 1</code> のように指定します。表示したコードをサービスの確認欄に入力します。OSの時刻自動同期を有効にしてください。</p>
        </article>
        <article id="import">
          <h3>Google Authenticatorから移行する</h3>
          <p><a href="https://support.google.com/accounts/answer/1066447?hl=ja">Googleの手順</a>で移行QRを表示し、<code>otp import</code> で読み取ります。QRが複数ある場合は、同じ操作内ですべて読み取ります。</p>
          <p>画像から読み取る場合は <code>otp import page1.png page2.jpg</code> のように指定します。移行用QRの形式バージョン1に対応しています。</p>
        </article>
      </div>
    </section>

    <section class="docs-section" id="download" aria-labelledby="download-title">
      <div class="section-heading">
        <h2 id="download-title">配布ファイル</h2>
        <p>OSとアーキテクチャに合うファイルを選び、展開して使います。</p>
      </div>
      <div>
        <dl class="downloads">
          <div>
            <dt>Windows <small>10 / 11</small></dt>
            <dd><a href="https://github.com/ttr1563/cli-authenticator/releases/download/v1.3.0/cli-authenticator-windows-x64.zip">x64 ZIP</a></dd>
          </div>
          <div>
            <dt>macOS <small>11以降</small></dt>
            <dd>
              <a href="https://github.com/ttr1563/cli-authenticator/releases/download/v1.3.0/cli-authenticator-macos-apple-silicon.tar.gz">Appleシリコン</a>
              <a href="https://github.com/ttr1563/cli-authenticator/releases/download/v1.3.0/cli-authenticator-macos-intel.tar.gz">Intel</a>
            </dd>
          </div>
          <div>
            <dt>Linux <small>glibc 2.28以降</small></dt>
            <dd>
              <a href="https://github.com/ttr1563/cli-authenticator/releases/download/v1.3.0/cli-authenticator-linux-x64.tar.gz">x64</a>
              <a href="https://github.com/ttr1563/cli-authenticator/releases/download/v1.3.0/cli-authenticator-linux-arm64.tar.gz">ARM64</a>
            </dd>
          </div>
        </dl>
        <p class="release-links">
          <a href="https://github.com/ttr1563/cli-authenticator/releases/tag/v1.3.0">リリースノート</a>
          <a href="https://github.com/ttr1563/cli-authenticator/releases/download/v1.3.0/SHA256SUMS.txt">SHA-256</a>
        </p>
      </div>
    </section>
  </main>

  <footer class="shell site-footer">
    <p>認証情報は端末内で暗号化します。Windowsではユーザーと解除用パスフレーズ、macOS・Linuxではパスフレーズで保護します。カメラ取り込みも端末内で行います。</p>
    <a href="https://github.com/ttr1563/cli-authenticator/blob/main/LICENSE">MIT License</a>
  </footer>
</body>
</html>
{:/nomarkdown}
