#!/bin/sh
set -eu
. scripts/usr/lib/qmanager/ippt_safe.sh
. scripts/usr/lib/qmanager/semver.sh
D=$(mktemp -d)
trap 'rm -rf "$D"' EXIT
sleep() { :; }
qcmd() {
    case "$1" in
      'AT+QMAP="MPDN_rule"')
        if [ "$(cat "$D/mode")" = eth ]; then
          echo '+QMAP: "MPDN_rule",0,1,0,1,1'
        elif [ "$(cat "$D/mode")" = other ]; then
          echo '+QMAP: "MPDN_rule",0,1,0,3,1'
        else
          echo '+QMAP: "MPDN_rule",0,0,0,0,0'
        fi
        for n in 1 2 3; do echo "+QMAP: \"MPDN_rule\",$n,0,0,0,0"; done ;;
      'AT+QMAP="IPPT_NAT"') echo "+QMAP: \"IPPT_NAT\",$(cat "$D/nat")" ;;
      'AT+QMAP="MPDN_status"') echo '+QMAP: "MPDN_status",0,1,1,1' ;;
      *)
        printf '%s\n' "$1" >> "$D/writes"
        case "$1" in
          'AT+QMAP="IPPT_NAT",1') echo 1 > "$D/nat"; echo disabled > "$D/mode" ;;
          'AT+QMAP="MPDN_rule",0,1,0,1,1,"FF:FF:FF:FF:FF:FF"') [ "$(cat "$D/nat")" = 1 ] || return 1; echo eth > "$D/mode" ;;
          'AT+QMAP="MPDN_rule",0') echo disabled > "$D/mode" ;;
          'AT+QMAP="connect",0,0'|'AT+QMAP="connect",0,1'|'AT+QMAPWAC=1') : ;;
          *) return 1 ;;
        esac ;;
    esac
    echo OK
}
echo disabled > "$D/mode"; echo 0 > "$D/nat"; : > "$D/writes"
ippt_apply eth
[ "$(cat "$D/mode")" = eth ]; [ "$(cat "$D/nat")" = 1 ]
[ "$(head -n1 "$D/writes")" = 'AT+QMAP="IPPT_NAT",1' ]
[ "$(ippt_active)" = active ]
: > "$D/writes"; ippt_apply eth; [ ! -s "$D/writes" ]
ippt_apply disabled; [ "$(cat "$D/mode")" = disabled ]; [ "$(cat "$D/nat")" = 1 ]
echo eth > "$D/mode"; echo 0 > "$D/nat"; : > "$D/writes"
ippt_apply eth
[ "$(head -n1 "$D/writes")" = 'AT+QMAP="connect",0,0' ]
[ "$(cat "$D/mode")" = eth ]; [ "$(cat "$D/nat")" = 1 ]
echo other > "$D/mode"; : > "$D/writes"
if ippt_apply eth; then exit 1; fi
[ ! -s "$D/writes" ]
semver_compare v0.1.19-eu.6-ru.2 v0.1.19-eu.6-ru.1
semver_compare v0.1.19-eu.6-ru.10 v0.1.19-eu.6-ru.2
echo 'IPPT mock and version tests passed'
