#!/usr/bin/env bash
set -Eeuo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

fail() { echo "[ОШИБКА] $*" >&2; exit 1; }
trap 'echo "[ОШИБКА] Сбой на строке $LINENO" >&2' ERR

command -v docker >/dev/null || fail "Docker не найден"
command -v curl >/dev/null || fail "curl не найден"
command -v awk >/dev/null || fail "awk не найден"
docker info >/dev/null 2>&1 || fail "Docker Engine не запущен"
docker compose version >/dev/null || fail "Docker Compose недоступен"

echo "[1/3] Проверка Compose..."
docker compose config -q || fail "Ошибка в compose.yaml или .env"

echo "[2/3] Запуск сервисов..."
docker compose up -d

echo "[3/3] Ожидание HTTP-сервиса..."
PORT="$(docker compose port app 80 | awk -F: 'END {print $NF}')"
[[ "$PORT" =~ ^[0-9]+$ ]] || fail "Не удалось определить порт app"
for ((i=1; i<=20; i++)); do
    if curl -fsS --max-time 2 "http://127.0.0.1:${PORT}/" >/dev/null; then
        echo "[OK] Веб-сервис доступен: http://127.0.0.1:${PORT}/"
        docker compose ps
        exit 0
    fi
    sleep 2
done
fail "Приложение не ответило за время ожидания; проверьте docker compose logs app"