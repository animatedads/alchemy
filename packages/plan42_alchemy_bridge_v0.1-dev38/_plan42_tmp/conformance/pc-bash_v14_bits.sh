#!/usr/bin/env bash
# Generated from Plan42 by plan42c.py (Bash backend, dev10)
set -uo pipefail

# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
# H4sIAAAAAAAC/71XwY7iMAz9lSinXams2k4pQ6/7A3MfIRQaA5FC0klSYIX67+t0obAMTAuFORHq
# 2O/Zr07cHeVgcyMKJ7SiGX2TTCUxiX4lGZkJtxEWiC7AMKeNJT9KNdOl4sAJU5zMxRZXG8Hd8mdA
# NoYVAflNnClVzpxQC8LFWlgMXO82sGICfU1AYMtyRzZLLYGocjUDY2lAV5qXEpDEOkqmCO6fKY38
# aPa+ozPN/9QL2BaGZjsqYe78ry7QRQqHJCV6rJksMUgUV8E/E0aaIj6ajFgsv3IJq4OPLl1ROloF
# 98Fp851o2/5wTSyl3dHnWqxhD+YHT7uU7aSTHjUaRKMjVocCxT2g0pvftXg4vEEPKxYKOM3mTFpo
# lSfEwHVT0uz17pziMLxJKi/sGc3eHKIeHPAU6kahG5UkHifjdBSPh4dQjHc5UhqR/elIr5XoJe5N
# 8FipcvYwXlHagde11g2P6p2B/KfNlxgtfdd0eH3nTPG6eW6fn+HhhfVUvHvSGzwOr1N6g4fUcy61
# Nt8n37OF631a3DERvCTDdPQ6blIsuxyYvkcvYCq2gloVtvBDWG3mkEtmoH06iPzNtjcy63sebY6Z
# BbiTmE2QQ16XMNfM0Otz1SMnjbSqqtNqt7E5KdanwfQygk+ApMSC+xRkEtBc49RwktMtVek0cKRJ
# I7SCj/b99XsBeBlMb8svl3ChTJP9fzGv1/us/PfAISmDW4Xyr1fBDFv5mX/it9oCcjTjBwmt/gKU
# iCwjrQwAAA==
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
    local flags
    __p42_ret=None
    p42_unresolved 'bit_and: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'bit_or: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'bit_xor: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'bit_not: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'shl: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'shr: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'bit_and: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'bit_not: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'shl: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'shl: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'wrap: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'wrap: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'wrap: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'trunc_div: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'trunc_mod: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'trunc_div: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'trunc_mod: no Bash form'
    printf '%s\n' ''
    printf '%s\n' "$(((((-7) - (((-7) % (2) + (2)) % (2))) / (2))))"
    printf '%s\n' "$(((((-7) % (2) + (2)) % (2))))"
    printf '%s\n' "$(((4294967295 + 1)))"
    printf '%s\n' "$(((123456789 * 1000)))"
    flags=15
    p42_unresolved 'bit_or: no Bash form'
    flags=''
    printf '%s\n' "${flags}"
    p42_unresolved 'bit_and: no Bash form'
    if [[ '' != 0 ]]; then
        printf '%s\n' 'bit 6 set'
    else
        printf '%s\n' 'bit 6 clear'
    fi
    return 0
}

main "$@"
exit 0
