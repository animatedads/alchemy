#!/usr/bin/env bash
# Generated from Plan42 by plan42c.py (Bash backend, dev10)
set -uo pipefail

# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
# H4sIAAAAAAAC/61UTY8aMQz9K24uCxJFWqmrqkg97aGXSu0dUBUSw0w3k6SJBxah+e91wgDTMrPb
# RT3l69l+frF9EBqjCqWn0lkx49P2EwTcBIyRb2D0aGStEUbffB3hYfowHs9g5ZxBacGUhEGaCKMv
# H0AFGQsoLVCBvLz3wSl2At/3VLCjDVrGkgvjCdtZBLQ6Mi6W7D1SKO0mTgCrFWqNGn7VjpAvdKmI
# URqfk1kkqBIkxKL0E5CgpDFgMRKbcGgJaxcqSSDDpq7Q0lRMROV0bZBze3Q2P1uFX1vm/GwdKyBm
# 84NYOb3PG3z2QcwOwuCa0mpllewT2nnebGUQTbtXzipJ/BLKTTGMPsEDUh2saJaTE452pcITNria
# WBw+ehlklXixo2Uz6bBr7fZ4jqBRGRmSFe19eksfxKetNDUmShnV/tYQikKNTQrU+rfuv7pfs9pH
# /1cy95tzTVysRWIH7uksO+vka8o68g/oju4dXbr/VK7FzcEz91ei53vrqKvLlZJ/lELL6C1EcuM4
# iwubd7RzV5Te6DHKPSxE7ja9ECCthrvIvWjwrs91m5EeLI3Ur6+Xxt+op6RN6kVeP7JC3Sxy8/9r
# OscvWv3sqK97qyE77Unwpvo4zqSXqkM5Y1AdZ+yQzzTeLk7nQhpfSL5YIck0AgQbVJ3Edi4M5Ja2
# yCX746ZsuIhhOKO+0uVpG9NKl8N8mObJSZrdaW62I+80Cc/9cRzliSVW3kg6Qz4fqHnXx62NWEmW
# 4IWBmhktk0H0qBh0P70XzW+khtpTCgcAAA==
# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END

# Plan42 Bash runtime (dev10).  Results travel in __p42_ret; no subshells.
__p42_ret=None
p42_unresolved() {
    printf 'Plan42 unresolved Bash implementation: %s\n' "$1"
    exit 99
}
p42_raise() {
    printf 'Plan42 raised %s: %s\n' "$1" "${2-}" >&2
    exit 98
}
p42_int() {
    if [[ "$1" =~ ^[+-]?[0-9]+$ ]]; then __p42_ret=$(( 10#${1#[+-]} )); [[ "$1" == -* ]] && __p42_ret=$(( -__p42_ret )); return 0; fi
    p42_raise ValueError "invalid literal for int(): '$1'"
}
p42_add() {
    local int='^[+-]?[0-9]+$' num='^[+-]?[0-9]*\.[0-9]+$'
    if [[ "$1" =~ $int && "$2" =~ $int ]]; then __p42_ret=$(( 10#${1#[+-]} * ${1%%[0-9]*}1 + 10#${2#[+-]} * ${2%%[0-9]*}1 )); return 0; fi
    if [[ "$1" =~ $num || "$2" =~ $num ]]; then p42_unresolved 'float arithmetic: Bash arithmetic is integer only'; fi
    if [[ "$1" =~ $int || "$2" =~ $int ]]; then p42_raise TypeError "can only concatenate str (not \"int\") to str"; fi
    __p42_ret="$1$2"
}
p42_truthy() {
    case "$1" in ""|0|False|None|0.0) return 1 ;; esac
    return 0
}
p42_in_words() {
    local needle="$1"; shift
    local w
    for w in "$@"; do [[ "$w" == "$needle" ]] && return 0; done
    return 1
}
p42_floordiv() {
    (( $2 != 0 )) || p42_raise ZeroDivisionError "integer division or modulo by zero"
    local q=$(( $1 / $2 ))
    if (( ($1 % $2 != 0) && (($1 < 0) != ($2 < 0)) )); then q=$(( q - 1 )); fi
    __p42_ret=$q
}
p42_mod() {
    (( $2 != 0 )) || p42_raise ZeroDivisionError "integer division or modulo by zero"
    local r=$(( $1 % $2 ))
    if (( r != 0 && ((r < 0) != ($2 < 0)) )); then r=$(( r + $2 )); fi
    __p42_ret=$r
}
p42_str_index() {
    local s="$1" i="$2" n=${#1}
    p42_int "$i"; i=$__p42_ret
    (( i < 0 )) && i=$(( n + i ))
    (( i >= 0 && i < n )) || p42_raise IndexError "string index out of range"
    __p42_ret="${s:i:1}"
}
p42_str_slice() {
    local s="$1" lo="${2-}" hi="${3-}" n=${#1}
    [[ -z "$lo" || "$lo" == None ]] && lo=0
    [[ -z "$hi" || "$hi" == None ]] && hi=$n
    (( lo < 0 )) && lo=$(( n + lo )); (( lo < 0 )) && lo=0
    (( hi < 0 )) && hi=$(( n + hi )); (( hi > n )) && hi=$n
    if (( hi <= lo )); then __p42_ret=""; else __p42_ret="${s:lo:hi-lo}"; fi
}

twice() {
    local s="${1-}"
    __p42_ret=None
    __p42_ret="${s}""${s}"
    return 0
    return 0
}

main() {
    local word="${1-}"
    local yes no d
    __p42_ret=None
    yes=True
    no=False
    if p42_truthy "${yes}"; then
        printf '%s\n' 'true ok'
    fi
    if ! p42_truthy "${no}"; then
        printf '%s\n' 'false ok'
    fi
    printf '%s\n' 'line one
line two'
    printf '%s\n' 'say "quoted" and '"'"'single'"'"''
    p42_unresolved 'list or dict value: Bash backend carries scalars only'
    d=''
    local __p42_t1="${d}"
    local __p42_t2='k'
    p42_str_index "${__p42_t1}" "${__p42_t2}"
    local __p42_t3="${__p42_ret}"
    printf '%s\n' "${__p42_t3}"
    local __p42_t4="${word}"
    if p42_in_words "${__p42_t4}" 'alpha' 'beta'; then
        printf '%s\n' 'member'
    else
        printf '%s\n' 'not member'
    fi
    twice "${word}"
    local __p42_t5="${__p42_ret}"
    printf '%s\n' 'twice='"${__p42_t5}"'!'
    return 0
}

main "$@"
exit 0
