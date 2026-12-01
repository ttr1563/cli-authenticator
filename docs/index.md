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
  <meta name="description" content="Windows、macOS、Linuxのターミナルで2段階認証コードを生成するCLI Authenticator。OS別ダウンロードと操作デモ。">
  <title>CLI Authenticator</title>
  <link rel="canonical" href="https://ttr1563.github.io/cli-authenticator/">
  <style>
    :root {
      color-scheme: light;
      --paper: #f4f7f2;
      --surface: #fff;
      --ink: #16261f;
      --muted: #526358;
      --green: #126149;
      --line: #dbe5dc;
      --night: #10231b;
      --mint: #b9f3c9;
      --mono: ui-monospace, "SFMono-Regular", Consolas, monospace;
    }
    * { box-sizing: border-box; }
    body { margin: 0; background: var(--paper); color: var(--ink); font: 16px/1.7 system-ui, sans-serif; }
    a { color: var(--green); text-underline-offset: .18em; }
    a:focus-visible, summary:focus-visible { outline: 3px solid #168267; outline-offset: 4px; }
    h1, h2, h3, p, pre, figure { margin: 0; }
    h1, h2, h3 { line-height: 1.25; }
    section[id] { scroll-margin-top: 1rem; }
    code { font-family: var(--mono); }
    .wrap { width: min(72rem, calc(100% - 2.5rem)); margin-inline: auto; }
    .bar { display: flex; flex-wrap: wrap; align-items: center; justify-content: space-between; gap: .5rem 1rem; padding-block: 1.25rem; }
    .brand, .nav { display: flex; align-items: center; gap: .75rem; }
    .brand { color: var(--ink); text-decoration: none; font-weight: 750; }
    .mark { display: grid; place-items: center; width: 2.1rem; height: 2.1rem; border-radius: .65rem; background: var(--night); color: var(--mint); font: 700 .95rem var(--mono); }
    .nav a { display: inline-flex; align-items: center; min-height: 2.75rem; padding: 0 .3rem; color: var(--muted); font-size: .9rem; font-weight: 650; text-decoration: none; }
    .nav a:hover { color: var(--green); text-decoration: underline; }
    .hero {
      display: grid; align-items: center; grid-template-columns: 1.12fr 1fr;
      gap: clamp(1.75rem, 5vw, 5rem); padding: clamp(1.5rem, 5vw, 4.75rem);
      border-radius: 2rem; color: #fff; background: radial-gradient(ellipse at 100% 4%, #275545 0, transparent 60%), var(--night);
    }
    .hero h1 { font-size: clamp(2rem, 5vw, 4.3rem); letter-spacing: -.035em; font-weight: 800; }
    .hero h1 span { display: block; }
    .hero p { max-width: 31rem; margin: 1.15rem 0 1.6rem; color: #d1e1d8; }
    .primary { display: inline-flex; align-items: center; gap: 1rem; min-height: 3rem; padding: .5rem 1rem; border-radius: .75rem; background: var(--mint); color: #103421; text-decoration: none; font-weight: 750; }
    .primary:hover { background: #d1fadb; }
    .hero a:focus-visible { outline-color: #fff; }
    .terminal { min-width: 0; }
    .demo { margin: 0; padding: 0; min-width: 0; border: 0; }
    .demo input, .sr-only { position: absolute; width: 1px; height: 1px; overflow: hidden; clip-path: inset(50%); white-space: nowrap; }
    .demo-top {
      display: flex; flex-wrap: wrap; align-items: center; justify-content: space-between; gap: .65rem;
      padding: .85rem 1rem; border: 1px solid #456b5b; border-bottom: 0; border-radius: 1rem 1rem 0 0; background: #19392d;
    }
    .demo-title { color: #e0f4e8; font-size: .84rem; font-weight: 700; }
    .demo-controls { display: flex; gap: .25rem; padding: .2rem; background: #10271f; border-radius: .5rem; }
    .demo-controls label { display: inline-flex; align-items: center; min-height: 2rem; padding: .15rem .45rem; border-radius: .35rem; color: #d7e9de; cursor: pointer; font: .78rem var(--mono); }
    .demo-controls label:hover { background: #2b4d40; }
    #demo-list:checked ~ .demo-top label[for="demo-list"],
    #demo-code:checked ~ .demo-top label[for="demo-code"] { background: var(--mint); color: #143222; font-weight: 700; }
    #demo-list:focus-visible ~ .demo-top label[for="demo-list"],
    #demo-code:focus-visible ~ .demo-top label[for="demo-code"] { outline: 2px solid #fff; outline-offset: 2px; }
    .demo-screen { display: grid; min-height: 12rem; align-items: center; padding: clamp(1rem, 3vw, 1.55rem); border: 1px solid #456b5b; border-radius: 0 0 1rem 1rem; background: #0a1913; }
    .demo-state { display: none; min-width: 0; }
    #demo-list:checked ~ .demo-screen .state-list, #demo-code:checked ~ .demo-screen .state-code { display: block; }
    .demo-command { display: block; margin-bottom: .9rem; color: #a1c8b5; font-size: .9rem; }
    .demo-command::before { content: "$ "; color: #e0f4e8; }
    .demo-list-output { color: #ecfcf3; font: clamp(.78rem, 2vw, .92rem)/1.8 var(--mono); white-space: pre-wrap; }
    .demo-code-output { display: flex; flex-wrap: wrap; align-items: baseline; gap: .15rem .85rem; }
    .demo-code-output strong { color: var(--mint); font: 750 clamp(2rem, 5vw, 3.1rem)/1.15 var(--mono); letter-spacing: .045em; }
    .demo-code-output span { color: #b5cfc3; font: .82rem var(--mono); }
    .terminal figcaption { margin: .5rem 0 0; color: #c4d8ce; font-size: .82rem; }
    .section { margin-top: clamp(2.4rem, 6vw, 4.5rem); }
    .section h2 { font-size: clamp(1.55rem, 3vw, 2.35rem); letter-spacing: -.025em; }
    .section-intro { margin-top: .55rem; color: var(--muted); }
    .platforms { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: .9rem; margin-top: 1.3rem; }
    .platform, .guide { background: var(--surface); border: 1px solid var(--line); border-radius: 1.1rem; padding: clamp(1rem, 3vw, 1.5rem); }
    .platform { display: flex; flex-direction: column; gap: .7rem; }
    .platform h3 { font-size: 1.31rem; }
    .platform p { margin: 0 0 .3rem; color: var(--muted); font-size: .9rem; }
    .platform a {
      display: flex; align-items: center; justify-content: space-between; gap: .5rem; min-height: 2.75rem;
      padding: .35rem .65rem; border: 1px solid #cfdfd7; border-radius: .55rem; background: #eff8f2;
      color: var(--green); font-size: .92rem; font-weight: 750; text-decoration: none;
    }
    .platform a:hover { background: #dcf3e6; border-color: #9bc8b5; }
    .links { margin: .85rem 0 0; display: flex; flex-wrap: wrap; gap: .35rem 1.05rem; font-size: .86rem; }
    .guides { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: .9rem; margin-top: 1.2rem; }
    .guide h3 { font-size: 1.25rem; }
    .guide h3 + p, .guide p + p { margin-top: .7rem; }
    .guide p, .guide li { color: var(--muted); }
    .guide ol { padding-left: 1.4rem; margin: .65rem 0 0; }
    .guide li + li { margin-top: .5rem; }
    .command { margin-top: .8rem; overflow-x: auto; padding: .7rem .85rem; background: #eaf2eb; border-radius: .6rem; font-size: .88rem; }
    .command code { color: #154632; }
    #install .command { white-space: pre-wrap; overflow-wrap: anywhere; }
    .guide details { margin-top: .9rem; padding-top: .75rem; border-top: 1px solid var(--line); }
    .guide summary { cursor: pointer; color: var(--green); font-weight: 700; }
    .guide details p, .guide .official { margin-top: .65rem; font-size: .9rem; }
    .footer { margin-top: 3rem; padding-block: 1.35rem; border-top: 1px solid var(--line); color: var(--muted); font-size: .9rem; }
    .footer p { margin: 0; }
    @media (max-width: 55rem) {
      .hero { grid-template-columns: 1fr; gap: 1.5rem; }
      .hero h1 span { display: inline; }
      .hero p { margin-bottom: 1.1rem; }
      .terminal { max-width: 31rem; }
    }
    @media (max-width: 44rem) {
      .platforms, .guides { grid-template-columns: minmax(0, 1fr); }
    }
    @media (max-width: 28rem) {
      .wrap { width: calc(100% - 1.5rem); }
      .hero { border-radius: 1.2rem; padding: 1.15rem; }
      .hero h1 span { display: block; }
      .nav { gap: .35rem; }
      .brand { gap: .4rem; }
    }
  </style>
</head>
<body id="top">
  <header class="wrap bar">
    <a class="brand" href="#top"><span class="mark" aria-hidden="true">&gt;_</span>CLI Authenticator</a>
    <nav class="nav" aria-label="ページ内の案内">
      <a href="#install">インストール</a>
      <a href="#usage">使い方</a>
      <a href="https://github.com/ttr1563/cli-authenticator">GitHub <span aria-hidden="true">↗</span></a>
    </nav>
  </header>
  <main class="wrap">
    <section class="hero" aria-labelledby="intro">
      <div>
        <h1 id="intro"><span>認証コードを、</span><span>ターミナルで。</span></h1>
        <p>Windows、macOS、Linuxで2段階認証用のワンタイムコード（TOTP）を登録・表示します。サービスのセットアップキーや設定用QRから登録して、残り時間と一緒にオフラインで確認できます。</p>
        <a class="primary" href="#download">OS別ダウンロード <span aria-hidden="true">↓</span></a>
      </div>
      <figure class="terminal">
        <fieldset class="demo">
          <legend class="sr-only">ターミナルの表示例を切り替える</legend>
          <input type="radio" name="demo" id="demo-list">
          <input type="radio" name="demo" id="demo-code" checked>
          <div class="demo-top">
            <span class="demo-title">ターミナルデモ</span>
            <div class="demo-controls">
              <label for="demo-list">list</label>
              <label for="demo-code">show 1</label>
            </div>
          </div>
          <div class="demo-screen">
            <div class="demo-state state-list">
              <code class="demo-command">./otp list</code>
              <pre class="demo-list-output">1  Example / demo@example.com
2  Sample / local</pre>
            </div>
            <div class="demo-state state-code">
              <code class="demo-command">./otp show 1</code>
              <code class="demo-code-output"><strong>482061</strong><span>(18s remaining)</span></code>
            </div>
          </div>
        </fieldset>
        <figcaption>架空の登録を使った表示例です。コマンド名を選ぶと出力が切り替わります。</figcaption>
      </figure>
    </section>

    <section id="download" class="section" aria-labelledby="download-title">
      <h2 id="download-title">ダウンロード</h2>
      <p class="section-intro">OSに合うファイルを展開して実行します。実行環境は同梱されています。</p>
      <div class="platforms">
        <div class="platform">
          <h3>Windows</h3>
          <p>Windows 10 / 11</p>
          <a href="https://github.com/ttr1563/cli-authenticator/releases/download/v1.3.0/cli-authenticator-windows-x64.zip" aria-label="Windows x64 ZIPをダウンロード">x64 · ZIP <span aria-hidden="true">↓</span></a>
        </div>
        <div class="platform">
          <h3>macOS</h3>
          <p>macOS 11以降</p>
          <a href="https://github.com/ttr1563/cli-authenticator/releases/download/v1.3.0/cli-authenticator-macos-apple-silicon.tar.gz" aria-label="macOS Appleシリコン版をダウンロード">Appleシリコン <span aria-hidden="true">↓</span></a>
          <a href="https://github.com/ttr1563/cli-authenticator/releases/download/v1.3.0/cli-authenticator-macos-intel.tar.gz" aria-label="macOS Intel版をダウンロード">Intel <span aria-hidden="true">↓</span></a>
        </div>
        <div class="platform">
          <h3>Linux</h3>
          <p>glibc 2.28以降</p>
          <a href="https://github.com/ttr1563/cli-authenticator/releases/download/v1.3.0/cli-authenticator-linux-x64.tar.gz" aria-label="Linux x64版をダウンロード">x64 <span aria-hidden="true">↓</span></a>
          <a href="https://github.com/ttr1563/cli-authenticator/releases/download/v1.3.0/cli-authenticator-linux-arm64.tar.gz" aria-label="Linux ARM64版をダウンロード">ARM64 <span aria-hidden="true">↓</span></a>
        </div>
      </div>
      <div class="links">
        <a href="https://github.com/ttr1563/cli-authenticator/releases/tag/v1.3.0">配布ファイル一覧</a>
        <a href="https://github.com/ttr1563/cli-authenticator/releases/download/v1.3.0/SHA256SUMS.txt">SHA-256</a>
      </div>
    </section>

    <section id="install" class="section" aria-labelledby="install-title">
      <h2 id="install-title">コマンドでインストール</h2>
      <p class="section-intro">使っているOSに合わせて、ターミナルから導入できます。</p>
      <div class="guides">
        <article class="guide" id="powershell">
          <h3>Windows PowerShell</h3>
          <p>Windows 10／11 x64のユーザーディレクトリに導入し、ユーザーのPATHに追加します。管理者権限は不要です。</p>
          <pre class="command"><code>&amp; {
    $installer = Join-Path $env:TEMP 'cli-authenticator-install.ps1'
    Invoke-WebRequest -UseBasicParsing 'https://ttr1563.github.io/cli-authenticator/install.ps1' -OutFile $installer -ErrorAction Stop
    &amp; $installer
}
otp --help</code></pre>
          <p>登録済みのアカウントとIDは更新後も引き継がれます。Windowsで解除用パスフレーズを設定していない場合は、更新後の初回操作で設定します。</p>
          <p class="official">端末の実行ポリシーでスクリプトの起動が制限されている場合は、<a href="#download">Windows版ZIP</a>を使えます。</p>
        </article>
        <article class="guide">
          <h3>Homebrew</h3>
          <p>macOSでHomebrewを使っている場合の導入方法です。</p>
          <pre class="command"><code>brew tap ttr1563/cli-authenticator https://github.com/ttr1563/cli-authenticator.git
brew install ttr1563/cli-authenticator/cli-authenticator</code></pre>
          <p class="official"><code>otp --help</code> で起動を確認できます。</p>
        </article>
        <article class="guide">
          <h3>dnf / yum</h3>
          <p>RPMに対応したLinuxでは、端末のアーキテクチャに合うパッケージを直接インストールできます。</p>
          <pre class="command"><code>sudo dnf install \
  "https://github.com/ttr1563/cli-authenticator/releases/download/v1.3.0/cli-authenticator-1.3.0-1.$(uname -m).rpm"</code></pre>
          <p class="official">yumを使う環境では <code>dnf</code> を <code>yum</code> に替えます。RPM署名を必須にしている環境では、シェルインストーラーを利用できます。 <a href="https://github.com/ttr1563/cli-authenticator/releases/download/v1.3.0/RPM-SHA256SUMS.txt">RPMのSHA-256</a></p>
        </article>
        <article class="guide">
          <h3>シェルインストーラー</h3>
          <p>macOS・Linuxのユーザーディレクトリに、管理者権限なしでインストールします。</p>
          <pre class="command"><code>curl -fLO https://ttr1563.github.io/cli-authenticator/install.sh
sh install.sh</code></pre>
          <p class="official"><code>"$HOME/.local/bin/otp" --help</code> で起動を確認できます。コマンド名だけで起動するには <code>~/.local/bin</code> をPATHに追加します。</p>
        </article>
      </div>
    </section>

    <section id="usage" class="section" aria-labelledby="usage-title">
      <h2 id="usage-title">使い方</h2>
      <p class="section-intro">コマンドで導入した場合は <code>otp</code> を使います。アーカイブから使う場合は、展開先でターミナルを開き、WindowsのPowerShellでは <code>.\otp.cmd</code>、macOS・Linuxでは <code>./otp</code> を使います。</p>
      <div class="guides">
        <article class="guide" id="register">
          <h3>サービスの2段階認証を登録する</h3>
          <p>サービスの2段階認証設定を開き、セットアップキー、登録リンク、設定用QRのいずれかを用意します。</p>
          <ul>
            <li>キーや <code>otpauth://totp</code> リンクは <code>otp add</code> を実行し、非表示の入力欄に入力します。</li>
            <li>設定用QRは <code>otp import</code> でカメラから読み取ります。PCに表示中のQRは、<code>otp import setup.png</code> のように画像からも読み取れます。</li>
            <li><code>otp list</code> でIDを確認し、<code>otp show 1</code> などで表示したコードをサービスの確認欄に入力します。</li>
          </ul>
          <p class="official">初回に解除用パスフレーズを設定します。Windowsでは15文字以上です。</p>
        </article>
        <article class="guide">
          <h3>認証コードを表示する</h3>
          <p><code>list</code> で登録IDを確認し、<code>show</code> にIDを指定します。</p>
          <pre class="command" aria-label="インストール後のコマンド"><code>otp list
otp show 1</code></pre>
          <pre class="command" aria-label="macOS Linuxのコマンド"><code>./otp list
./otp show 1</code></pre>
          <pre class="command" aria-label="Windowsのコマンド"><code>otp.cmd list
otp.cmd show 1</code></pre>
          <p class="official">PowerShellでは <code>.\otp.cmd</code> を使います。OSの時刻自動同期を有効にしてください。</p>
        </article>
        <article class="guide" id="import">
          <h3>Google Authenticatorから登録を取り込む</h3>
          <ol>
            <li><code>otp import</code> を実行します。アーカイブから起動する場合は <code>otp.cmd import</code>（Windows）または <code>./otp import</code>（macOS・Linux）を使います。初回は解除用パスフレーズを設定します。Windowsでは15文字以上が必要です。</li>
            <li>ブラウザーで「カメラを開始」を押し、スマホの移行QRを向けます。複数枚ある場合は順に読み取ります。</li>
            <li>取り込み後、ターミナルに表示される登録結果を確認します。</li>
          </ol>
          <details>
            <summary>画像から取り込む場合</summary>
            <p><code>import page1.png page2.jpg</code> のように、同じエクスポートの全画像を指定します。移行QR形式バージョン1の6桁・8桁TOTPを取り込めます。</p>
          </details>
          <p class="official"><a href="https://support.google.com/accounts/answer/1066447?hl=ja">Google公式のエクスポート手順</a></p>
        </article>
      </div>
    </section>

    <footer class="footer">
      <p>登録情報は端末内で暗号化します。WindowsではWindowsユーザーと解除用パスフレーズで保護します。macOS・Linuxではパスフレーズで保護します。別の端末では、サービスのセットアップキーや設定用QRから登録するか、Google Authenticatorの移行QRを使います。</p>
    </footer>
  </main>
</body>
</html>
{:/nomarkdown}
