#!/bin/sh
set -eu
D=$(mktemp -d)
trap 'rm -rf "$D"' EXIT
mkdir "$D/state"
WT_IPPT_BOOT_MARKER="$D/boot"
WT_IPPT_LAST="$D/last"
WT_IPPT_SAFE_LIB=scripts/usr/lib/qmanager/ippt_safe.sh
WT_IPPT_STATE_DIR="$D/state"
. scripts/usr/lib/qmanager/watch.sh
. "$WT_IPPT_SAFE_LIB"
sleep() { :; }
arping() { [ "$(cat "$D/arp")" = yes ]; }
ping() { return 1; }
ip() {
    case "$*" in
        'link show dev eth0') echo 'eth0: <UP,LOWER_UP>' ;;
        '-4 -o addr show dev bridge0') echo 'bridge0 inet 192.168.225.1/24' ;;
        'link set eth0 down'|'link set eth0 up') echo "$*" >> "$D/link" ;;
        *) return 1 ;;
    esac
}
qcmd() {
    case "$1" in
        'AT+QMAP="MPDN_rule"')
            if [ "$(cat "$D/mode")" = eth ]; then
                echo '+QMAP: "MPDN_rule",0,1,0,1,1'
            else echo '+QMAP: "MPDN_rule",0,0,0,0,0'; fi
            for n in 1 2 3; do echo "+QMAP: \"MPDN_rule\",$n,0,0,0,0"; done ;;
        'AT+QMAP="IPPT_NAT"') echo "+QMAP: \"IPPT_NAT\",$(cat "$D/nat")" ;;
        'AT+QMAP="MPDN_status"') echo "+QMAP: \"MPDN_status\",0,1,1,$(cat "$D/active")" ;;
        'AT+CGPADDR=1') echo "+CGPADDR: 1,\"$(cat "$D/carrier")\"" ;;
        *) echo "$1" >> "$D/writes"; return 1 ;;
    esac
    echo OK
}
boot_ippt_mode=eth
t2_wan_ipv4=37.28.177.156
echo "$t2_wan_ipv4" > "$D/carrier"
echo "$t2_wan_ipv4" > "$WT_IPPT_LAST"
echo eth > "$D/mode"; echo 1 > "$D/nat"; echo 1 > "$D/active"; echo no > "$D/arp"
: > "$D/link"; : > "$D/writes"
# Identical fixed address, cold boot; one renew after readiness delay.
_wt_check_ippt 100
_wt_check_ippt 119
[ ! -s "$D/link" ]; [ ! -e "$WT_IPPT_BOOT_MARKER" ]
_wt_check_ippt 120
[ -e "$WT_IPPT_BOOT_MARKER" ]
[ "$(cat "$D/link")" = "$(printf 'link set eth0 down\nlink set eth0 up')" ]
# Reset poller memory, not the OS boot marker.
_wt_ippt_ip=""; _wt_ippt_due=0; _wt_ippt_last_renew=-100000
_wt_check_ippt 200
_wt_check_ippt 250
[ "$(wc -l < "$D/link")" -eq 2 ]
# No redundant renew if router already owns the carrier address.
rm "$WT_IPPT_BOOT_MARKER"; : > "$D/link"; echo yes > "$D/arp"
[ "$(ippt_boot_renew "$t2_wan_ipv4" "$WT_IPPT_BOOT_MARKER" eth0 bridge0 "$D/state")" = already ]
[ -e "$WT_IPPT_BOOT_MARKER" ]; [ ! -s "$D/link" ]
# Fail closed on disabled NAT, disabled mode, inactive session, stale IP, pending transaction.
rm "$WT_IPPT_BOOT_MARKER"; echo no > "$D/arp"
check_blocked() {
    if ippt_boot_renew "$t2_wan_ipv4" "$WT_IPPT_BOOT_MARKER" eth0 bridge0 "$D/state"; then exit 1; fi
    [ ! -e "$WT_IPPT_BOOT_MARKER" ]; [ ! -s "$D/link" ]
}
echo 0 > "$D/nat"; check_blocked; echo 1 > "$D/nat"
echo disabled > "$D/mode"; check_blocked; echo eth > "$D/mode"
echo 0 > "$D/active"; check_blocked; echo 1 > "$D/active"
echo 10.0.0.2 > "$D/carrier"; check_blocked; echo "$t2_wan_ipv4" > "$D/carrier"
echo awaiting_confirmation > "$D/state/state"; check_blocked; rm "$D/state/state"
# Existing IP-change handling still schedules a renewal once the boot is marked.
: > "$WT_IPPT_BOOT_MARKER"
_wt_ippt_ip="$t2_wan_ipv4"; _wt_ippt_due=0; _wt_ippt_last_renew=-100000
t2_wan_ipv4=37.28.177.158
_wt_check_ippt 300
[ "$_wt_ippt_due" -eq 320 ]; [ ! -s "$D/link" ]
_wt_check_ippt 320
wait
[ "$(wc -l < "$D/link")" -eq 2 ]
[ "$(cat "$WT_IPPT_LAST")" = "$t2_wan_ipv4" ]
[ ! -s "$D/writes" ]
echo 'IPPT boot renewal tests passed'
