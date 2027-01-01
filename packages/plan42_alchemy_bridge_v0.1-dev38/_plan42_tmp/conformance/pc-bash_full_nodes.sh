#!/usr/bin/env bash
# Generated from Plan42 by plan42c.py (Bash backend, dev10)
set -uo pipefail

# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
# H4sIAAAAAAAC/6VWwY4aMQz9FZQzqkrb00p73K564YDa0wohz8Qw6WaSaZKhIDT/3jgkMLAzbNge
# 0ODE9rOfHScHVmveSmQP7Hsr5VxztAvcCAVsyhRJ7OHlwBTUpPK8eHr6+WP+7Pd04+VSK+u84PYN
# bVtnvLAF2XrpcFSRwqEBOaLEKpRSs66bHlih+T6A4a4xZC9x7egbwXcJdQuGdfF/3ZJrIzaVG4cU
# yp0hv3TJ1qBrjWLdcpoguG4Lz0Xa160TisQGDNQr8mYJZRd9dnGHOPKL3s/R5aqHe5FZhFEJgWMp
# weBIpHnpzAJ5I5xdF6xPnS9eCa7PXjLOKdzkhp+UJn36wCfmPbFNe8VNyiAHXOqNKCeNQYtmi5xd
# +/WV8FHxfk5gNnawBiGyZcoFZOinWPlTRyQA/HNnt30L7YbS4uo/Mi2MfkU1lGaQxZrdPEA5QOLx
# RkGTw8idGGwnOI4CHV13A9Guja4zifuczNfarAyoDbWSddhk2s+6YyxZyl+7aciFUrtg8vQnEePb
# whsMNVjixmE9RE9O51xWpDhTGAv8obr6eB7fP6tvwh6onlDjoFLYHp8vjK6Pwv9KtuwXEqGs2Ilr
# wqS80vQdHYtclBlz8Vqr0ZYOum7prP/VxpeLgWwqCJPoTKdQHHe5fAY/lFLxu0cfHyr50e/AzEvA
# qYVKLSWWTui7CSZyA42Z0UMvOBYHU3YnqUkB51nrdRWYPWlXqO5wol/Z0EUApraXZ+6eOVmDK6vh
# m6ABR7H6xcWv+cfvHI5raKW7iaD8E4oW7vF7DCq+ZiiLEOLIA6UGod59nkTdMIT7L5Sw/uaRstWC
# BwjbYOnl2acZ6/4BZN47mhcKAAA=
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

readonly GREETING='hello'
double() {
    local x="${1-}"
    __p42_ret=None
    [[ "${x}" =~ ^[+-]?[0-9]+$ ]] || p42_int "${x}"
    __p42_ret="$(((${x} * 2)))"
    return 0
    return 0
}

main() {
    local name="${1-}"
    local n i item d
    __p42_ret=None
    n=21
    printf '%s\n' "${GREETING}"' '"${name}"
    double "${n}"
    local __p42_t1="${__p42_ret}"
    if [[ "${__p42_t1}" == 42 ]]; then
        printf '%s\n' 'logic preserved'
    else
        printf '%s\n' 'logic broken'
    fi
    local __p42_t2="$((0))"
    local __p42_t3="$((3))"
    local __p42_t4="$((1))"
    (( ${__p42_t4} != 0 )) || p42_raise ValueError "range() arg 3 must not be zero"
    for (( i=${__p42_t2}; (${__p42_t4} > 0 && i<${__p42_t3}) || (${__p42_t4} < 0 && i>${__p42_t3}); i+=${__p42_t4} )); do
        printf '%s\n' 'i='"${i}"
    done
    for item in 'a' 'b' 'c'; do
        if [[ "${item}" == 'b' ]]; then
            continue
        fi
        printf '%s\n' 'item='"${item}"
    done
    p42_unresolved 'list or dict value: Bash backend carries scalars only'
    d=''
    local __p42_t5="${d}"
    local __p42_t6='word'
    p42_str_index "${__p42_t5}" "${__p42_t6}"
    local __p42_t7="${__p42_ret}"
    printf '%s\n' "${__p42_t7}"
    local __p42_t8=''
    local __p42_t9='a'
    if p42_in_words "${__p42_t9}" 'a' 'b'; then
        __p42_t8='in ok'
    else
        __p42_t8='in bad'
    fi
    printf '%s\n' "${__p42_t8}"
    case 'RUN' in
        'RUN')
            printf '%s\n' 'matched'
            ;;
        *)
            printf '%s\n' 'default'
            ;;
    esac
    __p42_ret=None
    return 0
    return 0
}

main "$@"
exit 0
