#!/bin/bash
# ========================================================================================
# QManager Russian Edition для Quectel RM520N-GL
# Quectel Modem Manager
# https://github.com/dr-dolomite/QManager-RM520N
#
# Usage (use whichever downloader your modem has — curl or wget both work):
#   curl -fsSL -o /tmp/qmanager-installer.sh \
#     https://github.com/gosha-batia228/QManager-Russian-Edition/raw/refs/heads/eu-edition/qmanager-installer.sh && \
#     bash /tmp/qmanager-installer.sh
#
# Environment variables:
#   QMANAGER_VERSION  Pin a specific release version (default: latest including pre-releases)
#   QMANAGER_REPO     Override the GitHub repo to install from
#                     (default: gosha-batia228/QManager-Russian-Edition)
#
# ========================================================================================

# --- Configuration -----------------------------------------------------------

GITHUB_REPO="${QMANAGER_REPO:-gosha-batia228/QManager-Russian-Edition}"
GITHUB_API="https://api.github.com/repos/${GITHUB_REPO}/releases"
ARCHIVE_PATH="/tmp/qmanager.tar.gz"
CHECKSUM_PATH="/tmp/qmanager_sha256sum.txt"
EXTRACT_DIR="/tmp/qmanager_install"

# Device paths (must match install_rm520n.sh / uninstall_rm520n.sh)
WWW_ROOT="/usrdata/qmanager/www"
CGI_DIR="/usrdata/qmanager/www/cgi-bin/quecmanager"
LIB_DIR="/usr/lib/qmanager"
BIN_DIR="/usr/bin"
SYSTEMD_DIR="/lib/systemd/system"
CONF_DIR="/etc/qmanager"

# --- Colors & Formatting -----------------------------------------------------

if [ -t 1 ]; then
    BOLD='\033[1m'
    DIM='\033[2m'
    RED='\033[0;31m'
    GREEN='\033[0;32m'
    YELLOW='\033[1;33m'
    CYAN='\033[0;36m'
    NC='\033[0m'
else
    BOLD='' DIM='' RED='' GREEN='' YELLOW='' CYAN='' NC=''
fi

# --- Helpers -----------------------------------------------------------------

info()  { printf "  ${GREEN}*${NC}  %s\n" "$1"; }
warn()  { printf "  ${YELLOW}!${NC}  %s\n" "$1"; }
err()   { printf "  ${RED}x${NC}  %s\n" "$1"; }
step()  { printf "\n  ${CYAN}>${NC}  ${BOLD}%s${NC}\n" "$1"; }

die() {
    err "$1"
    exit 1
}

# --- Checks ------------------------------------------------------------------

check_root() {
    [ "$(id -u)" -eq 0 ] || die "Этот скрипт необходимо запускать от имени root"
}

check_platform() {
    # RM520N-GL runs SDXLEMUR kernel on ARMv7l
    if [ ! -d /usrdata ]; then
        die "Платформа RM520N-GL не обнаружена (отсутствует /usrdata)"
    fi
}

is_installed() {
    [ -d "$LIB_DIR" ] || [ -d "$CGI_DIR" ] || [ -f "$SYSTEMD_DIR/qmanager-poller.service" ]
}

# --- Download Helper ---------------------------------------------------------

# curl/wget auto-detection — mirrors scripts/usr/lib/qmanager/downloader.sh.
# This bootstrap runs before that library is on disk, so the logic is inlined.
# curl is preferred; wget is a first-class fallback so curl need not be
# pre-installed. The download itself is the authoritative TLS test.
_DL_TOOL=""

resolve_downloader() {
    if [ -z "$_DL_TOOL" ]; then
        if command -v curl >/dev/null 2>&1; then
            _DL_TOOL="curl"
        elif command -v wget >/dev/null 2>&1; then
            _DL_TOOL="wget"
        else
            _DL_TOOL="none"
        fi
    fi
    [ "$_DL_TOOL" != "none" ]
}

download_file() {
    local url="$1" dest="$2" rc

    resolve_downloader || return 1

    case "$_DL_TOOL" in
        curl) curl -fsSL -o "$dest" "$url" 2>/dev/null ;;
        wget) wget -q -T 60 -O "$dest" "$url" 2>/dev/null ;;
    esac
    rc=$?
    [ "$rc" -ne 0 ] && rm -f "$dest"
    return "$rc"
}

# --- GitHub API Helper -------------------------------------------------------

