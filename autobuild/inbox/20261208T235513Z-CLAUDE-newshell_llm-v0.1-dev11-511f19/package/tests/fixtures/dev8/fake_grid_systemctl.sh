#!/bin/sh
# fake systemctl for test_dev8: a grid MU with two MIs, MN2 stopped
case "$1" in
  list-units) printf '%s\n' 'rexxos-mu-l2.service loaded active exited RexxOS MU layer 2' \
                            'rexxos-mu-queue.service loaded active running RexxOS MU queue' \
                            'rexxos-mi@MN2-ED209T.service loaded inactive dead RexxOS MI MN2-ED209T' ;;
  is-active) case "$2" in rexxos-mi@MN2-ED209T.service) echo inactive; exit 3 ;; *) echo active ;; esac ;;
  start|stop) echo "$*" >> "$FAKE_UNIT_LOG" ;;
  show) [ "$5" = rexxos-mi@MN1-ED209T.service ] && [ -n "${FAKE_INVOCATION:-}" ] && echo "$FAKE_INVOCATION" ;;   # dev9: InvocationID
  *) exit 2 ;;
esac
exit 0
