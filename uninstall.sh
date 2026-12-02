#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Remove the 1st Player RT LCD service and installed files.
set -euo pipefail

if [[ ${EUID} -ne 0 ]]; then
    echo "Run as root: sudo ./uninstall.sh" >&2
    exit 1
fi

case "$(cat /proc/1/comm)" in
    runit|runit-init)
        SERVICE=1stplayer-rt-lcd
        SERVICE_DIR="${SVDIR:-/etc/sv}/${SERVICE}"
        if [[ -z ${RUNSVDIR:-} ]]; then
            for dir in /run/runit/runsvdir/current /var/service /etc/service; do
                if [[ -d ${dir} ]]; then
                    RUNSVDIR=${dir}
                    break
                fi
            done
        fi
        [[ -n ${RUNSVDIR:-} && -d ${RUNSVDIR} ]] || {
            echo "Set RUNSVDIR to the active runsvdir directory." >&2
            exit 1
        }
        entry="${RUNSVDIR}/${SERVICE}"
        if [[ -L ${entry} && $(realpath -m -- "${entry}") == $(realpath -m -- "${SERVICE_DIR}") ]]; then
            sv -w 15 stop "${entry}"
            rm -- "${entry}"
            sv -w 15 shutdown "${SERVICE_DIR}"
        elif [[ -e ${entry} || -L ${entry} ]]; then
            echo "Refusing to remove an unmanaged service at ${entry}." >&2
            exit 1
        fi
        rm -f -- "${SERVICE_DIR}/run" "${SERVICE_DIR}/finish" "${SERVICE_DIR}/log/run"
        ;;
    systemd)
        systemctl disable --now 1stplayer-rt-lcd.service 2>/dev/null || true
        rm -f /etc/systemd/system/1stplayer-rt-lcd.service
        systemctl daemon-reload
        ;;
    *)
        echo "Unknown init system." >&2
        exit 1
        ;;
esac
rm -f /etc/udev/rules.d/99-1stplayer-rt-lcd.rules
rm -f /etc/1stplayer-rt-lcd.conf
rm -f /dev/1stplayer-rt-lcd
rm -rf /opt/1stplayer-rt-lcd

udevadm control --reload-rules 2>/dev/null || true
udevadm trigger 2>/dev/null || true

echo "1st Player RT LCD service removed."