fetch_release_info() {
    local api_url="$1" tmp_file="/tmp/qm_installer_api.json"
    local is_list=false
    rm -f "$tmp_file"

    # Detect if we're querying the list endpoint (array) vs a single release (object)
    case "$api_url" in */releases|*/releases\?*) is_list=true ;; esac

    if ! download_file "$api_url" "$tmp_file"; then
        return 1
    fi

    # Parse with jq if available, otherwise fallback to grep
    if command -v jq >/dev/null 2>&1; then
        if $is_list; then
            RELEASE_TAG=$(jq -r '.[0].tag_name // empty' "$tmp_file" 2>/dev/null)
        else
            RELEASE_TAG=$(jq -r '.tag_name // empty' "$tmp_file" 2>/dev/null)
        fi
    else
        # Fallback: grep for tag_name in JSON (first match)
        RELEASE_TAG=$(grep -o '"tag_name"[[:space:]]*:[[:space:]]*"[^"]*"' "$tmp_file" | head -1 | cut -d'"' -f4)
    fi

    rm -f "$tmp_file"
    [ -n "$RELEASE_TAG" ]
}

# ========================================================================================
# Option 1 — Install
# ========================================================================================

do_install() {
    check_root
    check_platform

    printf "\n"
    if is_installed; then
        warn "QManager уже установлен. Будет выполнено обновление."
        printf "\n  Продолжить? [y/N] (д — да, н — нет) "
        read -r ans
        case "$ans" in y|Y|yes|YES|д|Д|да|Да|ДА) ;; *) printf "\n  Операция отменена.\n\n"; return ;; esac
    fi

    # Resolve release version
    step "Проверка доступной версии..."
    RELEASE_TAG=""

    if [ -n "${QMANAGER_VERSION:-}" ]; then
        info "Выбранная версия: $QMANAGER_VERSION"
        if ! fetch_release_info "${GITHUB_API}/tags/${QMANAGER_VERSION}"; then
            die "Версия $QMANAGER_VERSION не найдена на GitHub"
        fi
    else
        # Fetch all releases (includes pre-releases) — latest first
        if ! fetch_release_info "${GITHUB_API}?per_page=1"; then
            die "Не удалось получить сведения о последней версии с GitHub. Проверьте подключение к интернету."
        fi
    fi

    info "Версия: $RELEASE_TAG"

    # Construct download URLs
    local base_url="https://github.com/${GITHUB_REPO}/releases/download/${RELEASE_TAG}"
    local tarball_url="${base_url}/qmanager.tar.gz"
    local checksum_url="${base_url}/sha256sum.txt"

    # Download tarball
    step "Загрузка QManager Russian Edition ${RELEASE_TAG}..."
    printf "     %s\n" "$tarball_url"

    rm -f "$ARCHIVE_PATH"
    if ! download_file "$tarball_url" "$ARCHIVE_PATH"; then
        printf "\n"
        die "Не удалось скачать файл. Проверьте подключение к интернету."
    fi
    [ -f "$ARCHIVE_PATH" ] || die "Ошибка загрузки — архив не найден"

    local size
    size=$(du -k "$ARCHIVE_PATH" 2>/dev/null | awk '{print $1 "K"}')
    info "Архив qmanager.tar.gz скачан ($size)"

    # Download and verify checksum
    rm -f "$CHECKSUM_PATH"
    if download_file "$checksum_url" "$CHECKSUM_PATH" && [ -s "$CHECKSUM_PATH" ]; then
        local expected_sha256 actual_sha256
        expected_sha256=$(awk '{print $1}' "$CHECKSUM_PATH")
        actual_sha256=$(sha256sum "$ARCHIVE_PATH" 2>/dev/null | awk '{print $1}')

        if [ -z "$actual_sha256" ]; then
            rm -f "$ARCHIVE_PATH" "$CHECKSUM_PATH"
            die "Утилита sha256sum недоступна — установка непроверенного архива запрещена"
        elif [ "$actual_sha256" != "$expected_sha256" ]; then
            err "Контрольные суммы SHA-256 не совпадают!"
            err "  Ожидалось: $expected_sha256"
            err "  Получено:  $actual_sha256"
            rm -f "$ARCHIVE_PATH" "$CHECKSUM_PATH"
            die "Проверка целостности не пройдена — архив может быть повреждён или изменён"
        else
            info "Контрольная сумма SHA-256 проверена"
        fi
    else
        rm -f "$ARCHIVE_PATH" "$CHECKSUM_PATH"
        die "Файл контрольной суммы недоступен — установка непроверенного архива запрещена"
    fi
    rm -f "$CHECKSUM_PATH"

    # Extract
    step "Распаковка архива..."
    rm -rf "$EXTRACT_DIR"
    tar xzf "$ARCHIVE_PATH" -C /tmp/ 2>/dev/null || die "Ошибка распаковки — архив может быть повреждён"
    [ -d "$EXTRACT_DIR" ] || die "Ошибка распаковки — каталог $EXTRACT_DIR не найден"
    info "Архив распакован в $EXTRACT_DIR"

    # Run install_rm520n.sh from the archive
    step "Запуск установки QManager Russian Edition..."
    printf "\n"
    if [ -f "$EXTRACT_DIR/install_rm520n.sh" ]; then
        chmod +x "$EXTRACT_DIR/install_rm520n.sh"
        bash "$EXTRACT_DIR/install_rm520n.sh"
    else
        die "Скрипт install_rm520n.sh не найден в архиве"
    fi

    # Cleanup
    step "Очистка временных файлов..."
    rm -f "$ARCHIVE_PATH"
    info "Временные файлы удалены"
}

