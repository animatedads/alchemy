#!/usr/bin/env bash
printf '%s\n' "$*" >> "${HERCULES_TEST_SYSTEMCTL_LOG:-/tmp/fake-systemctl.log}"
verb=${1:-}
case "$verb" in
  is-active) exit 0 ;;
  start|stop|restart) exit 0 ;;
  *) exit 64 ;;
esac
