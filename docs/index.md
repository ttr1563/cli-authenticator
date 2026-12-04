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
  <script async src="https://www.googletagmanager.com/gtm.js?id=GTM-MVWXBZF8"></script>
  <script>
    window.dataLayer = window.dataLayer || [];
    function gtag(){dataLayer.push(arguments);}
    gtag('js', new Date());
  </script>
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

      <figure class="terminal" id="terminal-demo">
        <div class="demo" aria-label="対話画面の操作デモ" role="group">
          <div class="terminal-bar">
            <code>$ otp</code>
            <span>操作デモ</span>
          </div>
          <div class="terminal-screen">
            <div class="demo-picker" tabindex="-1">
              <div class="demo-title">CLI Authenticator</div>
              <label class="demo-search">Search: <input type="search" aria-label="デモのアカウントを検索" maxlength="64" autocomplete="off" spellcheck="false" disabled></label>
              <div class="terminal-result"><span>Code:</span> <strong>420381</strong> <span id="demo-time">(18s remaining)</span> <button class="demo-copy" type="button" aria-label="サンプルコードをコピー" hidden>[Copy]</button></div>
              <div class="demo-accounts" role="group" aria-label="デモのアカウント">
                <button type="button" aria-pressed="true" disabled>Example / dev@example.invalid</button>
                <button type="button" aria-pressed="false" disabled>Example / work@example.invalid</button>
                <p class="demo-empty" hidden>No matching accounts.</p>
              </div>
              <div class="demo-keys">Up/Down <span>/ Search</span> <span class="demo-copy-key" hidden>c Copy</span> <span>q Quit</span></div>
              <div class="demo-detail" role="status">Home/End &nbsp; PgUp/PgDn</div>
            </div>
            <button class="demo-reopen" type="button" hidden>もう一度開く</button>
          </div>
        </div>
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
  "https://github.com/ttr1563/cli-authenticator/releases/download/v1.6.0/cli-authenticator-1.6.0-1.$(uname -m).rpm"</code></pre>
            </div>
            <p><code>yum</code> を使う環境では <code>dnf</code> を置き換えます。RPM署名を必須にしている環境では、<a href="#shell">シェルインストーラー</a>を使います。<a href="https://github.com/ttr1563/cli-authenticator/releases/download/v1.6.0/RPM-SHA256SUMS.txt">RPMのSHA-256</a></p>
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
          <p>サービスの認証設定を開き、セットアップキー、登録リンク、設定用QRのいずれかを用意します。</p>
          <p>初回の登録時に、<a href="#vault-unlock">保管庫の解除方法</a>を設定します。</p>
          <dl>
            <div><dt><code>otp add</code></dt><dd>セットアップキーや <code>otpauth://totp</code> リンクを非表示の入力欄に入力します。</dd></div>
            <div><dt><code>otp import</code></dt><dd>ブラウザーに端末内のカメラページが開きます。そこでカメラを許可し、設定用QRを読み取ります。PNG・JPEG画像は <code>otp import setup.png</code> のように指定すると、ターミナルから読み取れます。</dd></div>
          </dl>
        </article>
        <article id="vault-unlock">
          <h3>保管庫の解除</h3>
          <p><strong>v1.6.0</strong>では、Windows・macOS・Linuxの初回設定と普段の解除に数字4桁のPINを使います。PINを3回間違えると30分待機します。</p>
          <p>既に使っている場合は、PIN対応版への更新後の初回だけ、これまでのパスフレーズを入力してからPINを設定します。保存済みの認証情報を旧パスフレーズで読み出し、新しい解除方式に切り替えて引き継ぐためです。切り替え後の保管庫はPIN対応版で開いてください。</p>
          <aside aria-label="旧バージョンについての注意">
            <p><strong>v1.5.0を使う場合</strong>は、従来のパスフレーズが必要です。新規に設定するときは、Windowsは15文字以上、macOS・Linuxは1文字以上です。英数字や記号を自由に組み合わせられます。<code>Create a vault passphrase</code> に入力し、<code>Confirm the vault passphrase</code> に同じ内容を入力します。</p>
          </aside>
        </article>
        <article id="terminal-ui">
          <h3>対話画面（TUI）でコードを見る</h3>
          <p>アカウントを登録したら、ターミナルで引数なしの <code>otp</code> を実行して、<a href="#vault-unlock">保管庫を解除</a>します。一覧で選んだアカウントのワンタイムコードが <code>Code</code> に表示され、残り秒数とともに自動で更新されます。</p>
          <dl>
            <div><dt><kbd>↑</kbd> <kbd>↓</kbd></dt><dd>一覧のアカウントを選びます。<kbd>Home</kbd>／<kbd>End</kbd> で先頭・末尾へ、<kbd>Page Up</kbd>／<kbd>Page Down</kbd> でページ単位に移動します。</dd></div>
            <div><dt><kbd>/</kbd></dt><dd><code>Search</code> にアカウント名やサービス名の一部を入力します。<kbd>Enter</kbd> で絞り込んだ一覧に戻り、一覧で <kbd>Esc</kbd> を押すと検索を解除します。</dd></div>
            <div><dt><kbd>c</kbd> または <code>[Copy]</code></dt><dd>クリップボードが使えるデスクトップでは、一覧で <kbd>c</kbd> を押すか <code>[Copy]</code> をクリックすると、選んだコードだけをコピーできます。</dd></div>
            <div><dt><kbd>q</kbd></dt><dd>一覧から対話画面を閉じます。</dd></div>
          </dl>
          <p>Linuxデスクトップでコピーするには、Waylandの <code>wl-copy</code> またはX11の <code>xclip</code> を使います。SSHでは画面に表示されたコードを確認できます。</p>
          <p><a href="#terminal-demo">操作デモで試す</a></p>
        </article>
        <article id="show-code">
          <h3>コマンドで一覧・コードを表示する</h3>
          <p><code>otp list</code> は、この端末の通常一覧にあるアカウントをID順に表示します。表示するのは、各行の先頭の登録ID、サービス名（登録がある場合）、アカウント名だけです。</p>
          <p>ワンタイムコードを見るには <code>otp show ID</code> を使います。IDの指定は必須です。たとえば下の一覧で <code>work@example.invalid</code> のコードを見る場合は <code>otp show 2</code> を実行します。</p>
          <figure class="snippet command-example">
            <figcaption>実行例</figcaption>
            <pre tabindex="0"><samp>$ otp list
