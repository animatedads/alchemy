#!/usr/bin/env bash
# Generated from Plan42 by plan42c.py (Bash backend, dev10)
set -uo pipefail

# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
# H4sIAAAAAAAC/5VTwU7DMAz9lSjnMWDiNIkTQsABhIAbmpCbeG20NAlJOm2a+u843TIKrAMOU5b4
# vWf72d1wiUF45aKyhk/5cw1as0cN5mLCnLelh5o1ASWLloXaLvAkYogsVsiuNISgBHvC1Yqd0lEq
# A6wAsUAjx3zEaysbjaR6i1rbe4jVFkMhYykvn75uuIE6QW6erq9f7h5uKGYd3YU1IdJlCbpJ8SpJ
# 8Ha04YWV646JK+f5dMM1zmM6d0qrLLEET4Tt/7rR9OxVWXXQ7k2riB70Z5JJm+EeY+MNb2ejrCpt
# U1AvOW6bqEy6OiCHUieUd/alvB3RZI5EocEnTly7FFGm1+BgTedtUs29gi+P2rbteUiMsy6YK0tH
# nzf79F5A3HtHvbomdkyKyL7l38sxh/Vop5L7O9P2ZuYE+P77bC664aAO+GX2A31qW9JiFp721fzo
# I5el5mkWFSH+rOg8BvRLlD9FD67m3p8BVXqoL/szSQ//mQmFlRku+5Wnj62gn0jbuUXNrX9DEFUH
# 8zlpb9drUObYpnewWSIEh4JA5+Mz3n4Ah3Kl+ksEAAA=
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
    local n item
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
    for item in 'a' 'b' 'c'; do
        printf '%s\n' 'item='"${item}"
    done
    return 0
}

main "$@"
exit 0
