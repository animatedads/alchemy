#!/usr/bin/env bash
# Generated from Plan42 by plan42c.py (Bash backend, dev10)
set -uo pipefail

# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
# H4sIAAAAAAAC/71XS4/TMBD+K5FPIFWIXXaF6A2h5bQCxBWtVk48aQ2ObWxnH6ry3xk7SesmTtIu
# glMde17ffDNjd0cY2MJw7biSZE2+CSqvLrOLN9fr7OPt7ddPmSozA4UyzGZUMv8p6yoHY1cZzQSX
# v4Dhj3VZXnPhgswjFX7XbY2qN9tMKy5dUPj8/eYme0WFVcEOF6/JilSK1QLQ98PF9X0FlTLPuCsV
# BkbWP3ak5CBYu5S0CoJU1IAy7ln7T7ROmtX+VMKTOxxqZ0hzt+oPv6BZPFQa19aZumhVc8WeYw+y
# l2FQCGq8Sut0vSOFqtEhLoKA4AiNioPARdOpUiFUcQgkeG68s/bUWr7xbhw1Gwj2BuhU/nPvhYGB
# Evc8mvU4ygdqvOnOsnOG57VDb1HUQ+OR2mJEXUb/SUBboGwUDzzpabPd2oCrjYy51bXd9pJYeY5L
# j1RTQytfPr2rNoK7FO1xMAnmwz5WbRvkXjmdvWN3qI37dspZC2xHBJRx4nkKeFX7ajN8s52rwreN
# z0w4LLASvUaXki5R4bw0qjqhlEtl7g2Vm9B0alrhKhBsQuRRRzrlgtRsXkfG3jaRCT2jPldJSyT1
# oe2NDRg4Cj1mgTIWs3B27+qlVplpzKA8hH9yky57xsIolGSJdOhUKiT8HhVk1yXtx+OWCyBxY7e9
# gL8Lqc5flNtEJYxBHkq7ouG+gEoL6rz+jjbZLm/2ALFxdH10xxQghH35HXE1cUeEm2xuIKdAq7K0
# MOPssneG8ved8DBjR3jalDWLDfq+maR0hpyEq47n/wnu7+gX1Lq5ebYQ9LuXMnJeYSSC7fO9wOyH
# I2YHM2BkLwLDeFkmxmKS82Fuh5exgdkknzv2ThsKnYnSAJxi4eTLP4GpNTE9a8fvg7PH7TSWFCNJ
# +Yk3T18b6fpBnAKoBTbqofPhLqHlZfwGrCiXM2/AOy9qNRR4jP9xSPMHNT09JwANAAA=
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
push() {
    local head="${1-}"
    local value="${2-}"
    local n
    __p42_ret=None
    p42_unresolved 'alloc: no Bash form'
    n=''
    p42_unresolved 'assign to an index or attribute: Bash backend carries scalars only'
    p42_unresolved 'assign to an index or attribute: Bash backend carries scalars only'
    __p42_ret="${n}"
    return 0
    return 0
}

main() {
    local head i total p cells last rest
    __p42_ret=None
    head=None
    local __p42_t1="$((1))"
    local __p42_t2="$((4))"
    for (( i=${__p42_t1}; i<${__p42_t2}; i+=1 )); do
        push "${head}" "$(((${i} * 10)))"
        local __p42_t3="${__p42_ret}"
        head="${__p42_t3}"
    done
    total=0
    p="${head}"
    while [[ "${p}" != None ]]; do
        local __p42_t4="${total}"
        p42_unresolved 'attribute: no Bash form'
        local __p42_t5=''
        p42_add "${__p42_t4}" "${__p42_t5}"
        local __p42_t6="${__p42_ret}"
        total="${__p42_t6}"
        p42_unresolved 'attribute: no Bash form'
        p=''
    done
    p42_unresolved 'attribute: no Bash form'
    printf '%s\n' "${total}"' '''
    p42_unresolved 'alloc: no Bash form'
    cells=''
    p42_unresolved 'assign to an index or attribute: Bash backend carries scalars only'
    p42_unresolved 'deref: no Bash form'
    p42_unresolved 'deref: no Bash form'
    printf '%s\n' ''' '''
    p42_unresolved 'ptr_offset: no Bash form'
    last=''
    p42_unresolved 'assign to an index or attribute: Bash backend carries scalars only'
    p42_unresolved 'ptr_diff: no Bash form'
    printf '%s\n' ''
    while [[ "${head}" != None ]]; do
        p42_unresolved 'attribute: no Bash form'
        rest=''
        p42_unresolved 'free: no Bash form'
        head="${rest}"
    done
    p42_unresolved 'free: no Bash form'
    p42_unresolved 'free: no Bash form'
    if [[ "${head}" == None ]]; then
        printf '%s\n' 'released'
    fi
    return 0
}

main "$@"
exit 0