# ========================================================================================
# Option 2 — Uninstall
# ========================================================================================

do_uninstall() {
    check_root
    check_platform

    printf "\n"
    if ! is_installed; then
        warn "Похоже, QManager не установлен."
        printf "\n  Всё равно продолжить? [y/N] (д — да, н — нет) "
        read -r ans
        case "$ans" in y|Y|yes|YES|д|Д|да|Да|ДА) ;; *) printf "\n  Операция отменена.\n\n"; return ;; esac
    fi

    if [ -f "$EXTRACT_DIR/uninstall_rm520n.sh" ]; then
        step "Запуск удаления QManager..."
        printf "\n"
        bash "$EXTRACT_DIR/uninstall_rm520n.sh"
    else
        warn "Скрипт удаления не найден: $EXTRACT_DIR/uninstall_rm520n.sh"
        warn "Если установлена предыдущая версия, подключитесь по SSH и выполните:"
        printf "\n     bash /tmp/qmanager_install/uninstall_rm520n.sh\n\n"
    fi
}

# ========================================================================================
# Option 3 — Download Only
# ========================================================================================

do_download_only() {
    printf "\n"

    # Resolve release version
    step "Проверка доступной версии..."
    RELEASE_TAG=""

    if [ -n "${QMANAGER_VERSION:-}" ]; then
        info "Выбранная версия: $QMANAGER_VERSION"
        if ! fetch_release_info "${GITHUB_API}/tags/${QMANAGER_VERSION}"; then
            die "Версия $QMANAGER_VERSION не найдена на GitHub"
        fi
    else
        if ! fetch_release_info "${GITHUB_API}?per_page=1"; then
            die "Не удалось получить сведения о последней версии с GitHub. Проверьте подключение к интернету."
        fi
    fi

    local tarball_url="https://github.com/${GITHUB_REPO}/releases/download/${RELEASE_TAG}/qmanager.tar.gz"

    step "Загрузка QManager Russian Edition ${RELEASE_TAG}..."
    printf "     %s\n" "$tarball_url"

    rm -f "$ARCHIVE_PATH"
    if ! download_file "$tarball_url" "$ARCHIVE_PATH"; then
        printf "\n"
        die "Не удалось скачать файл. Проверьте подключение к интернету."
    fi

    if [ -f "$ARCHIVE_PATH" ]; then
        local size
        size=$(du -k "$ARCHIVE_PATH" 2>/dev/null | awk '{print $1 "K"}')
        info "Файл скачан в $ARCHIVE_PATH ($size)"
        printf "\n"
        printf "  Для установки позже:\n\n"
        printf "     cd /tmp && tar xzf qmanager.tar.gz\n"
        printf "     cd qmanager_install && bash install_rm520n.sh\n\n"
    else
        die "Ошибка загрузки"
    fi
}

# ========================================================================================
# Menu
# ========================================================================================

show_menu() {
    clear 2>/dev/null || true
    printf "\n"
    printf "  ${CYAN}====================================================${NC}\n"
    printf "  ${BOLD} QManager Russian Edition для Quectel RM520N-GL${NC}\n"
    printf "  ${DIM}            Мастер установки${NC}\n"
    printf "  ${CYAN}====================================================${NC}\n"
    printf "\n"

    # Show install status
    if is_installed; then
        printf "  Состояние: ${GREEN}Установлен${NC}\n"
    else
        printf "  Состояние: ${DIM}Не установлен${NC}\n"
    fi
    printf "\n"

    printf "  ${BOLD}[1]${NC}  Установить / обновить QManager\n"
    printf "  ${BOLD}[2]${NC}  Удалить QManager\n"
    printf "  ${BOLD}[3]${NC}  Только скачать\n"
    printf "\n"
    printf "  ${DIM}[0]  Выход${NC}\n"
    printf "\n"
    printf "  Выберите действие: "
}

# ========================================================================================
# Entrypoint
# ========================================================================================

main() {
    show_menu
    read -r choice

    case "$choice" in
        1) do_install ;;
        2) do_uninstall ;;
        3) do_download_only ;;
        0) printf "\n  До свидания.\n\n"; exit 0 ;;
        *)
            printf "\n"
            err "Неверный пункт меню: $choice"
            printf "\n"
            exit 1
            ;;
    esac
}

main

