#!/bin/bash

# ==============================================================================
# ネットワーク設定スクリプト (作成・削除対応版)
#
# 使い方:
#   sudo ./manage_network.sh up      # 設定を作成
#   sudo ./manage_network.sh down    # 設定を削除
# ==============================================================================

# === 設定項目 ===
# このセクションの値は、環境に合わせて変更してください。

# 物理インターフェース名
#PHY_IF="enp2s0"

# --- ネットワーク名前空間 1 ---
#NS1="ns2031"
#VLAN_ID1="2031"
#IPV4_ADDR1="10.33.31.10/24"
#IPV4_GW1="10.33.31.1"
#IPV6_ADDR1="2001:33:31::10/64"
#IPV6_GW1="2001:33:31::1"

# --- ネットワーク名前空間 2 ---
#NS2="ns2032"
#VLAN_ID2="2032"
#IPV4_ADDR2="10.33.32.10/24"
#IPV4_GW2="10.33.32.1"
#IPV6_ADDR2="2001:33:32::10/64"
#IPV6_GW2="2001:33:32::1"

# --- グローバルルート ---
#GLOBAL_IPV4_ROUTE="10.33.0.0/16"
#GLOBAL_IPV6_ROUTE="2001:33::/32"

# 物理インターフェース名
PHY_IF="enp3s0"

# --- ネットワーク名前空間 1 ---
NS1="ns3031"
VLAN_ID1="3031"
IPV4_ADDR1="10.13.31.10/24"
IPV4_GW1="10.13.31.1"
IPV6_ADDR1="2001:13:31::10/64"
IPV6_GW1="2001:13:31::1"

# --- ネットワーク名前空間 2 ---
NS2="ns3032"
VLAN_ID2="3032"
IPV4_ADDR2="10.13.32.10/24"
IPV4_GW2="10.13.32.1"
IPV6_ADDR2="2001:13:32::10/64"
IPV6_GW2="2001:13:32::1"

# --- グローバルルート ---
GLOBAL_IPV4_ROUTE="10.13.0.0/16"
GLOBAL_IPV6_ROUTE="2001:13::/32"

# === 関数定義 ===

# ------------------------------------------------------------------------------
# 設定を作成する関数
# ------------------------------------------------------------------------------
apply_config() {
  echo "🚀 ネットワーク設定を作成します..."

  # 1. ネットワーク名前空間の作成
  echo "==> [1/7] ネットワーク名前空間を作成中: $NS1, $NS2"
  ip netns add $NS1
  ip netns add $NS2

  # 2. VLANインターフェースの作成
  echo "==> [2/7] VLANインターフェースを作成中..."
  ip link add link $PHY_IF name ${PHY_IF}.${VLAN_ID1} type vlan id $VLAN_ID1
  ip link add link $PHY_IF name ${PHY_IF}.${VLAN_ID2} type vlan id $VLAN_ID2

  # 3. VLANインターフェースを各名前空間に移動
  echo "==> [3/7] VLANインターフェースを名前空間に移動中..."
  ip link set ${PHY_IF}.${VLAN_ID1} netns $NS1
  ip link set ${PHY_IF}.${VLAN_ID2} netns $NS2

  # 4. 各名前空間内でインターフェースを有効化
  echo "==> [4/7] インターフェースを有効化中..."
  ip netns exec $NS1 ip link set ${PHY_IF}.${VLAN_ID1} up
  ip netns exec $NS2 ip link set ${PHY_IF}.${VLAN_ID2} up
  ip netns exec $NS1 ip link set lo up
  ip netns exec $NS2 ip link set lo up

  # 5. IPアドレスの設定
  echo "==> [5/7] IPアドレスを設定中..."
  ip netns exec $NS1 ip a add $IPV4_ADDR1 dev ${PHY_IF}.${VLAN_ID1}
  ip netns exec $NS2 ip a add $IPV4_ADDR2 dev ${PHY_IF}.${VLAN_ID2}
  ip netns exec $NS1 ip -6 a add $IPV6_ADDR1 dev ${PHY_IF}.${VLAN_ID1}
  ip netns exec $NS2 ip -6 a add $IPV6_ADDR2 dev ${PHY_IF}.${VLAN_ID2}

  # 6. デフォルトゲートウェイの設定
  echo "==> [6/7] デフォルトゲートウェイを設定中..."
  ip netns exec $NS1 ip r add default via $IPV4_GW1
  ip netns exec $NS2 ip r add default via $IPV4_GW2
  ip netns exec $NS1 ip -6 r add default via $IPV6_GW1
  ip netns exec $NS2 ip -6 r add default via $IPV6_GW2

  # 7. グローバルなルーティング設定
  echo "==> [7/7] グローバルなルーティングを設定中..."
  ip r add $GLOBAL_IPV4_ROUTE dev $PHY_IF
  ip -6 r add $GLOBAL_IPV6_ROUTE dev $PHY_IF

  echo "🎉 ネットワーク設定が正常に完了しました！"
}

# ------------------------------------------------------------------------------
# 設定を削除する関数
# ------------------------------------------------------------------------------
delete_config() {
  echo "🧹 ネットワーク設定を削除します..."

  # 1. グローバルなルーティングを削除
  echo "==> [1/2] グローバルなルーティングを削除中..."
  # ルートが存在しない場合にエラーにならないよう `|| true` を追加
  ip r del $GLOBAL_IPV4_ROUTE dev $PHY_IF 2>/dev/null || true
  ip -6 r del $GLOBAL_IPV6_ROUTE dev $PHY_IF 2>/dev/null || true

  # 2. ネットワーク名前空間を削除
  # 名前空間を削除すると、中のVLANインターフェースなども自動的に削除されます
  echo "==> [2/2] ネットワーク名前空間を削除中: $NS1, $NS2"
  ip netns del $NS1 2>/dev/null || true
  ip netns del $NS2 2>/dev/null || true

  echo "✅ ネットワーク設定のクリーンアップが完了しました。"
}

# ------------------------------------------------------------------------------
# 使い方を表示する関数
# ------------------------------------------------------------------------------
usage() {
  echo "使い方: sudo $0 [up|down]"
  echo ""
  echo "  up    : ネットワーク設定を作成します。"
  echo "  down  : ネットワーク設定を削除します。"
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
