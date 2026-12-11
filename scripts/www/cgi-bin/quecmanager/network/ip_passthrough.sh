#!/bin/sh
. /usr/lib/qmanager/cgi_base.sh
. /usr/lib/qmanager/ippt_safe.sh
qlog_init "cgi_ip_passthrough"
cgi_headers
cgi_handle_options
helper=/usr/bin/qmanager_ippt_safe
if [ "$REQUEST_METHOD" = GET ]; then
    tx=$(sudo -n "$helper" status 2>/dev/null) || tx=failed
    # During apply/rollback the modem may not answer. Still expose transaction state.
    mode=unknown; nat=unknown; active=unknown
    if ippt_read; then mode="$IPPT_MODE"; nat="$IPPT_NAT"; fi
    active=$(ippt_active) || active=unknown
    jq -n --arg active "$active" --arg mode "$mode" --arg nat "$nat" --arg tx "$tx" \
        '{success:true,passthrough_mode:$mode,ippt_nat:$nat,transaction:$tx,active:$active}'
    exit 0
fi
if [ "$REQUEST_METHOD" = POST ]; then
    cgi_read_post
    action=$(printf '%s' "$POST_DATA" | jq -r '.action // empty')
    case "$action" in
        apply)
            mode=$(printf '%s' "$POST_DATA" | jq -r '.passthrough_mode // empty')
            case "$mode" in eth|disabled) ;; *) cgi_error invalid_action "Unsupported mode"; exit 0 ;; esac
            if sudo -n "$helper" start "$mode" >/dev/null 2>&1; then echo '{"success":true}'; else cgi_error apply_failed "Could not start safe IP passthrough transaction"; fi
            ;;
        confirm)
            if sudo -n "$helper" confirm >/dev/null 2>&1; then echo '{"success":true}'; else cgi_error apply_failed "Could not confirm IP passthrough"; fi
            ;;
        *) cgi_error invalid_action "Use apply or confirm" ;;
    esac
    exit 0
fi
cgi_method_not_allowed
