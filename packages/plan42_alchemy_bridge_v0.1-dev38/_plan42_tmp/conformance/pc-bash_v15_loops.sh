#!/usr/bin/env bash
# Generated from Plan42 by plan42c.py (Bash backend, dev10)
set -uo pipefail

# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
# H4sIAAAAAAAC/81WTW/bMAz9K4JOGxAMTdZcsuNWYAWKdocVOwxFoESMo1SWPIlOVwT676Ncx/1y
# ZCddgJ7MiNSj+PgYacMl+LlTBSpr+IT/0MKcjtjw03jCri9/nl8wBI+ezWBhHTAVTSvv2YcTVgjv
# wbO7JRiGS2Bza6SKMEx5hq4ERiYYdPcfv7BvV9Nf388vzmo4sUBwhDZgwkj29YoyXV6fscwSINoK
# LgbyAc+tLDXQydbD8VRbW3haNJZOzSe/NzwepjKMyGPULXltQYaEuRYO6Oda6JJcm4d1rSiz0I/r
# JyEMnuBUQVSZygzFoHAZYI3bAGlYYPy+zLkWjofaFlLSslPZEnfnHoYQbgY8MtcXN0Poxo01PbhK
# g0rzWCH8LVwXuC2xKLEKr8PyI/GZJ/jMj8RnfjCfn7v5zPvxafbmc9iPUJMg1ByJ0FZcjd2w44ZP
# aad3S0UD3kKp6UepOlCi9Xa0WPmOoXKVaIp6U1NeJacWoTLkTvSrNSX86c44avqlFhX1O+rdcrmr
# 5mdcJ+puPW/Yt7I+SjxNK5EK89U3kWuWLHALT9dnLuKBEPJCC4zRGxHYZhYS2l69TdsewBxJ2jX0
# rk4/zZxo9HbXDqGPGvbo5ndSrfvvbbb6ctYirdULaYWEqleJOlf/+6+1D34fYT+OLL2w2mh7N9Q3
# F3Gvd83e47pKjOsrlR4yrdTE7RtAqAbOkVuZOG6FcCKPr9WbGOoLmJObHtg8/AM8z9sffQsAAA==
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

main() {
    local k m n i total j seen
    __p42_ret=None
    k=0
    until (( ${k} >= 0 )); do
        k="$(((${k} + 1)))"
    done
    printf '%s\n' "${k}"
    m=0
    until (( ${m} >= 3 )); do
        m="$(((${m} + 1)))"
    done
    printf '%s\n' "${m}"
    n=10
    p42_unresolved 'do_while: no Bash form'
    printf '%s\n' "${n}"
    i=0
    total=0
    p42_unresolved 'do_while: no Bash form'
    printf '%s\n' "${i}"' '"${total}"
    j=0
    seen=0
    p42_unresolved 'do_while: no Bash form'
    printf '%s\n' "${j}"' '"${seen}"
    return 0
}

main "$@"
exit 0
