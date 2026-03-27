#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"

# === ユーティリティ ===

load_token() {
  local account="$1"
  local token_var="$(echo "$account" | tr '[:lower:]' '[:upper:]')_CHANNEL_ACCESS_TOKEN"
  export $(grep "$token_var" "$ROOT_DIR/.env" | xargs)
  TOKEN="${!token_var}"
  if [ -z "$TOKEN" ]; then
    echo "エラー: $token_var が .env に設定されていません"
    exit 1
  fi
}

select_account() {
  echo ""
  echo "アカウントを選んでください:"
  local accounts=()
  for dir in "$ROOT_DIR"/accounts/*/; do
    [ -d "$dir" ] && accounts+=("$(basename "$dir")")
  done

  if [ ${#accounts[@]} -eq 0 ]; then
    echo "エラー: accounts/ にアカウントがありません"
    exit 1
  fi

  for i in "${!accounts[@]}"; do
    echo "  $((i+1))) ${accounts[$i]}"
  done

  read -rp "> " choice
  if [[ "$choice" =~ ^[0-9]+$ ]] && [ "$choice" -ge 1 ] && [ "$choice" -le "${#accounts[@]}" ]; then
    ACCOUNT="${accounts[$((choice-1))]}"
  else
    echo "無効な選択です"
    exit 1
  fi
}

select_menu() {
  local account="$1"
  echo ""
  echo "メニューを選んでください:"
  local menus=()
  for dir in "$ROOT_DIR"/accounts/"$account"/*/; do
    [ -d "$dir" ] && menus+=("$(basename "$dir")")
  done

  if [ ${#menus[@]} -eq 0 ]; then
    echo "エラー: accounts/$account/ にメニューがありません"
    exit 1
  fi

  for i in "${!menus[@]}"; do
    echo "  $((i+1))) ${menus[$i]}"
  done

  read -rp "> " choice
  if [[ "$choice" =~ ^[0-9]+$ ]] && [ "$choice" -ge 1 ] && [ "$choice" -le "${#menus[@]}" ]; then
    MENU="${menus[$((choice-1))]}"
  else
    echo "無効な選択です"
    exit 1
  fi
}

# === 操作 ===

do_list() {
  select_account
  load_token "$ACCOUNT"
  echo ""
  echo "=== $ACCOUNT のリッチメニュー一覧 ==="
  curl -s --header "Authorization: Bearer $TOKEN" \
    "https://api.line.me/v2/bot/richmenu/list" \
    | jq -r '.richmenus[] | "  ID: \(.richMenuId)\n  名前: \(.name)\n  チャットバー: \(.chatBarText)\n  サイズ: \(.size.width)x\(.size.height)\n"'
}

do_deploy() {
  select_account
  select_menu "$ACCOUNT"

  local menu_dir="$ROOT_DIR/accounts/$ACCOUNT/$MENU"

  if [ ! -f "$menu_dir/richmenu.json" ]; then
    echo "エラー: $menu_dir/richmenu.json が見つかりません"
    exit 1
  fi
  if [ ! -f "$menu_dir/image.png" ]; then
    echo "エラー: $menu_dir/image.png が見つかりません"
    exit 1
  fi

  echo ""
  echo "以下をデプロイします:"
  echo "  アカウント: $ACCOUNT"
  echo "  メニュー: $MENU"
  read -rp "よろしいですか？ (y/n) > " confirm
  [ "$confirm" != "y" ] && echo "キャンセルしました" && exit 0

  "$ROOT_DIR/deploy.sh" "$ACCOUNT" "$MENU"
}

do_test() {
  select_account
  select_menu "$ACCOUNT"
  load_token "$ACCOUNT"

  local menu_dir="$ROOT_DIR/accounts/$ACCOUNT/$MENU"
  if [ ! -f "$menu_dir/richmenu-id.txt" ]; then
    echo "エラー: richmenu-id.txt がありません（先にデプロイしてください）"
    exit 1
  fi

  export $(grep MY_LINE_USER_ID "$ROOT_DIR/.env" | xargs)
  if [ -z "${MY_LINE_USER_ID:-}" ]; then
    echo "エラー: MY_LINE_USER_ID が .env に設定されていません"
    exit 1
  fi

  local rich_menu_id
  rich_menu_id=$(tr -d '\n' < "$menu_dir/richmenu-id.txt")

  echo ""
  echo "テスト配信します:"
  echo "  アカウント: $ACCOUNT"
  echo "  メニュー: $MENU"
  echo "  richMenuId: $rich_menu_id"

  curl -s -X POST \
    "https://api.line.me/v2/bot/user/$MY_LINE_USER_ID/richmenu/$rich_menu_id" \
    --header "Authorization: Bearer $TOKEN" | jq .

  echo "テスト配信しました"
}

do_alias_list() {
  select_account
  load_token "$ACCOUNT"
  echo ""
  echo "=== $ACCOUNT のエイリアス一覧 ==="
  curl -s --header "Authorization: Bearer $TOKEN" \
    "https://api.line.me/v2/bot/richmenu/alias/list" \
    | jq -r '.aliases[] | "  エイリアスID: \(.richMenuAliasId)\n  richMenuId: \(.richMenuId)\n"'
}

do_delete() {
  select_account
  select_menu "$ACCOUNT"
  load_token "$ACCOUNT"

  local menu_dir="$ROOT_DIR/accounts/$ACCOUNT/$MENU"
  if [ ! -f "$menu_dir/richmenu-id.txt" ]; then
    echo "エラー: richmenu-id.txt がありません"
    exit 1
  fi

  local rich_menu_id
  rich_menu_id=$(tr -d '\n' < "$menu_dir/richmenu-id.txt")

  echo ""
  echo "以下を削除します:"
  echo "  アカウント: $ACCOUNT"
  echo "  メニュー: $MENU"
  echo "  richMenuId: $rich_menu_id"
  read -rp "本当に削除しますか？ (y/n) > " confirm
  [ "$confirm" != "y" ] && echo "キャンセルしました" && exit 0

  curl -s -X DELETE \
    --header "Authorization: Bearer $TOKEN" \
    "https://api.line.me/v2/bot/richmenu/$rich_menu_id" | jq .

  echo "削除しました"
}

# === メインメニュー ===

echo "=========================="
echo "  LINE リッチメニュー管理"
echo "=========================="
echo ""
echo "操作を選んでください:"
echo "  1) リッチメニュー一覧を見る"
echo "  2) デプロイする"
echo "  3) テスト配信する"
echo "  4) 削除する"
echo "  5) エイリアス一覧を見る"
echo ""
read -rp "> " action

case "$action" in
  1) do_list ;;
  2) do_deploy ;;
  3) do_test ;;
  4) do_delete ;;
  5) do_alias_list ;;
  *) echo "無効な選択です" && exit 1 ;;
esac