1  Example / dev@example.invalid
2  Example / work@example.invalid

$ otp show 2
420381  (18s remaining)</samp></pre>
          </figure>
          <p><code>otp show 2</code> はID 2のコード（登録設定に応じて6桁または8桁）と、切り替わるまでの残り秒数を1回表示して終了します。時間が切れたら同じコマンドをもう一度実行します。コードが合わない場合は、端末の時刻自動同期を確認してください。</p>
        </article>
        <article id="update">
          <h3>新版を確認・導入する</h3>
          <p>更新コマンドに対応した版では、<code>otp --version</code> で現在の版、<code>otp update --list</code> でこの端末向けの新しい安定版を確認できます。</p>
          <p><code>otp update</code> は最新の安定版、<code>otp update --version バージョン番号</code> は指定した新しい版を選びます。PowerShell・シェルで導入した場合は配布ファイルを検証して切り替えます。Homebrew・RPM・手動展開の場合は導入方法に応じた手順が表示されます。</p>
          <p>v1.6.0以前からは<a href="#install">最初に使った導入方法</a>で更新してください。更新コマンドは保管庫を開かず、PINは通常の操作をするときに入力します。</p>
        </article>
        <article id="commands">
          <h3>コマンド一覧</h3>
          <dl>
            <div><dt><code>otp</code></dt><dd><a href="#terminal-ui">対話画面を開き</a>、選んだアカウントのコードを自動更新します。</dd></div>
            <div><dt><code>otp add</code></dt><dd>セットアップキーや登録リンクで1件登録します。キーを使う場合はアカウント名を入力し、サービス名は任意で設定します。</dd></div>
            <div><dt><code>otp import</code></dt><dd>端末内のカメラページをブラウザーで開きます。カメラの既定番号は0です。別のカメラは <code>otp import --camera 1</code>、画像ファイルは <code>otp import setup.png</code> のように指定します。</dd></div>
            <div><dt><code>otp list</code></dt><dd>通常一覧のアカウントのIDと名前を表示します。</dd></div>
            <div><dt><code>otp show ID</code></dt><dd>指定した1件の現在のワンタイムコードを表示します。</dd></div>
            <div><dt><code>otp remove ID</code></dt><dd>指定した1件をこの端末から削除します。確認メッセージが出たら、同じIDを入力します。</dd></div>
            <div><dt><code>otp archive ID</code></dt><dd>アカウントを通常一覧と対話画面から退避します。</dd></div>
            <div><dt><code>otp list --archived</code></dt><dd>退避中のアカウントとIDを表示します。</dd></div>
            <div><dt><code>otp unarchive ID</code></dt><dd>退避中のアカウントを同じIDで通常一覧に戻します。</dd></div>
            <div><dt><code>otp purge ID</code></dt><dd>退避中のアカウントを保管庫から削除します。確認欄に同じIDを入力します。</dd></div>
            <div><dt><code>otp update --list</code></dt><dd><a href="#update">利用できる新しい版</a>を表示します。</dd></div>
            <div><dt><code>otp --help</code></dt><dd>利用できるコマンドを表示します。詳細は <code>otp import --help</code> のように、調べたいコマンド名に続けて指定します。</dd></div>
          </dl>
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
            <dd><a href="https://github.com/ttr1563/cli-authenticator/releases/download/v1.6.0/cli-authenticator-windows-x64.zip">x64 ZIP</a></dd>
          </div>
          <div>
            <dt>macOS <small>11以降</small></dt>
            <dd>
              <a href="https://github.com/ttr1563/cli-authenticator/releases/download/v1.6.0/cli-authenticator-macos-apple-silicon.tar.gz">Appleシリコン</a>
              <a href="https://github.com/ttr1563/cli-authenticator/releases/download/v1.6.0/cli-authenticator-macos-intel.tar.gz">Intel</a>
            </dd>
          </div>
          <div>
            <dt>Linux <small>glibc 2.28以降</small></dt>
            <dd>
              <a href="https://github.com/ttr1563/cli-authenticator/releases/download/v1.6.0/cli-authenticator-linux-x64.tar.gz">x64</a>
              <a href="https://github.com/ttr1563/cli-authenticator/releases/download/v1.6.0/cli-authenticator-linux-arm64.tar.gz">ARM64</a>
            </dd>
          </div>
        </dl>
        <p class="release-links">
          <a href="https://github.com/ttr1563/cli-authenticator/releases/tag/v1.6.0">リリースノート</a>
          <a href="https://github.com/ttr1563/cli-authenticator/releases/download/v1.6.0/SHA256SUMS.txt">SHA-256</a>
        </p>
      </div>
    </section>
  </main>

  <footer class="shell site-footer">
    <p>認証情報は端末内で暗号化します。カメラ取り込みも端末内で行います。</p>
    <a href="https://github.com/ttr1563/cli-authenticator/blob/main/LICENSE">MIT License</a>
  </footer>
</body>
</html>
{:/nomarkdown}
