#!/bin/bash
# ==============================================================================
# KODA Music VPS Operations & Security Suite v5.9.3
# Устанавливает на VPS (104.143.215.130):
#   1. Защиту от DDoS / флуда на уровне ядра (iptables connlimit + hashlimit)
#   2. Прогрев кэша Топ-25 RU чарта (cron каждые 6 часов)
#   3. Мониторинг /koda-health, Caddy и диска с алертами в Telegram (cron каждые 5 мин)
#   4. Готовый сниппет Caddy-фильтра заголовка X-Koda-Client (включается после обновления клиентов)
# ==============================================================================
set -euo pipefail

GATEWAY_URL="${KODA_GATEWAY_URL:-https://104-143-215-130.sslip.io}"
AUDIO_CACHE_DIR="${KODA_AUDIO_CACHE_DIR:-/var/www/koda-audio}"
ENV_FILE="/etc/koda-ops.env"

echo "=== KODA VPS Ops & Security Setup v5.9.3 ==="

# 1. Сохранить настройки Telegram-мониторинга (chmod 600)
if [ -n "${TG_BOT_TOKEN:-}" ] && [ -n "${TG_CHAT_ID:-}" ]; then
  cat <<ENVEOF > "$ENV_FILE"
TG_BOT_TOKEN="${TG_BOT_TOKEN}"
TG_CHAT_ID="${TG_CHAT_ID}"
GATEWAY_URL="${GATEWAY_URL}"
AUDIO_CACHE_DIR="${AUDIO_CACHE_DIR}"
ENVEOF
  chmod 600 "$ENV_FILE"
  echo "[OK] Сохранены ключи Telegram-мониторинга в $ENV_FILE (chmod 600)"
elif [ ! -f "$ENV_FILE" ]; then
  cat <<ENVEOF > "$ENV_FILE"
TG_BOT_TOKEN=""
TG_CHAT_ID=""
GATEWAY_URL="${GATEWAY_URL}"
AUDIO_CACHE_DIR="${AUDIO_CACHE_DIR}"
ENVEOF
  chmod 600 "$ENV_FILE"
  echo "[INFO] Создан шаблон $ENV_FILE — впиши TG_BOT_TOKEN и TG_CHAT_ID для алертов в Telegram"
fi

# 2. Защита портов 80/443 от флуда и DDoS через iptables (без пересборки Caddy!)
if command -v iptables >/dev/null 2>&1; then
  if ! iptables -C INPUT -p tcp -m multiport --dports 80,443 --syn -m connlimit --connlimit-above 80 --connlimit-mask 32 -j REJECT --reject-with tcp-reset 2>/dev/null; then
    iptables -I INPUT 1 -p tcp -m multiport --dports 80,443 --syn -m connlimit --connlimit-above 80 --connlimit-mask 32 -j REJECT --reject-with tcp-reset || true
  fi
  if ! iptables -C INPUT -p tcp -m multiport --dports 80,443 -m conntrack --ctstate NEW -m hashlimit --hashlimit-name koda_http_flood --hashlimit-mode srcip --hashlimit-above 45/sec --hashlimit-burst 90 -j DROP 2>/dev/null; then
    iptables -I INPUT 2 -p tcp -m multiport --dports 80,443 -m conntrack --ctstate NEW -m hashlimit --hashlimit-name koda_http_flood --hashlimit-mode srcip --hashlimit-above 45/sec --hashlimit-burst 90 -j DROP 2>/dev/null || true
  fi
  if command -v netfilter-persistent >/dev/null 2>&1; then
    netfilter-persistent save >/dev/null 2>&1 || true
  fi
  echo "[OK] Применены правила iptables против DDoS/флуда на 80/443"
else
  echo "[WARN] iptables не найден — пропуск настройки kernel rate-limit"
fi

# 3. Скрипт прогрева кэша Топ-25 RU чарта (/usr/local/bin/koda-warm-charts.sh)
cat <<'WARMEOF' > /usr/local/bin/koda-warm-charts.sh
#!/bin/bash
set -u
[ -f /etc/koda-ops.env ] && source /etc/koda-ops.env
GATEWAY_URL="${GATEWAY_URL:-https://104-143-215-130.sslip.io}"
LOG_FILE="/var/log/koda-warm-charts.log"

