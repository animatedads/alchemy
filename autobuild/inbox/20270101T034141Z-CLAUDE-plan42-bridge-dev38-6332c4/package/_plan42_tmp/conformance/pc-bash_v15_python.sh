#!/usr/bin/env bash
# Generated from Plan42 by plan42c.py (Bash backend, dev10)
set -uo pipefail

# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
# H4sIAAAAAAAC/7VWyW7bMBD9FYLHVCniLC3iW9D6EDSHIG5zKQJhLI1j1jQpkFQSIdC/l6SWSIoo
# G11OojjbmzczJF9pijpRLDNMCjqntxzE+SmZfbyISFaYjRRnRApezMny9m5x9ZUwQUA95jsURhMQ
# KUmZzjgU2uqDgh0aVJqYDRhiYIt2hUShNkSu/bo1jsjy5vrLIl5+X9xG5O7qermI769ufizIMzMb
# AiSBXCON6E6mOUeL7Wl2EVeY7K6QFjid/3ylK5kWfiFsdKtmrFRmdpFiwkE5F0/AcytqVdZM6Vbt
# CRQty6jjyG+D1uzRRTIWMpraceuJ49p0PPa91WtIU7ut2OOmq/rSD1w+RJSJjtyxNeZtLVWMkGw8
# CuUdOdT4kql9QBSaXAnqQjVq0gBvVJXMDROOKF/CeMtEqp1PD8W7shw4b17uaG8p9CoPPfoaRA1F
# A6r8ZwRkIkUCZoQwjdmgViGDJvKAE+m7W48F5SjeAIDPyEgX03QCvaePwwqD9KW4hpwbz6DDPq87
# ijM7G571uovosY8xIL1BO6fbZ0d7VDmxf24Q+1WouWwYqgz71Wi6Tk+MhQW202+t/w7ozHkcF52G
# RWdh0XlYdBEWfXIVqEW2VGW3/S1Tutd97/Lull1nCiGlrb8EuIvTVLKZj0bdbme5oaPxAoydnHS1
# /4rgftKDDCbY/2/JUfDM+fbU3Sar+rBtq4D1h6pytc3RUdfE3gyK1Qf7FosJL1uXwJ5Qs7IlIWWJ
# 65ggJ9VET3Cyr4S9esvVr/09yFmC9XkTLv7B9b4c75ORTA4GF2vjC+o/B2AcibVWchc2PXeW/xbN
# sR2lSUpn5X5qQm2/SuzZ/oeoRqK2Z3T11Dlg8LYTR9Y3LBZKSc/aoYO8mmypz+Fg906jDVddg8A0
# xpWpM7R3c7IZvtHaaRIpvkwVadgYPpPh5ug7Aow9Qla5wXanCjYsgIVoimyQTPO2wjeijSq6V/8O
# mAjc/C7XB6eqM0ys2L6iafkbZUCll2ILAAA=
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

total() {
    p42_unresolved 'variadic parameter: rest'
    local first="${1-}"
    local rest="${2-}"
    local t x
    __p42_ret=None
    t="${first}"
    p42_unresolved 'for_each over a non-literal sequence: Bash backend has no list values'
    __p42_ret="${t}"
    return 0
    return 0
}

label() {
    p42_unresolved 'variadic parameter: options'
    local name="${1-}"
    local sep
    if (( $# >= 2 )); then sep="${2}"; else
        sep='-'
    fi
    local options="${3-}"
    __p42_ret=None
    local __p42_t1="${options}"
    __p42_ret="${name}""${sep}""${#__p42_t1}"
    return 0
    return 0
}

main() {
    local xs
    __p42_ret=None
    p42_unresolved 'list: no Bash form'
    xs=''
    p42_unresolved 'spread: no Bash form'
    total ''
    local __p42_t2="${__p42_ret}"
    printf '%s\n' "${__p42_t2}"
    p42_unresolved 'spread: no Bash form'
    total 100 '' 3
    local __p42_t3="${__p42_ret}"
    printf '%s\n' "${__p42_t3}"
    p42_unresolved 'keyword arguments: Bash has none'
    local __p42_t4="${__p42_ret}"
    printf '%s\n' "${__p42_t4}"
    p42_unresolved 'list: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'slice_step: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'slice_step: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'slice_step: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'try/except: Bash has no exception model'
    return 0
}

main "$@"
exit 0
