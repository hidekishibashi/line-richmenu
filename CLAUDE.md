# LINE リッチメニュー プロジェクト

LINE Messaging APIを使い、curlコマンドでリッチメニューを管理するプロジェクト。

## 対象アカウント

`.env` に定義されたアカウントが対象。ユーザーから新しいアカウントの追加を依頼されたら、以下を行う：
1. `.env` に `{ACCOUNT大文字}_CHANNEL_ACCESS_TOKEN` を追加
2. `accounts/{アカウント名}/` ディレクトリを作成

## ファイル構成

```
.env                    # 各アカウントのトークン（git管理外）
.env.example            # .env のテンプレート
deploy.sh               # 共通デプロイスクリプト
accounts/
  {アカウント名}/
    {メニュー名}/
      spec.md    # メニューの指示書（画像・アクション等の要件）
      richmenu.json     # リッチメニューのJSON定義（API送信用）
      image.png         # リッチメニュー画像
      richmenu-id.txt   # デプロイ後のrichMenuId（自動記録）
      alias-id.txt      # リッチメニューエイリアスID（タブ切り替え用、任意）
```

- ディレクトリ名はメニューの用途がわかる英語ケバブケースにする
- `richmenu-id.txt` は `deploy.sh` 実行時に自動で書き込まれる
- `spec.md` は `spec-template.md` のフォーマットに従って作成する
- リッチメニューの作成・変更時は必ず `spec.md` を作成・更新する（richmenu.json だけでなく）
- APIから既存リッチメニューをインポートする際も `spec.md` を生成する
- `alias-id.txt` はタブ切り替え用のエイリアスID。タブ切り替えが必要なメニューのみ手動で作成する
- エイリアスIDは同一アカウント内で一意にする（例: `alias-{account}-{menu-name}`）

## 認証情報

- `.env` でアカウントごとにトークンを管理
- トークン変数名の規則: `{ACCOUNT大文字}_CHANNEL_ACCESS_TOKEN`
- GitHub操作用: `GITHUB_TOKEN` を `.env` に設定し、`export $(grep GITHUB_TOKEN .env | xargs)` で読み込む
- `.env` は `.gitignore` に含め、絶対にコミットしない
- 読み込み方法: `export $(grep {変数名} .env | xargs)`
  - トークンに `/` 等が含まれるため `source` は使わない

## 注意事項

- リッチメニューの削除は実行前にユーザーに確認を取る
- エイリアスの削除も実行前にユーザーに確認を取る
- `.env` の中身（トークン）をレスポンスや出力に含めない

## コーディング規約

- シェルスクリプトでは `set -euo pipefail` を先頭に記述する
- curlコマンドには `-s`（silent）と適切なヘッダーを付与する
- 認証ヘッダー: `Authorization: Bearer $TOKEN`
- レスポンスは `jq` で整形して表示する

## Skills（よく使う操作）

### デプロイ（リッチメニュー作成 + 画像アップロード）
```bash
./deploy.sh <アカウント名> <メニュー名>
# 例: ./deploy.sh myaccount main-menu
```

### リッチメニュー一覧取得
```bash
export $(grep {ACCOUNT}_CHANNEL_ACCESS_TOKEN .env | xargs)
curl -s --header "Authorization: Bearer $TOKEN" \
  "https://api.line.me/v2/bot/richmenu/list" | jq '.richmenus[] | {richMenuId, name, chatBarText, size}'
```

### デフォルトリッチメニューに設定
```bash
curl -s -X POST --header "Authorization: Bearer $TOKEN" \
  "https://api.line.me/v2/bot/user/all/richmenu/{richMenuId}"
```

### リッチメニュー削除
```bash
curl -s -X DELETE --header "Authorization: Bearer $TOKEN" \
  "https://api.line.me/v2/bot/richmenu/{richMenuId}"
```

### エイリアス一覧取得
```bash
export $(grep {ACCOUNT}_CHANNEL_ACCESS_TOKEN .env | xargs)
curl -s --header "Authorization: Bearer $TOKEN" \
  "https://api.line.me/v2/bot/richmenu/alias/list" | jq .
```

### エイリアス削除
```bash
curl -s -X DELETE --header "Authorization: Bearer $TOKEN" \
  "https://api.line.me/v2/bot/richmenu/alias/{richMenuAliasId}"
```

### 既存リッチメニューのインポート（APIから取得してローカルに保存）
1. 一覧取得で対象の richMenuId を確認
2. `GET /v2/bot/richmenu/{richMenuId}` で JSON定義を取得
3. `GET https://api-data.line.me/v2/bot/richmenu/{richMenuId}/content` で画像をダウンロード
4. `accounts/{アカウント}/{メニュー名}/` にファイルを配置