echo "=== [$(date '+%Y-%m-%d %H:%M:%S')] Старт прогрева RU-чарта ===" >> "$LOG_FILE"

python3 - "$GATEWAY_URL" >> "$LOG_FILE" 2>&1 <<'PYEOF'
import json, re, sys, time, urllib.request

gw = sys.argv[1].rstrip('/')
headers = {
    "User-Agent": "KODA-Chart-Warmer/6.0.0",
    "Content-Type": "application/json",
    "Accept": "application/json",
    "X-Koda-Client": "koda-native-v5",
}

def fetch_ru_chart():
    urls = [
        "https://rss.applemarketingtools.com/api/v2/ru/music/most-played/25/songs.json",
        "https://rss.marketingtools.apple.com/api/v2/ru/music/most-played/25/songs.json",
    ]
    for u in urls:
        try:
            req = urllib.request.Request(u, headers={"User-Agent": headers["User-Agent"]})
            with urllib.request.urlopen(req, timeout=10) as resp:
                data = json.loads(resp.read().decode("utf-8"))
                results = data.get("feed", {}).get("results", [])
                if results:
                    return [(r.get("artistName", ""), r.get("name", "")) for r in results if r.get("name")]
        except Exception:
            continue
    return []

def make_track_key(artist, title):
    raw = f"{artist}__{title}".lower()
    return re.sub(r"[^a-zа-яё0-9_]", "", raw)[:160]

tracks = fetch_ru_chart()
print(f"Получено треков RU-чарта: {len(tracks)}")
warmed = 0
for artist, title in tracks[:25]:
    try:
        primary_artist = artist.split(",")[0].strip()
        payload = json.dumps({
            "track_key": make_track_key(primary_artist, title),
            "artist": primary_artist,
            "full_artist": artist,
            "title": title,
            "force_cache": True,
            "quality": "high",
            "uncensored": True,
            "preferred_provider": "itunes",
        }).encode("utf-8")
        req = urllib.request.Request(f"{gw}/koda-api/api/stream", data=payload, headers=headers, method="POST")
        with urllib.request.urlopen(req, timeout=22) as r:
            if r.status == 200:
                warmed += 1
    except Exception:
        pass
    time.sleep(3.0)
print(f"Прогрето треков: {warmed}/{min(25, len(tracks))}")
PYEOF

tail -n 300 "$LOG_FILE" > "${LOG_FILE}.tmp" 2>/dev/null && mv "${LOG_FILE}.tmp" "$LOG_FILE" || true
WARMEOF
chmod +x /usr/local/bin/koda-warm-charts.sh
echo "[OK] Установлен /usr/local/bin/koda-warm-charts.sh"

# 4. Скрипт мониторинга VPS + автоочистка кэша + алерты в Telegram (/usr/local/bin/koda-monitor.sh)
cat <<'MONEOF' > /usr/local/bin/koda-monitor.sh
#!/bin/bash
set -u
[ -f /etc/koda-ops.env ] && source /etc/koda-ops.env
GATEWAY_URL="${GATEWAY_URL:-https://104-143-215-130.sslip.io}"
AUDIO_CACHE_DIR="${AUDIO_CACHE_DIR:-/var/www/koda-audio}"
STATE_FILE="/tmp/koda_monitor_state"

send_tg() {
  local msg="$1"
  if [ -n "${TG_BOT_TOKEN:-}" ] && [ -n "${TG_CHAT_ID:-}" ]; then
    curl -fsS --max-time 10 -X POST "https://api.telegram.org/bot${TG_BOT_TOKEN}/sendMessage" \
      -d "chat_id=${TG_CHAT_ID}" \
      --data-urlencode "text=${msg}" >/dev/null 2>&1 || true
  fi
}

ISSUES=()

