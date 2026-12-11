#!/bin/sh
LIB_DIR="${QM_LIB_DIR:-/usr/lib/qmanager}"
. "$LIB_DIR/cgi_base.sh"
cgi_error "feature_disabled" "External monitoring notifications are disabled"
exit 0
