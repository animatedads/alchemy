#!/usr/bin/env bash
# Generated from Plan42 by plan42c.py (Bash backend, dev10)
set -uo pipefail

# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
# H4sIAAAAAAAC/5VRy2rDMBD8FaFendCWnnwrOQVy6rWYotjrZEFaqXqEBON/70p1Eoe2hJ6k3R3N
# zI4G2UFoPbqIlmQt32DnIQQuatEqrQUc3dQQSAE7ENiL1lKH+YUwKURBNgowGMVDgder181mKStp
# bJc03LCumHNN656nZFla1u+D3NruVC7WMdhDTJ4YcFA68etBauhjPkmZzHbkWUEelJfjdDdJc9vj
# bl+gpacxglf6SvU8jmNTnXk6m7ZsbyLwNkWkXDrllfmIJ5ftDSxXS6SYlcoke+ZmM1Yz5zmRuVXl
# d9+7TVp047mZipxwdj1JXyydl4LP+zu98FKVBB2g6OUP+BtcFBdIC+xr0SvUFym24FK8WsP8RXEP
# 9F9Wp0L4yTqL3Siku6HTb6GTLDzBQcvjp+WjHL8A+TAnAcACAAA=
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

double() {
    local x="${1-}"
    __p42_ret=None
    [[ "${x}" =~ ^[+-]?[0-9]+$ ]] || p42_int "${x}"
    __p42_ret="$(((${x} * 2)))"
    return 0
    return 0
}

main() {
    local n="${1-}"
    __p42_ret=None
    double "${n}"
    local __p42_t1="${__p42_ret}"
    if [[ "${__p42_t1}" == 42 ]]; then
        printf '%s\n' 'call-in-if: pass'
    else
        printf '%s\n' 'call-in-if: fail'
    fi
    return 0
}

main "$@"
exit 0
