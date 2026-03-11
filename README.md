# LINE リッチメニュー管理

LINE公式アカウントのリッチメニューを管理するためのツールです。

## セットアップ（初回のみ）

### 1. 必要なツールを確認

ターミナル（Macの場合「ターミナル.app」）で以下を実行し、エラーが出なければOKです。

```bash
jq --version
curl --version
```

`jq` が無い場合は、以下のどちらかの方法でインストールしてください。

**方法A: Homebrew を使う場合**

```bash
# Homebrew が入っていなければ先にインストール
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# jq をインストール
brew install jq
```

**方法B: 直接ダウンロードする場合（Homebrew不要）**

```bash
# Apple Silicon Mac（M1/M2/M3/M4）の場合
curl -L -o /usr/local/bin/jq https://github.com/jqlang/jq/releases/download/jq-1.7.1/jq-macos-arm64
chmod +x /usr/local/bin/jq

# Intel Mac の場合
curl -L -o /usr/local/bin/jq https://github.com/jqlang/jq/releases/download/jq-1.7.1/jq-macos-amd64
chmod +x /usr/local/bin/jq
```

### 2. このフォルダをターミナルで開く

```bash
cd このリポジトリのパス
```

VS Code の場合はフォルダを開いて、メニューの「ターミナル」→「新しいターミナル」でもOKです。

### 3. トークンを設定する

`.env` ファイルを開き、各アカウントのチャネルアクセストークンを設定します。
トークンは [LINE Developers コンソール](https://developers.line.biz/) から取得できます。

```bash
# .env の中身（例）
# アカウント名を大文字にして _CHANNEL_ACCESS_TOKEN を付ける
MYACCOUNT_CHANNEL_ACCESS_TOKEN=xxxxxxxx

# テスト配信先のLINEユーザーID
MY_LINE_USER_ID=Uxxxxxxxx
```

## 使い方

### Claude Code と一緒に使う場合（おすすめ）

Claude Code を開いて、日本語で指示するだけでOKです。

```
「○○ のリッチメニュー一覧を見せて」
「○○ の △△ をデプロイして」
「テスト配信して」
「さっき作ったメニューを削除して」
```

新しいリッチメニューの作成方法は後述の「新しいリッチメニューを作るには」を参照してください。

### Claude Code なしで使う場合

対話型メニューを使って操作できます。

```bash
./menu.sh
```

```
==========================
  LINE リッチメニュー管理
==========================

操作を選んでください:
  1) リッチメニュー一覧を見る
  2) デプロイする
  3) テスト配信する
  4) 削除する
```

番号を入力するだけで操作できます。アカウントやメニューも番号で選択します。

## 新しいリッチメニューを作るには

Claude Code と一緒に作業する前提です。以下の情報を用意して Claude に伝えてください。

### 用意するもの

1. **どのアカウント向けか**（例: myaccount）
2. **メニューの用途**（例: 新規ユーザー向けウェルカムメニュー）
3. **リッチメニュー画像**（PNG形式）
4. **各ボタンに割り当てたいアクション**

### Claudeへの伝え方（例）

> myaccount に welcome のリッチメニューを作りたい。
> 画像はこれ（画像を添付）。
>
> - 左上の「予約する」→ LINE内予約を開始する postback
> - 右上の「サービスとは？」→ 【サービスとは？】と発話させる
> - 左下の「診断」→ 診断を開始する postback
> - 中央下の「コース一覧」→ 【コース一覧】と発話させる
> - 右下の「キャンペーン」→ https://example.com に遷移

### ポイント

- **画像を添付すれば**、Claude がボタンの位置やサイズを自動で判別します
- **アクションの種類**は以下の3つです。迷ったら「〇〇したい」と伝えれば Claude が適切な種類を選びます
  - **postback**: LINE内の機能を呼び出す（予約開始、診断開始など）
  - **message**: ユーザーの発話としてテキストを送信する（外部ツールと連携する場合に使用）
  - **uri**: Webページに遷移する
- 細かいパラメータ（座標、UTM、postback data など）は Claude が設定します
- 作成後は「テスト配信して」と伝えれば、自分のLINEで確認できます

## フォルダ構成

```
.env                    # トークン設定（※Git管理外）
.env.example            # .env のテンプレート
menu.sh                 # 対話型メニュー
deploy.sh               # デプロイスクリプト
accounts/
  {アカウント名}/
    {メニュー名}/
      spec.md    # メニューの指示書
      richmenu.json     # LINE APIに送るJSON定義
      image.png         # リッチメニュー画像
      richmenu-id.txt   # デプロイ後のrichMenuId
```

## 注意事項

- `.env` ファイルには機密情報が含まれます。他の人に共有しないでください
- 削除は取り消せません。実行前に確認メッセージが表示されます
- テスト配信は `MY_LINE_USER_ID` に設定したユーザーにのみ送られます
