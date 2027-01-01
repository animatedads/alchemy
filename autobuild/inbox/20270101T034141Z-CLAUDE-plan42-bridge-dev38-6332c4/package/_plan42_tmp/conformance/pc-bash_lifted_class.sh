#!/usr/bin/env bash
# Generated from Plan42 by plan42c.py (Bash backend, dev10)
set -uo pipefail

# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
# H4sIAAAAAAAC/81Y23KjOBD9FZVeJqliPWAb37byNK9btfM+lSJCCJuNLLG6JHG5/O/bQmCwYxJf
# Zqb2DYS6+5zT3bRgi6kUL0zpQopEG2I0XmxxsS55knJJn+E2DLA2ylJjFeGJkBmDxWgaYCu0LUup
# DMsS9lYqpp0Xb9F95tyyNRPGP3olShRiCTc/HncBBndUFaUBU7zAfxU5mPxBOdEaAbRcqjURlKG8
# eAMADN1l7GUeoG+c2Azu/i6tRvEgvr9fIGKMKlJrmA6cqQctVYAylhPLDSxnBTUIXBdL4QANcIDX
# MrOcQejvm2/SCsMULNYsf2xx69ThDXBqdSGAaVJaVUrtDc1KCuQxP9VOnpAXFtggIxFB3zkR46Hf
# VcVlYJX5IKnMNtWFkxE8cpIy7mCQtQugGc8HzZosYcVTgLuyip1AqohXcAsJ5YnMc80MXswCzESW
# dJeGE7/GgYaQeDEO8P4S0mGIWrpt2yb4Pm76Tw1lD6KRBoPdC+G23b4L9lwg+8occaFOo1/AJW65
# xKe47OOex8VD332YdZ9G9JQkhShMkvTl3e9zic85WdbFVMNqbBswfq9ThCiyTprydUQ8JLioNvIC
# Ko247NSQw92utnIRGoZNCr3xY6O0c5MxKhWBLqkRKQZd5npYWM7BAjJDXN9BMICBGqR3znOAKscB
# qvw+hPdOu0+SOL4oiaOdK6Sj7thiznJzupQyp5oqliv3PN04QL+i7kZHkGct5NntdXcRwW6nvdvu
# s3lda8WHFOctxXm3RdqY5/VJatflNT3i7M7oD5Cktzmik80BFrd0hMNVd0O6eYiu7YF+tacf9cBh
# qRyMCJAYwrfV0qcKfnBF1GfTW1qUaHdtZPWeVK2PG2puPD9UIRq2MkTD9w3yf2J/XvXrlXy9pvqd
# 3enqb0v5lip2/qsqvrJ+P8xcVIlTM2nPWF5IdxzyXOA81sDzdzX0flLPbPMqlTtDbXeOoi4yC0fU
# ulceP2cSXsZkeLoV4W3vj3E9JbYqgIqTwJN9p4Fgr51BRZtlYMtBB3zV+2R0xGLSycekM6KqcPu2
# +ilM2om0d/j+NV4Nwoqq6HKua7vpyMrNNfxd1g74Tzv8p6cg9nGOd78f/HHyOseLaPaxvs2L4jyI
# 0prSmutAHvdJZ2RF8wOQp4Xd7tqaz35GzUfhIaJh2OncsFvzWbfme9F9TmHaYfDjy/OXx0uPlqdY
# jI9YRB0W0cHhEsw4o/WHs+ME78MPJt3zPu2FyNjbwYGzj19Xg9vD3Vxz0yNtuu/m4ScjOLeiAo+e
# 1qQQfUNYATxwMGg/WN3u/XnaP+3O3oMBRfRGULzICdcsuHQGu0B358zf8DJlorhSRkurKPO+mj8+
# /vRS/9pBrysGP1hANV2knP2JPAzkfgYhoMRTQp/rTYr9awvFXBXkBWe1VPCTxOivuZIwE0T2tdwk
# 1M+HQbmpPkPF0pKl2+ldj9oqgHGvNgk8VhleACSQT6/IMJ7A5jwi4ZRNGGXjeDTOw5CNaUrHk2hE
# o3lOCWERpTROJ1nKZnQ4Ymk6GWbTOE7JaEhmqZNUlwwSg6NBiHf/AVUMQEz0EgAA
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
main() {
    local c d d__k__
    __p42_ret=None
    p42_unresolved 'new: no Bash form'
    c=''
    p42_unresolved 'method: no Bash form'
    : ''
    p42_unresolved 'method: no Bash form'
    : ''
    p42_unresolved 'method: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'list or dict value: Bash backend carries scalars only'
    d=''
    p42_unresolved 'assign to an index or attribute: Bash backend carries scalars only'
    local __p42_t1="${d}"
    local __p42_t2='k'
    p42_str_index "${__p42_t1}" "${__p42_t2}"
    local __p42_t3="${__p42_ret}"
    printf '%s\n' "${__p42_t3}"
    return 0
}

main "$@"
exit 0
