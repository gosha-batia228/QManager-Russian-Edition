#!/bin/sh
# Strict readback: unknown rules are never overwritten by the simplified UI.
ippt_at() {
    local out
    out=$(qcmd "$1" 2>/dev/null) || return 1
    out=$(printf '%s\n' "$out" | tr -d '\r')
    printf '%s\n' "$out" | grep -qx OK || return 1
    printf '%s\n' "$out"
}
ippt_read() {
    local rules nat
    rules=$(ippt_at 'AT+QMAP="MPDN_rule"') || return 1
    IPPT_MODE=$(printf '%s\n' "$rules" | awk -F, '
        /^\+QMAP: "MPDN_rule",/ {
            if ($2 !~ /^[0-3]$/ || seen[$2]++) { bad=1; next }
            n++
            if ($2==0) {
                if ($3==0 && $4==0 && $5==0 && $6==0 && NF==6) mode="disabled"
                else if ($3==1 && $4==0 && $5==1 && $6==1 && (NF==6 || (NF==7 && $7=="\"FF:FF:FF:FF:FF:FF\""))) mode="eth"
                else mode="unsupported"
            } else if ($3!=0 || $4!=0 || $5!=0 || $6!=0 || NF!=6) bad=1
        }
        END {if(n!=4 || bad || mode=="") exit 1; print mode}
    ') || return 1
    nat=$(ippt_at 'AT+QMAP="IPPT_NAT"') || return 1
    IPPT_NAT=$(printf '%s\n' "$nat" | sed -n 's/^+QMAP: "IPPT_NAT",\([01]\)$/\1/p')
    case "$IPPT_NAT" in 0|1) ;; *) return 1 ;; esac
}
# Runtime status is independent of the stored rule (0=inactive, 1=active).
ippt_active() {
    local raw
    raw=$(ippt_at 'AT+QMAP="MPDN_status"') || return 1
    printf '%s\n' "$raw" | awk -F, '
        /^\+QMAP: "MPDN_status",0,/ { if (++n!=1 || NF!=5) bad=1; v=($3==1 && $4==1 && $5==1)?"active":(($3==0 || $4==0 || $5==0)?"inactive":"unknown") }
        END {if(n!=1 || bad) exit 1; print v}'
}
ippt_write() { ippt_at "$1" >/dev/null; }
ippt_verify() {
    local attempt=0
    while [ "$attempt" -lt 6 ]; do
        if ippt_read && [ "$IPPT_MODE" = "$1" ] && [ "$IPPT_NAT" = 1 ]; then return 0; fi
        attempt=$((attempt+1)); sleep 2
    done
    return 1
}
# Applies only known automatic Ethernet or router mode. Never writes NAT=0,
# USB protocol, DNS, APN, firewall or unrelated MPDN rules.
ippt_apply() {
    local wanted="$1" reconnect=0
    case "$wanted" in eth|disabled) ;; *) return 1 ;; esac
    ippt_read || return 1
    case "$IPPT_MODE" in eth|disabled) ;; *) return 1 ;; esac
    if [ "$IPPT_MODE" = "$wanted" ] && [ "$IPPT_NAT" = 1 ]; then return 0; fi
    if [ "$IPPT_NAT" = 0 ]; then
        # The firmware rejects NAT changes while a data call is active.
        if [ "$IPPT_MODE" = eth ]; then
            ippt_write 'AT+QMAP="connect",0,0' || return 1
            reconnect=1
        fi
        if ! ippt_write 'AT+QMAP="IPPT_NAT",1'; then
            # Restore the call if we disconnected it. Never write NAT=0.
            [ "$IPPT_MODE" != eth ] || ippt_write 'AT+QMAP="connect",0,1' || :
            return 1
        fi
        ippt_read && [ "$IPPT_NAT" = 1 ] || return 1
    fi
    if [ "$IPPT_MODE" != "$wanted" ]; then
        case "$wanted" in
            eth) ippt_write 'AT+QMAP="MPDN_rule",0,1,0,1,1,"FF:FF:FF:FF:FF:FF"' || : ;;
            disabled) ippt_write 'AT+QMAP="MPDN_rule",0' || :
                      ippt_write 'AT+QMAPWAC=1' || : ;;
        esac
    fi
    if [ "$wanted" = eth ] && [ "$reconnect" = 1 ]; then
        ippt_write 'AT+QMAP="connect",0,1' || :
    fi
    ippt_verify "$wanted"
}

# Once per OS boot, refresh the downstream DHCP client only if no live ARP reply
# proves it already holds the carrier address. All modem operations are read-only.
# The caller may retry an unsuccessful readiness check, but never a link cycle.
ippt_boot_renew() (
    local carrier="$1" marker="$2" eth="$3" bridge="$4" state_dir="$5" raw current state pid flag
    [ ! -e "$marker" ] || { echo already; return 0; }
    [ -d "$state_dir" ] && [ ! -L "$state_dir" ] || return 1
    exec 8>"$state_dir/lock" || return 1
    flock -n 8 || return 1
    [ ! -e "$marker" ] || { echo already; return 0; }
    state=$(cat "$state_dir/state" 2>/dev/null) || state=idle
    case "$state" in applying|awaiting_confirmation|rollback_failed) return 1 ;; esac
    [ ! -e "$state_dir/previous" ] || return 1
    for flag in /tmp/qmanager_update.pid /tmp/qmanager_config_restore.pid; do
        pid=$(cat "$flag" 2>/dev/null) || continue
        case "$pid" in ""|*[!0-9]*) continue ;; esac
        [ ! -d "/proc/$pid" ] || return 1
    done
    ippt_read && [ "$IPPT_MODE" = eth ] && [ "$IPPT_NAT" = 1 ] || return 1
    [ "$(ippt_active)" = active ] || return 1
    raw=$(ippt_at 'AT+CGPADDR=1') || return 1
    current=$(printf '%s\n' "$raw" | sed -n 's/^+CGPADDR: 1,"\([0-9.]*\)"$/\1/p')
    [ "$current" = "$carrier" ] || return 1
    ip link show dev "$eth" 2>/dev/null | grep -q 'LOWER_UP' || return 1
    [ -n "$(ip -4 -o addr show dev "$bridge" 2>/dev/null)" ] || return 1
    # Never refresh a working link merely because the poller has restarted.
    if { command -v arping >/dev/null 2>&1 && arping -c 1 -w 2 -I "$bridge" "$carrier" >/dev/null 2>&1; } || ping -c 1 -W 2 -I "$bridge" "$carrier" >/dev/null 2>&1; then
        (umask 077; : > "$marker") || return 1
        echo already
        return 0
    fi
    # Record the attempt before touching the link, even if link-up later fails.
    (umask 077; : > "$marker") || return 1
    # Best-effort restoration even if the worker is interrupted.
    trap 'ip link set "$eth" up >/dev/null 2>&1 || :' EXIT
    trap 'exit 1' HUP INT TERM
    if ip link set "$eth" down >/dev/null 2>&1; then
        sleep 3
        if ip link set "$eth" up >/dev/null 2>&1; then
            trap - EXIT HUP INT TERM
            echo renewed
            return 0
        fi
    fi
    echo failed
    return 1
)
