<p align="center"><img src="assets/nopp.png" alt="nopp" width="128" height="128"></p>

<h1 align="center">nopp</h1>

**NOw Playing Post** — macOSのミュージック.appで聴いている曲を、ジャケット付きでXに投稿するためのCLIです。

ミュージックで曲を再生し、ターミナルで `nopp` を実行します。ブラウザに次のような投稿文が入り、ジャケット画像がクリップボードにコピーされます。

```text
🎧 #NowPlaying
夜の散歩 / 架空楽団
💿 街の灯り
```

Xの本文欄で **⌘V** を押し、画像と本文を確認して **⌘Enter** で投稿します。X APIの契約やアクセストークンは不要です。

## インストール

macOSと、XcodeまたはCommand Line Toolsに含まれるSwiftコンパイラが必要です。開発ツールが未導入なら `xcode-select --install` でインストールできます。

```sh
git clone https://github.com/PharaohKJ/nopp.git
cd nopp
make
./nopp --help
make install
```

既定のインストール先は `~/.local/bin/nopp` です。zshでコマンドが見つからない場合は、次の行を `~/.zshrc` に追加し、ターミナルを開き直してください。

```sh
export PATH="$HOME/.local/bin:$PATH"
```

初回は曲を再生しながら `nopp --check` を実行してください。ミュージックの操作許可を求められたら、使用中のターミナルに許可を与えます。後から「システム設定」→「プライバシーとセキュリティ」→「オートメーション」で変更できます。

## 使い方

| コマンド | 動作 |
| --- | --- |
| `nopp` | ジャケットをPNGでコピーし、既定のブラウザでXの投稿画面を開く |
| `nopp --text` | 投稿文だけを標準出力に書き出す |
| `nopp --check` | 専用クリップボードで画像の読み書きと投稿用URLを検証する。ブラウザは開かない |
| `nopp --no-art` | クリップボードを変更せず、本文だけで投稿画面を開く |
| `nopp --help` | ヘルプを表示する |

通常の `nopp` はクリップボードの内容を上書きします。画像を取得できなかった場合は投稿画面を開かずに終了します。曲が切り替わった直後なら少し待って再実行するか、`nopp --no-art` を使ってください。

## 仕組み

AppleScriptでミュージックから曲名、アーティスト名、アルバム名、ジャケットを取得します。投稿画面を開くときは、本文をXのWeb IntentのURLに含めるため、ブラウザの履歴に曲情報が残る場合があります。画像はMac上で長辺最大1,024ピクセルのPNGに変換し、ユーザーが貼り付けるまでXには送信しません。

## ライセンス

[MIT License](LICENSE) © 2026 Masayuki Katoh
