#!/usr/bin/env bash
set -u
DIR=$1
mkdir -p "$DIR"
count=0
end=$((SECONDS+10))
while (( SECONDS < end && count < 4 )); do
  shopt -s nullglob
  for req in "$DIR"/*.req; do
    base=${req%.req}
    cmd=$(head -n1 "$req")
    {
      echo 'RC=0'
      case "${cmd,,}" in
        devlist)
          echo '0:0009 3270 console'
          echo '0:0150 3390 CKD /srv/mvs/dasd/mvsres.150'
          echo '0:0151 3390 CKD /srv/mvs/dasd/work01.151'
          echo '0:0580 3420 TAPE /srv/mvs/tape/install.aws'
          ;;
        ipl*) echo 'IPL accepted' ;;
        devinit*) echo 'Device initialized' ;;
        qd*) echo 'DASD query' ;;
        *) echo 'OK' ;;
      esac
    } > "$base.rsp.tmp"
    mv "$base.rsp.tmp" "$base.rsp"
    rm -f "$req"
    count=$((count+1))
  done
  sleep 0.02
done
exit 0
