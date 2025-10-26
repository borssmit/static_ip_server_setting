#!/bin/bash
# -----------------------------
#  Script: set_static_ip.sh
#  Author: RADA / Bors
#  Purpose: Автоматическая настройка статического IP через Netplan
# -----------------------------

CONFIG_FILE="/etc/netplan/01-netcfg.yaml"

# --- Проверка прав ---
if [[ $EUID -ne 0 ]]; then
  echo "❌ Запусти скрипт с sudo:"
  echo "   sudo bash $0"
  exit 1
fi

echo "🔍 Определяем доступные сетевые интерфейсы..."
ip -br link show | awk '{print NR ") " $1}' | grep -v lo
read -p "👉 Введи имя интерфейса (например, ens160): " IFACE

if [[ -z "$IFACE" ]]; then
  echo "❌ Интерфейс не указан. Выход."
  exit 1
fi

# --- Ввод параметров ---
read -p "🌐 Введи статический IP (например, 192.168.1.101): " IPADDR
read -p "🧭 Введи маску сети (например, 24): " MASK
read -p "🚪 Введи шлюз (например, 192.168.1.1): " GATEWAY
read -p "📡 Введи DNS-серверы через запятую (например, 8.8.8.8,1.1.1.1): " DNS

# --- Подтверждение ---
echo ""
echo "✅ Проверим ввод:"
echo "Интерфейс: $IFACE"
echo "IP: $IPADDR/$MASK"
echo "Шлюз: $GATEWAY"
echo "DNS: $DNS"
read -p "Продолжить (y/n)? " CONFIRM
[[ "$CONFIRM" != "y" ]] && echo "Отменено пользователем." && exit 0

# --- Создание резервной копии ---
cp "$CONFIG_FILE" "${CONFIG_FILE}.bak_$(date +%Y%m%d_%H%M%S)" 2>/dev/null

# --- Генерация YAML ---
cat > "$CONFIG_FILE" <<EOF
network:
  version: 2
  renderer: networkd
  ethernets:
    $IFACE:
      dhcp4: no
      addresses:
        - $IPADDR/$MASK
      routes:
        - to: default
          via: $GATEWAY
      nameservers:
        addresses: [${DNS//,/ , }]
EOF

# --- Применение ---
echo ""
echo "💾 Применяем конфигурацию..."
netplan apply

echo ""
echo "✅ Готово! Текущие сетевые настройки:"
ip -br a show $IFACE
