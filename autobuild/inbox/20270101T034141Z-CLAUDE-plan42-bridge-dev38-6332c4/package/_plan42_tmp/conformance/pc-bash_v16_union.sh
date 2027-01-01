#!/usr/bin/env bash
# Generated from Plan42 by plan42c.py (Bash backend, dev10)
set -uo pipefail

# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
# H4sIAAAAAAAC/8VWy3LbIBT9FYa13KnTNm2977aTVbvodDJIunLIIGAAyQ+N/r0XISvY8ttNsjLc
# A/ec+0JuaA42M1w7riSd0QfB5Oc7Mv1wPyOMVBKtZDIhazBqUnAhIEej44JYpwxunEqIkkAEr4GU
# UKZgEpIpzRFbcPdEuLPbYMGNdf2OWHAkXZGfP34nSKcVlw6tAaQJLVVeCUBZ9fT+sRODRqlQMp39
# aWjBQeRhKVnpzzHE3Ur7JbqibTIg6Q7yN9kgD4x7LqVxbZ2psnBv7FyHg72X7lpEoF0E+k2EyYPk
# v5ioYIc9oSHUGW7Be0lVvoqF1JsLOWSCGX+/7vzMGsrM3ItGBoSs3aWQsKCt9wlLbfz5SKFKnyPL
# QFIzH0tYM+cMTysHg0VVTlchY+GEtXzexYtKwN1IMYTVQYJjdzDxEu6Xdwql74Sro+mLdCisu0HC
# CPrURpWNO3dUWAFFLJmN9F4ZxAFLWXmVhs+fYtb0tVj31Kz3tTgyHDudspcWH69VyOSJJnjFjJ5o
# ++nHrUqHbsLfy8UtrhCXvkUONqZCmZL5J9FBqQVz3lvDWtKkLT3cA9XpB/LkEH49PITfjg7hpU/v
# mTNSXTuZ4/Qsj6Rnf8TfzxmI8AW8VPU2M8tz86iKyD2qPUreB2LAX/ISbhN0xvRN91Vxuc/vOPXr
# ///pPrN/1rf2z8uflpJxufFmEObSi9TMsLILwB+1GjKE8Y8kbf8B3JGGfWUKAAA=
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

p42_unresolved 'struct: no Bash form'
p42_unresolved 'struct: no Bash form'
main() {
    local v w u x z
    __p42_ret=None
    p42_unresolved 'new: no Bash form'
    v=''
    p42_unresolved 'attribute: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'assign to an index or attribute: Bash backend carries scalars only'
    p42_unresolved 'attribute: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'assign to an index or attribute: Bash backend carries scalars only'
    p42_unresolved 'attribute: no Bash form'
    local __p42_t1=''
    p42_int "${__p42_t1}"
    local __p42_t2="${__p42_ret}"
    p42_unresolved 'attribute: no Bash form'
    local __p42_t3=''
    p42_int "${__p42_t3}"
    local __p42_t4="${__p42_ret}"
    printf '%s\n' "$(((${__p42_t2} * ${__p42_t4})))"
    p42_unresolved 'copy: no Bash form'
    w=''
    p42_unresolved 'assign to an index or attribute: Bash backend carries scalars only'
    p42_unresolved 'attribute: no Bash form'
    p42_unresolved 'attribute: no Bash form'
    printf '%s\n' ''' '''
    p42_unresolved 'new: no Bash form'
    u=''
    p42_unresolved 'attribute: no Bash form'
    printf '%s\n' ''
    x=9
    p42_unresolved 'assign to an index or attribute: Bash backend carries scalars only'
    p42_unresolved 'assign to an index or attribute: Bash backend carries scalars only'
    printf '%s\n' "${x}"
    p42_unresolved 'new: no Bash form'
    z=''
    p42_unresolved 'attribute: no Bash form'
    printf '%s\n' ''
    return 0
}

main "$@"
exit 0
