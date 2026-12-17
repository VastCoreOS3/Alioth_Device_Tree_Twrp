#!/system/bin/sh
#
# Alioth (Redmi K40 / POCO F3 / Mi 11X) — runtime device identity
#
# One recovery image serves all three retail variants. The image is built as
# the K40, so at boot the identity is rewritten from ro.boot.hwc:
#
#   INDIA -> aliothin  Mi 11X
#   CN    -> alioth    Redmi K40
#   other -> alioth    POCO F3
#
# resetprop (TW_INCLUDE_RESETPROP) is used when available so that properties
# already set by init can be overwritten; otherwise plain setprop is enough,
# because all of these are still unset when this service runs.
#

SETPROP="setprop"
[ -x /system/bin/resetprop ] && SETPROP="resetprop -n"

set_device_codename() {
    for p in \
        ro.product.name \
        ro.build.product \
        ro.vendor.product.device \
        ro.system.product.device \
        ro.system_ext.product.device \
        ro.odm.product.device \
        ro.product.device \
        ro.product.product.device \
        ro.product.bootimage.device \
        ro.product.odm.device \
        ro.product.system.device \
        ro.product.system_ext.device \
        ro.product.vendor.device ; do
        $SETPROP "$p" "$1"
    done
}

# $1 = model, $2 = brand, $3 = codename
set_identity() {
    for p in \
        ro.product.model \
        ro.product.odm.model \
        ro.product.system.model \
        ro.product.vendor.model \
        ro.product.system_ext.model \
        ro.product.product.model ; do
        $SETPROP "$p" "$1"
    done

    for p in \
        ro.product.brand \
        ro.product.odm.brand \
        ro.product.system.brand \
        ro.product.system_ext.brand \
        ro.product.product.brand \
        ro.product.vendor.brand ; do
        $SETPROP "$p" "$2"
    done

    set_device_codename "$3"
}

case "$(getprop ro.boot.hwc)" in
    INDIA) set_identity "Mi 11X"    Xiaomi aliothin ;;
    CN)    set_identity "Redmi K40" Xiaomi alioth ;;
    *)     set_identity "POCO F3"   POCO   alioth ;;
esac

exit 0
