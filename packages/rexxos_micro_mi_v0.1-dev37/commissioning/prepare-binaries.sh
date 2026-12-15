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
restore 'commissioning/dev36-compiler-archives.o' '639976290805425ef4ded6ed0057cfdf8590c3c7047754eda30d506ed730d4f9' 644
restore 'commissioning/emulator/native-emulator.elf' '5af807d28f7185252ead8f91dbcb4bab0e368e5dcf76a2b78451f6a2d7191175' 755
restore 'commissioning/witnesses/native-core.elf' '4e82c8bee134b7a91fae8fd4c67cfd246ee3f6b4e6868f976f5afb80583f82b8' 755
restore 'commissioning/witnesses/native-json.elf' '08f6f97d321a785732e635257d555f7f4cf428c18bcbabe57aafbb32ece45ce3' 755
restore 'commissioning/witnesses/native-personality.elf' 'db47d12f9098fd63e79dc16a998b84f7c35d285b5da8864211f1c308bd22ed15' 755
restore 'evidence/dev14/rexx-r13938.img' '89bcb3cd288b53122d8a9c166b9cedeae3eca4153a41b4892f194d1a49a2997a' 644
restore 'evidence/native-compile.log' '4073aa64d870cf5931d3f02f890e15f3748f09f03036c31e2f5a252d044d71ae' 644
restore 'vendor/utf8proc/utf8proc_data.c' '950e549dbfc853c4304425f3af1875e72fa9fc9697c273c763400c2da4e380a7' 644