if ! systemctl is-active --quiet caddy 2>/dev/null; then
  systemctl restart caddy 2>/dev/null || true
  sleep 2
  if ! systemctl is-active --quiet caddy 2>/dev/null; then
    ISSUES+=("Caddy не запущен (перезапуск не помог)")
  else
    ISSUES+=("Caddy падал, но автоматически перезапущен")
  fi
fi

HEALTH_OUT=$(curl -fsS --max-time 6 -H "X-Koda-Client: koda-native-v5" "${GATEWAY_URL}/koda-health" 2>/dev/null || echo "FAIL")
if [[ "$HEALTH_OUT" != *"KODA OK"* ]]; then
  ISSUES+=("Шлюз /koda-health не отвечает (ответ: ${HEALTH_OUT:0:40})")
fi

DISK_PCT=$(df / | awk 'NR==2 {gsub("%",""); print $5}')
if [ "${DISK_PCT:-0}" -ge 85 ]; then
  if [ -d "$AUDIO_CACHE_DIR" ]; then
    find "$AUDIO_CACHE_DIR" -type f -mtime +3 -delete 2>/dev/null || true
    DISK_AFTER=$(df / | awk 'NR==2 {gsub("%",""); print $5}')
    ISSUES+=("Диск был заполнен на ${DISK_PCT}%, выполнена очистка кэша -> сейчас ${DISK_AFTER}%")
  else
    ISSUES+=("Диск заполнен на ${DISK_PCT}% (проверь свободное место)")
  fi
fi

PREV_STATE=$(cat "$STATE_FILE" 2>/dev/null || echo "OK")

if [ "${#ISSUES[@]}" -gt 0 ]; then
  SUMMARY=$(printf '• %s\n' "${ISSUES[@]}")
  if [ "$PREV_STATE" != "ALERT" ]; then
    send_tg "⚠️ KODA VPS Alert ($(hostname)):
${SUMMARY}"
    echo "ALERT" > "$STATE_FILE"
  fi
else
  if [ "$PREV_STATE" = "ALERT" ]; then
    send_tg "✅ KODA VPS восстановился: Caddy активен, /koda-health OK, диск ${DISK_PCT}%."
  fi
  echo "OK" > "$STATE_FILE"
fi
MONEOF
chmod +x /usr/local/bin/koda-monitor.sh
echo "[OK] Установлен /usr/local/bin/koda-monitor.sh"

# 5. Настроить cron (каждые 5 мин мониторинг + каждые 6 часов прогрев чартов)
cat <<'CRONEOF' > /etc/cron.d/koda-ops
SHELL=/bin/bash
PATH=/usr/local/sbin:/usr/local/bin:/sbin:/bin:/usr/sbin:/usr/bin
*/5 * * * * root /usr/local/bin/koda-monitor.sh
15 */6 * * * root /usr/local/bin/koda-warm-charts.sh
CRONEOF
chmod 644 /etc/cron.d/koda-ops
echo "[OK] Cron-задачи записаны в /etc/cron.d/koda-ops (мониторинг 5м, прогрев чартов 6ч)"

# 6. Сохранить готовый сниппет защиты Caddyfile (включать ПОСЛЕ обновления клиентов до v5.9.3+)
mkdir -p /etc/caddy
cat <<'CADDYEOF' > /etc/caddy/koda-client-guard.snippet
# Подключается внутри блока домена в /etc/caddy/Caddyfile после обновления всех пользователей до v5.9.3+:
#   import /etc/caddy/koda-client-guard.snippet
# Блокирует посторонний трафик на прокси-роуты (не трогая Google OAuth, /audio/* и /koda-health):
@blocked_foreign_proxy {
    path /sc-api/* /sc-web/* /sc-cdn/* /dz-api/* /piped-api/* /lrc-api/* /itunes-api/*
    not header X-Koda-Client koda-native-v5
}
respond @blocked_foreign_proxy "Forbidden" 403
CADDYEOF
echo "[OK] Создан /etc/caddy/koda-client-guard.snippet"

# Тестовый прогон мониторинга прямо сейчас
/usr/local/bin/koda-monitor.sh
echo "=== ГОТОВО: KODA VPS Ops & Security v5.9.3 установлены ==="
