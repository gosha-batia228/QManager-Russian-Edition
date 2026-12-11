#!/bin/sh
. /usr/lib/qmanager/cgi_base.sh
qlog_init "cgi_yandex_speedtest"
cgi_headers
cgi_handle_options
export PATH="/opt/bin:/usr/bin:/bin:$PATH"
umask 077
CLI=/usr/bin/qmanager_yandex-internetometer
[ -x "$CLI" ] && command -v curl >/dev/null && command -v jq >/dev/null || { echo '{"ok":false,"error":"not_installed"}'; exit 0; }
D=/tmp/qmanager-yandex-speedtest
mkdir "$D" 2>/dev/null || :
[ -d "$D" ] && [ ! -L "$D" ] && [ -O "$D" ] || { echo '{"ok":false,"error":"state_unavailable"}'; exit 0; }
case "$REQUEST_METHOD" in
 GET) "$CLI" status ;;
 POST)
    cgi_read_post
    action=$(printf '%s' "$POST_DATA" | jq -r '.action // empty')
    case "$action" in
      start)
        . /usr/lib/qmanager/speedtest_gate.sh
        speedtest_gate || { echo '{"ok":false,"error":"already_running"}'; exit 0; }
        pid=$(cat /tmp/qmanager_speedtest.pid 2>/dev/null)
        if [ -n "$pid" ] && pid_alive "$pid"; then echo '{"ok":false,"error":"already_running"}'; exit 0; fi
        "$CLI" start 8>&- ;;
      stop) "$CLI" stop ;;
      *) echo '{"ok":false,"error":"invalid_action"}' ;;
    esac ;;
 *) echo '{"ok":false,"error":"method_not_allowed"}' ;;
esac
