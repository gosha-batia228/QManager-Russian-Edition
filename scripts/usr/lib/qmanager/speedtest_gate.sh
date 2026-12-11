# Shared start lock: both providers run as the authenticated CGI user.
speedtest_gate() {
    umask 077
    local dir=/tmp/qmanager-speedtest-gate
    mkdir "$dir" 2>/dev/null || :
    [ -d "$dir" ] && [ ! -L "$dir" ] && [ -O "$dir" ] || return 1
    exec 8>"$dir/lock" || return 1
    flock -n 8 || return 1
}
