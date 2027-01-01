#!/usr/bin/env bash
# Generated from Plan42 by plan42c.py (Bash backend, dev10)
set -uo pipefail

# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
# H4sIAAAAAAAC/91XXWvbMBT9K0JPG5jQNF3L8jDIWAuFlpasXRklGMWWHa2yZGQ5HwT/90my5diO
# P7L2bS+tLd2rc+7Vvec6e+jjxBMkloQzOIWPFLGLczAeXTog3skVZxPAGd1NgY89LpDkIlELQPBU
# EoYTgJgPIqwM/QR8QiCRSBKvWAESvSkTxkGCafDZASjZMc+4zF5mt08O+H17fffDLJgn92b+cO+A
# m4f5/ezJ/TW7e752wMvsbv780wG3948P8ydjAjZErpQbQJSgBDow4n5KseK/Hl+6OW+1yrgKDk5f
# 95DiNaZwelaxDFLmSc6pdmcoKgzVaVP4hnFcrKq3jUBxArOFA3msXkkUcyHdQPAIZs7+cKAJjnBY
# szMmS+7vzOnlA97GAk4VnAgLXPtQgG7tMWskDtgeolRtFMnXQbCBzWJPYJmK3PZwj63AATsN2eRI
# bxd+hDEsrKs1c2CMBIo0gIpooXNhI29zM4jHjAtTuSEe7kNQ1Be1dFssigNZwdy24SHf1/GRcGVM
# zRolEguk414jmirXcTaU0IJlNS/eCVkpOqheJDmvJCGhvhOpbgorblD30mh9IFXGta7FVcmc6xJG
# pOva/RytxkMfqo88LYMlhaM0RikdTuP5cBpjwWMs5K6Sydx5IIR2+s0iXzdr3KMqz+r9Oy+Lg+HN
# YPvAXO4KMgeqkdK9HqY6ywfjCmZOo18ymg3Udgs7gqlfvhkPDWg0q/NWzqx9wIUrEAt1CJJ3O0wy
# x6BqEppzwSjk0nJSyaJI4GqtWvrtRyo1VeaNMKqyYf8rx6h2pRXUPBPlTrugUZLIOpCV9EbSilM8
# njLZ18kfEZ/3d01AkSntfPpUStDn6ZLiE6Sns8DKpumgM+4eDgV4qa0bRCT8F/YiZT3UB5q8S7s7
# 6WqNtuzUYpzmY7vRaa6rH3IVXf6pzTCvdaJIKcgylfiEs0ttyw8eCOUiO5aaGqOKpNTKLJeikwja
# tupp5QGWV90Jz5up1tiHhm6KdXjaBwnD25z5f+PfIZGk9lWUYOYf3X/Ye/sfpNiqoC2l3fy27TxW
# N3t21Pu1gBrf1j1F3UlE/R+eP5PR+GL85WtlEkZIurY7kxh7PbNrdB7omoZLbeNxttbBqP2Bkbci
# 8H143y4NnDcc1tX7AM4mevrWffU3AY5iiqS2eN2jbAFe90vz18sWbfdwpNTFpb61Xaf10x9lXJV2
# ZYI2B1QHa7T0DuVAsfkR1ETcICrSpLQK5fD4nZSJIAGsCTDpn1ULm2eoflXD7C88xkqpcg8AAA==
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

p42_unresolved 'import_from: no Bash form'
p42_unresolved 'import: no Bash form'
twice() {
    local fn="${1-}"
    __p42_ret=None
    inner() {
        p42_unresolved 'routine inner: decorators have no bash form'
        local x="${1-}"
        __p42_ret=None
        p42_unresolved 'call: unknown routine fn'
        local __p42_t1="${__p42_ret}"
        __p42_ret="${__p42_t1}"
        return 0
        return 0
    }
    __p42_ret="${inner}"
    return 0
    return 0
}

inc() {
    p42_unresolved 'routine inc: decorators have no bash form'
    local x="${1-}"
    __p42_ret=None
    local __p42_t2="${x}"
    local __p42_t3=1
    p42_add "${__p42_t2}" "${__p42_t3}"
    local __p42_t4="${__p42_ret}"
    __p42_ret="${__p42_t4}"
    return 0
    return 0
}

p42_unresolved 'class: no Bash form'
count() {
    local n="${1-}"
    local i got
    __p42_ret=None
    local __p42_t5="$((0))"
    local __p42_t6="$((3))"
    for (( i=${__p42_t5}; i<${__p42_t6}; i+=1 )); do
        p42_unresolved 'yield: no Bash form'
        : ''
    done
    p42_unresolved 'yield: no Bash form'
    got=''
    p42_unresolved 'yield_from: no Bash form'
    : ''
    return 0
}

double() {
    p42_unresolved 'routine double: async has no bash form'
    local x="${1-}"
    __p42_ret=None
    [[ "${x}" =~ ^[+-]?[0-9]+$ ]] || p42_int "${x}"
    __p42_ret="$(((${x} * 2)))"
    return 0
    return 0
}

run() {
    p42_unresolved 'routine run: async has no bash form'
    __p42_ret=None
    p42_unresolved 'await: no Bash form'
    __p42_ret=''
    return 0
    return 0
}

main() {
    local g
    __p42_ret=None
    inc 1
    local __p42_t7="${__p42_ret}"
    printf '%s\n' "${__p42_t7}"
    p42_unresolved 'attribute: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'attribute: no Bash form'
    printf '%s\n' ''
    count 7
    local __p42_t8="${__p42_ret}"
    g="${__p42_t8}"
    p42_unresolved 'list: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'method: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'format_value: no Bash form'
    p42_unresolved 'format_value: no Bash form'
    p42_unresolved 'format_value: no Bash form'
    printf '%s\n' '[''''] [''''] ['''']'
    p42_unresolved 'walrus: no Bash form'
    local __p42_t9=''
    p42_int "${__p42_t9}"
    local __p42_t10="${__p42_ret}"
    if (( ${__p42_t10} > 3 )); then
        printf '%s\n' "${k}"
    fi
    return 0
}

main "$@"
exit 0
