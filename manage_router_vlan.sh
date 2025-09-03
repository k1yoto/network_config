#!/bin/bash

# ==============================================================================
# ルーター側 VLANインターフェース設定スクリプト
#
# 使い方:
#   sudo ./manage_router_vlan.sh up      # 設定を作成
#   sudo ./manage_router_vlan.sh down    # 設定を削除
# ==============================================================================

# === 設定項目 ===
# --- インターフェース 1 ---
PHY_IF1="rif2031"
VLAN_ID1="2031"
IPV4_ADDR1="10.33.31.1/24"
IPV6_ADDR1="2001:33:31::1/64"

# --- インターフェース 2 ---
PHY_IF2="rif2032"
VLAN_ID2="2032"
IPV4_ADDR2="10.33.32.1/24"
IPV6_ADDR2="2001:33:32::1/64"

# --- 動的変数 ---
# VLANインターフェース名を上記の設定から自動的に生成
VLAN_IF1="${PHY_IF1}.${VLAN_ID1}"
VLAN_IF2="${PHY_IF2}.${VLAN_ID2}"


# === 関数定義 ===

# ------------------------------------------------------------------------------
# 設定を作成する関数
# ------------------------------------------------------------------------------
apply_config() {
  echo "🚀 VLANインターフェースの設定を作成します..."

  # --- 設定 1 ---
  echo "==> 設定中: $VLAN_IF1 on $PHY_IF1"
  # 1. VLANインターフェースを作成
  ip link add link $PHY_IF1 name $VLAN_IF1 type vlan id $VLAN_ID1
  # 2. インターフェースを有効化
  ip link set $VLAN_IF1 up
  # 3. IPアドレスを割り当て
  ip a add $IPV4_ADDR1 dev $VLAN_IF1
  ip -6 a add $IPV6_ADDR1 dev $VLAN_IF1

  echo ""
  # --- 設定 2 ---
  echo "==> 設定中: $VLAN_IF2 on $PHY_IF2"
  ip link add link $PHY_IF2 name $VLAN_IF2 type vlan id $VLAN_ID2
  ip link set $VLAN_IF2 up
  ip a add $IPV4_ADDR2 dev $VLAN_IF2
  ip -6 a add $IPV6_ADDR2 dev $VLAN_IF2

  echo ""
  echo "🎉 設定が正常に完了しました！"
}

# ------------------------------------------------------------------------------
# 設定を削除する関数
# ------------------------------------------------------------------------------
delete_config() {
  echo "🧹 VLANインターフェースの設定を削除します..."

  # VLANインターフェースを削除すると、関連するIPアドレスも自動的に削除されます。
  echo "==> 削除中: $VLAN_IF1"
  # インターフェースが存在しない場合にエラーにならないよう `|| true` を追加
  ip link del $VLAN_IF1 2>/dev/null || true

  echo "==> 削除中: $VLAN_IF2"
  ip link del $VLAN_IF2 2>/dev/null || true

  echo "✅ クリーンアップが完了しました。"
}

# ------------------------------------------------------------------------------
# 使い方を表示する関数
# ------------------------------------------------------------------------------
usage() {
    echo "使い方: sudo $0 [up|down]"
    echo ""
    echo "  up    : VLANインターフェースとIPアドレスを設定します。"
    echo "  down  : 設定した内容を削除します。"
    echo ""
    exit 1
}


# === メイン処理 ===

# コマンドが失敗した場合、スクリプトを直ちに終了する
set -e

# root権限で実行されているかチェック
if [ "$(id -u)" -ne 0 ]; then
  echo "エラー: このスクリプトはroot権限で実行する必要があります。" >&2
  exit 1
fi

# 第一引数 ($1) に基づいて処理を分岐
case "$1" in
  up|apply)
    apply_config
    ;;
  down|delete)
    delete_config
    ;;
  *)
    # 引数がない、または不正な場合は使い方を表示
    usage
    ;;
esac

exit 0
