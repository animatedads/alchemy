#!/usr/bin/env bash
# Generated from Plan42 by plan42c.py (Bash backend, dev10)
set -uo pipefail

# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
# H4sIAAAAAAAC/61Y3Y6bPBB9Fcs3vUGRtt9eRepFpX2AqvruqhVyYEjcBRvZZuk24t07NjgYwl82
# kaIANp45c3w8HnOmKehE8dJwKeie/siZeP5KnnbPe8KFNkwkQAxoE5H0Q7CCJ4QZo/ihwsaIJDnT
# msiMMPLO8gqwheU5MZKYE5CSKRCmfemLJgWYk0wjUomSJW9cHCOSSRUDS05EvoMiGvCf5WhKcXbI
# QdOIFjKtckBk70/PsTz8hsTYZiERN93/OtPWant/kOmHu5EljkCv/CjwZcPUEQy2aMizHUYB2Ojw
# 0v2Zuuc97ZrdSARAm+Y18n1xzAU3cez7W5/4hBGywvp2pmk34LWJAizwp1TWjxuZc2ND7P3T3W5H
# m86uAlMpQQPPugT2tuZ22l8OmQmv3mLAQR9sd59IkTCDPYofT2YBNdHsQxMkaXYgcm4RToRy+D2C
# M4Wki7WZp6YV7gHW2enHfBe8cHG0oK0w2wGoU4fWMjmpKM9qF9a8bOZVo6sSVGwXyCVKZ9X6XBIs
# LrfkTU9I9tLxCNFG3txN6q2lzO6Xbz/gRR6nZyecvH6+fNsQsxeIt5QC2lKDRX+Zxpm4fsKffl6u
# ur9axC2+AWQBtVXsBUGZMy7uQPH/CbMkDZ0NBXzxN1Ln9CIZrLt0adF1j7IyZWXo5xwMYt/mZKvo
# UnkkXBMm8OfoGNuyhEmRWhPXxK3TwHXs976+LbsJYgvMoSQIdwvCTkfbSBxBhFxDfDs2Ic08vs+E
# LQXYasDUst31cY9ej/xXF7pfy58l4TOAT0yTLu8tAG2BzBoJDKyLCz3GtoS6B3GNaeEewP342/De
# JDMh53GGgXszK5hd9zbIuHcOKZ5IZClkrMrNIn7hHD6QyyVgj9SY9n6CvWba7n/N9RQEdcW6q8tp
# 4J6Ebj5KsPnoZTlT+kp2BHcSlzUZB7UJ12Fxel1ttNXTjRL3uG0efXlcFvVmv6/ubg9nZFhf3E3K
# fAQhL+6+PRVeil+3L2RcaXuo0OACfg3kjG6LpdrpaaV667rQ/GAFjA5LHsC17NN0gr0O54i98aq4
# L9x5V9EC7PmI24oOrythH7bFiSf6wh0EETBu3Ma+fmYNOR+aTRnCw+GBOz6CUgd99XYUHFHUzZQY
# sbwIq/E1bSFX8+pCokZs98VyqSADpSDd2Z4diKrAweZygOQINq50n0v99xFnXjmRWDLqmUOaJ0+E
# 3zUeQ55ovj2GvMWFGc3vU0NOow2z1O7f83mqlptn6i8vb5kj0c1Rb68ISliF5HEB4UHYvYqH5QS7
# 8dsbbf4B5PW4QJgTAAA=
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

p42_unresolved 'class: no Bash form'
p42_unresolved 'class: no Bash form'
main() {
    local d plain
    __p42_ret=None
    p42_unresolved 'new: no Bash form'
    d=''
    p42_unresolved 'new: no Bash form'
    plain=''
    p42_unresolved 'method: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'method: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'is_instance: no Bash form'
    if p42_truthy ''; then
        printf '%s\n' 'dog is an animal'
    fi
    p42_unresolved 'is_instance: no Bash form'
    if p42_truthy ''; then
        printf '%s\n' 'animal is a dog'
    else
        printf '%s\n' 'animal is not a dog'
    fi
    p42_unresolved 'is_instance: no Bash form'
    if p42_truthy ''; then
        printf '%s\n' 'one of two classes'
    fi
    p42_unresolved 'has_attr: no Bash form'
    if p42_truthy ''; then
        printf '%s\n' 'has tricks'
    fi
    p42_unresolved 'has_attr: no Bash form'
    if p42_truthy ''; then
        printf '%s\n' 'has wings'
    else
        printf '%s\n' 'no wings'
    fi
    p42_unresolved 'get_attr: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'get_attr: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'set_attr: no Bash form'
    p42_unresolved 'attribute: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'type_of: no Bash form'
    if [[ '' == "${Dog}" ]]; then
        printf '%s\n' 'type is Dog'
    else
        printf '%s\n' 'type is not Dog'
    fi
    p42_unresolved 'type_of: no Bash form'
    if [[ '' == "${Animal}" ]]; then
        printf '%s\n' 'type is Animal'
    else
        printf '%s\n' 'type is not Animal'
    fi
    p42_unresolved 'unpack: no Bash form'
    local __p42_t1="${first}"
    local __p42_t2="${second}"
    p42_add "${__p42_t1}" "${__p42_t2}"
    local __p42_t3="${__p42_ret}"
    printf '%s\n' "${__p42_t3}"
    p42_unresolved 'unpack: no Bash form'
    printf '%s\n' "${first}"' '"${second}"
    p42_unresolved 'for_each over a non-literal sequence: Bash backend has no list values'
    p42_unresolved 'for_each over a non-literal sequence: Bash backend has no list values'
    return 0
}

main "$@"
exit 0
