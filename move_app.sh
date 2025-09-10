#!/bin/sh

set -euo pipefail


# ==============================
# Настройки
# ==============================

SRC_DIR="/volume1"   # откуда переносим
DST_DIR="/volume3"   # куда переносим
APP_DIR="$DST_DIR"   # база для ссылок
LOG_FILE="/var/log/app_migration.log"

# Создаем лог
exec >> tee -a "$LOG_FILE" 2>&1

echo "=== Запуск переноса приложений ==="
echo "Источник: $SRC_DIR"
echo "Назначение: $DST_DIR"
date
echo "---------------------------------"

# ==============================
# Часть 1: Копирование каталогов @app*
# ==============================
echo "[1/2] Копирование каталогов @app*"

find "$SRC_DIR" -maxdepth 1 -type d -name "@app*" -print0 | while IFS= read -r -d '' dir; do
    dirname=$(basename "$dir")
    target_dir="$DST_DIR/$dirname"
    echo " Перенос $dirname ..."
    sudo rsync -aHAX --progress "$dir/" "$target_dir/"
    echo "    Завершено: $dir  $target_dir"
done

# ==============================
# Часть 2: Пересоздание символических ссылок
# ==============================
echo "[2/2] Пересоздание символических ссылок"

for app_dir in "$APP_DIR/@appstore"/*; do
    [ -d "$app_dir" ] || continue
    app_name=$(basename "$app_dir")
    pkg_dir="/var/packages/$app_name"
    echo " Обработка $app_name"

    # Создаём папку пакета, если её нет
    sudo mkdir -p "$pkg_dir"

    # Удаляем только старые симлинки (не затрагиваем реальные каталоги/файлы)
    for link in target etc home tmp var share; do
        if [ -L "$pkg_dir/$link" ]; then
            sudo rm -f "$pkg_dir/$link"
        fi
    done

    # Создаем новые символические ссылки
    sudo ln -s "$APP_DIR/@appstore/$app_name" "$pkg_dir/target"
    sudo ln -s "$APP_DIR/@appconf/$app_name"  "$pkg_dir/etc"
    sudo ln -s "$APP_DIR/@apphome/$app_name"  "$pkg_dir/home"
    sudo ln -s "$APP_DIR/@apptemp/$app_name"  "$pkg_dir/tmp"
    sudo ln -s "$APP_DIR/@appdata/$app_name"  "$pkg_dir/var"
    sudo ln -s "$APP_DIR/@appshare/$app_name"  "$pkg_dir/share"

    echo "    Ссылки обновлены для $app_name"
    echo "---------------------------------"

done

echo "=== Перенос завершён успешно ==="
date