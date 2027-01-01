#!/usr/bin/env bash
# Generated from Plan42 by plan42c.py (Bash backend, dev10)
set -uo pipefail

# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
# H4sIAAAAAAAC/81XTW/bMAz9K4LO7tBkaw65bUNOK7qh2HYZgkKxaEerLLmSnLYL/N9HuXb8ETtJ
# hwXuJXEk8vGRjzSYLeVgQyNSJ7Sic/pNMvVhSibvZnPy6frr5y+EKU6uFx9/LsjFBeHCQOjkc0Ai
# oxPiHjWRWqeWcIC0PGRkJXV4T4SygkNAdETcGohlCRCFH0EB+SjcGk1vF99/3N6ggdFZvK58aUAT
# zTMJyGgzmd0VhxZPlUa6dP5rS1eaPw88wFNq6HxLdYruUjgwTKLvhsnMA65ETPPg5daAy4yi+TKg
# oVbce0mInP/2VNHiiZamG2Z2brHDUyPitRuOM80raxGhY4NfifxQIUtgGzgLh0mXw5HS2IRJ2Vec
# LuUXlU5ATAQ/gGfFH6ggsQGcUP5nygxLvMqY+LKvck67IkjhxyGUzEAdc4jLZd7CKoyYtSJWaOOY
# icE1sHdgHS1asZt6MM5PEsSTKLFYpwOCsVhdYm0asrBhmY/FQxHTzLX7/cBDCbc6PgqdhEVf8CST
# zWRL098t08oWHo7XZdYdn9F6Bgvi362HmruEjLS5M0zFfiCcHna4yoOCiq/PWeHFqH3dbuzVmRr7
# DbxLkB+Y/TGqxkWp+rZOfhTeVx1RWsz/szB96Y/8su2m/5akmZ5JmMoFs7D1wOyFf++DF1eh30OC
# 3U5Qbgr/jjw9G/Lk9ciDbdrTokfWK6UdMcDCNfC9SLWQ5tVrW9GUpOit02Hrm4QJdWCvW3pTm0KI
# 1/hPg+Z/AVYe2HGGDAAA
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

size() {
    local x="${1-}"
    __p42_ret=None
    p42_unresolved 'block: no Bash form'
    __p42_ret='mid'
    return 0
    return 0
}

main() {
    local total i j
    __p42_ret=None
    total=0
    p42_unresolved 'block: no Bash form'
    printf '%s\n' "${total}"
    p42_unresolved 'block: no Bash form'
    printf '%s\n' "${total}"
    p42_unresolved 'block: no Bash form'
    printf '%s\n' "${total}"
    p42_unresolved 'block: no Bash form'
    printf '%s\n' "${total}"
    size 3
    local __p42_t1="${__p42_ret}"
    printf '%s\n' "${__p42_t1}"
    size 2
    local __p42_t2="${__p42_ret}"
    printf '%s\n' "${__p42_t2}"
    size 1
    local __p42_t3="${__p42_ret}"
    printf '%s\n' "${__p42_t3}"
    p42_unresolved 'block: no Bash form'
    return 0
}

main "$@"
exit 0
