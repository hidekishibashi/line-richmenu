#!/bin/bash
set -euo pipefail

if [ $# -lt 2 ]; then
  echo "使い方: ./deploy.sh <アカウント名> <メニュー名>"
  echo "例: ./deploy.sh myaccount main-menu"
  exit 1
fi

ACCOUNT="$1"
MENU="$2"
ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
MENU_DIR="$ROOT_DIR/accounts/$ACCOUNT/$MENU"

if [ ! -d "$MENU_DIR" ]; then
  echo "エラー: ディレクトリが見つかりません: $MENU_DIR"
  exit 1
fi

TOKEN_VAR="$(echo "${ACCOUNT}" | tr '[:lower:]' '[:upper:]')_CHANNEL_ACCESS_TOKEN"
export $(grep "$TOKEN_VAR" "$ROOT_DIR/.env" | xargs)
TOKEN="${!TOKEN_VAR}"

if [ -z "$TOKEN" ]; then
  echo "エラー: $TOKEN_VAR が .env に設定されていません"
  exit 1
fi

echo "==> リッチメニューを作成 [$ACCOUNT/$MENU]..."
RESULT=$(curl -s -X POST "https://api.line.me/v2/bot/richmenu" \
  --header "Authorization: Bearer $TOKEN" \
  --header "Content-Type: application/json" \
  --data @"$MENU_DIR/richmenu.json")

RICH_MENU_ID=$(echo "$RESULT" | jq -r '.richMenuId')
if [ "$RICH_MENU_ID" = "null" ] || [ -z "$RICH_MENU_ID" ]; then
  echo "エラー: リッチメニュー作成に失敗しました"
  echo "$RESULT" | jq .
  exit 1
fi
echo "$RICH_MENU_ID" > "$MENU_DIR/richmenu-id.txt"
echo "    richMenuId: $RICH_MENU_ID"

echo "==> 画像をアップロード..."
curl -s -X POST "https://api-data.line.me/v2/bot/richmenu/$RICH_MENU_ID/content" \
  --header "Authorization: Bearer $TOKEN" \
  --header "Content-Type: image/png" \
  --data-binary @"$MENU_DIR/image.png" | jq .

echo "==> 完了"
