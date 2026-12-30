#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
tmp=
trap '[ -z "$tmp" ] || rm -f "$tmp"' EXIT HUP INT TERM
restore() {
    path=$1; digest=$2; mode=$3
    tmp="$path.restore.$$"
    gzip -dc "$path.gz" > "$tmp"
    printf "%s  %s\n" "$digest" "$tmp" | sha256sum -c -
    chmod "$mode" "$tmp"
    mv -f "$tmp" "$path"
    tmp=
}
restore 'commissioning/dev38-compiler-archives.o' '94f3be157ef56e92760482ca41dc02b370bd3e925b270160f7827b1c66ac770b' 644
restore 'commissioning/emulator/native-emulator.elf' '889275288f41eb59e8354f16593015174927148ebe0a3278a4f5d6c7cbb97d32' 755
restore 'commissioning/witnesses/native-core.elf' '4e82c8bee134b7a91fae8fd4c67cfd246ee3f6b4e6868f976f5afb80583f82b8' 755
restore 'commissioning/witnesses/native-json.elf' '08f6f97d321a785732e635257d555f7f4cf428c18bcbabe57aafbb32ece45ce3' 755
restore 'commissioning/witnesses/native-personality.elf' 'db47d12f9098fd63e79dc16a998b84f7c35d285b5da8864211f1c308bd22ed15' 755
restore 'evidence/dev14/rexx-r13938.img' '89bcb3cd288b53122d8a9c166b9cedeae3eca4153a41b4892f194d1a49a2997a' 644
restore 'evidence/native-compile.log' '4073aa64d870cf5931d3f02f890e15f3748f09f03036c31e2f5a252d044d71ae' 644
restore 'vendor/utf8proc/utf8proc_data.c' '950e549dbfc853c4304425f3af1875e72fa9fc9697c273c763400c2da4e380a7' 644
