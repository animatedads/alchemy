#!/usr/bin/env bash
# Generated from Plan42 by plan42c.py (Bash backend, dev10)
set -uo pipefail

# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
# H4sIAAAAAAAC/6VVTY/aMBD9K5HPaFW6Pa3UQ0V76KFSJXpbITQ4k8TCX7Ud1FWU/96ZQCAs2TR0
# DxDseZ733syYNCLHKIPySTkrnsRPDfbTxyxCgdlqucx2IPdo8ywat0faNl7jg1gI4/JaIx1YE3K1
# rncR01c0jkLWUUrx9NwIC4Yh3399+7GmgPO0kM7GRIv04jmmVbc6gK5p2RwxWiUMoN9CPQvQvgLa
# 2GHiRwnGgNi07aIRO5e/dOT4xwfOCKGM/DyKOYvqHidNBwgXrpiCoEzHSOGCgU4uknNIDKhQa5c1
# nKAVPdDVyddJsIITgXS1TT1DjlJDwAuLsjNsX4E+TNtTA29q1BhnmzSmPjdqtiOIUZV26EFjkQYi
# rtC3Qvo0eU6BoMoqzazDsm3bzUIUwZnZlbuY3gawJfchJvSzGWnfzQQ/tovOLXfhqmHnH/01SMrS
# AfZCi3ykgsRj3h7RUwB//7t+jD8LFLvLFKii03gzS0w8V8fkRNFvGir6vp0r8q3sHVeerzt9JN3z
# QTsRZCXOFWeho7dkTl20K5XMfMCI4YD5mOA3GjVv1MuEd476IxcXdcTtOwwVoPS4m+EI/BeBspnb
# T9VJOq1RHl8tcxu90lDnXKkvQVYElqnr+KuZnP777r1Z8WrSIZh4fRvv8UvzLSvMs5PEEeMeEmXg
# F+kZ806uHAuodZoks7XWvNHnv6dGHU+X7nTKgLL9qUBsynISDwHMls8PXqZ9oi7IdT3ubzhb9CgJ
# sXxYivYvcJZDHWUIAAA=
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

p42_unresolved 'list or dict value: Bash backend carries scalars only'
readonly ITEMS=''
main() {
    local name="${1-}"
    local count i item
    __p42_ret=None
    printf '%s\n' 'hello '"${name}"
    count=0
    local __p42_t1="$((0))"
    local __p42_t2="$((3))"
    local __p42_t3="$((1))"
    (( ${__p42_t3} != 0 )) || p42_raise ValueError "range() arg 3 must not be zero"
    for (( i=${__p42_t1}; (${__p42_t3} > 0 && i<${__p42_t2}) || (${__p42_t3} < 0 && i>${__p42_t2}); i+=${__p42_t3} )); do
        printf '%s\n' 'i='"${i}"
        count="$(((${count} + 1)))"
    done
    for item in 'a' 'b' 'c'; do
        if [[ "${item}" == 'b' ]]; then
            continue
        fi
        printf '%s\n' 'item='"${item}"
    done
    if (( ${count} >= 3 )); then
        printf '%s\n' 'logic preserved'
    else
        printf '%s\n' 'logic failed'
    fi
    local __p42_t4="${name}"
    if p42_in_words "${__p42_t4}" 'Claude' 'Architect'; then
        printf '%s\n' 'in ok'
    fi
    case "${name}" in
        'Claude')
            printf '%s\n' 'matched Claude'
            ;;
        *)
            printf '%s\n' 'matched default'
            ;;
    esac
    return 0
}

main "$@"
exit 0
