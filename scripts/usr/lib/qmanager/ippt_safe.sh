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
