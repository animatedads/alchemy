#!/usr/bin/env bash
# Generated from Plan42 by plan42c.py (Bash backend, dev10)
set -uo pipefail

# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
# H4sIAAAAAAAC/81Y247iOBD9lchPvRLLkIRwW+0f7MO8t1oZkziQbcfO2MkwCOXft8q5OekGuoEZ
# 7RPYsavOOS6Xyz6RSIofTOlUilAXtNBkcyJplvNwy2X0Cs3ZhOhClVFRKspDIWMGnR70lkKXeS5V
# weKQ/cwV02ilnmF/Q7MsY6KoPx2oEqnYQeP5pZoQMBepNC9gKtmQr8diL4WTybjkzKmxgQ0nFYV0
# qPOVUzH3nFzJnaKZo3MWpUkaUZw9JRMCTtQRzGQ0FdCszRiz/6Qa/E9Ig//5RLYyPpo/iB1ZyxxG
# 8rRgwBNG/qC8ZA1IQTM0o7+XFGjCRzM2ZhGHNjRzAzsExWhN5AS68lAmiWYF2cwRWRzaXe6i7uOp
# YEKaId1fcFhQtcNhlssGzwWc1eQdVmAI+faGToSzBE3/bHlkJdpR6W5fd1cvHWNY1YQpxeIpBwGn
# NM8BdDvPhEmpGamaDuPzqhqrt2p466Eai16NRYVwEiWz89xnLYBEqlBRsbttTS6gCHBN4JcI41XV
# Ok1amceRoRjsFnFbYKyGIJY9iGXVMe4cojjbUsMIrcO8VLnUrN9HSSki9Ot8a8aDm2/WtrI3lZJl
# AWZwGw3DHeZ0vOoxSIzCBjSBJchLy9PEmz6KiGwSyjXD3R1JRQupzHaHtoRvouS8sRBSIWRhtMHM
# AwRr6XQ7Sqc7QaGHmf2WOD2mJ/EHBt4VhWefUth/fw/BbM6iJkVB8GW40K/s+IGITEXMMFJaTZNU
# 6eIRCcSbDVm4bk/Dde0U0rrsEsj9dPrIv8Xan+45dTj9ReJ4ljieLU7j8Q5t3rCxxbmct8zM7b+W
# JzNO8zRC3phwLnjtZcvSOObsIcLNR8L5lnC+LVzns5Pul3K1Ra2PtBMJE9cK7zDx+vUME9/GGCZz
# nNAk6wEAzgQuWXd+ZBTnw4icQ9kCfSdwU02n8ONVTm3xb2j4FeTRUhT4f151R+AdmX8x1t6qCdx5
# ZSn9vxTgwydRmWVUHT9xDNUTLp1BNaHfeg7VoJ6M5xsPoosLPrtYzp3bKgGugvkUUW6qukatwWlu
# V7QPyRreiMjKIrIalrPkTRzfS2ZQhrV0YGReFrdVYP6Izdpis34nE2FxTc5DbcK3uh/ZWGc85vr/
# A2RnLgmE8nxPoWPLCkqsq81BqvghF5txEe1ZdYk3qEtal9cuNmPM12mSHQXNyYjds/vSEqQa9/Nj
# 1sAqLTy7tBjVEi3bi7XE28Loijgt03dyBTl8di+srl9TPStFeXOT81ObHabDxjVCDVsodnThJY3R
# aP+Qe/MAkF+1l7MDOVeiXo+ZmsPZcTCM9Mv0kG29HHEKLE7BLfXkWfCAqUNcl16PwD+qtj3r4uwt
# PlwY4KPNx6uC5onnXEnwO2sBhPJ0Yw1wSTt3abTTslRRczlp3+pw+bpHOeewZ4o5oKtOt5z95dQw
# HHyfcYA039LotRmk2PcyhfccYniDDXiKa3klKdSCtboFg+eyLxBtogB0X/JjiO8/eppjGQZLsivp
# zrwPGU9+HzbmBS6EzyomG0AIeus99YIFDA6CeEaXzFtEs9kiXq1itgiC9dYPaLD2/Wi19dcsDmZu
# sPTodrVmQRL5vusG0Yq6fsICVBif/MCUO52T6j9CGUFZvRQAAA==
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

squares_of() {
    local n="${1-}"
    local squares x
    __p42_ret=None
    p42_unresolved 'list or dict value: Bash backend carries scalars only'
    squares=''
    local __p42_t1="$((0))"
    [[ "${n}" =~ ^[+-]?[0-9]+$ ]] || p42_int "${n}"
    local __p42_t2="$((${n}))"
    for (( x=${__p42_t1}; x<${__p42_t2}; x+=1 )); do
        p42_unresolved 'impl_use: preferred.list.append has no bash implementation'
    done
    __p42_ret="${squares}"
    return 0
    return 0
}

summary() {
    local items="${1-}"
    local first last middle
    __p42_ret=None
    local __p42_t3="${items}"
    local __p42_t4=0
    p42_str_index "${__p42_t3}" "${__p42_t4}"
    local __p42_t5="${__p42_ret}"
    first="${__p42_t5}"
    local __p42_t6="${items}"
    local __p42_t7=-1
    p42_str_index "${__p42_t6}" "${__p42_t7}"
    local __p42_t8="${__p42_ret}"
    last="${__p42_t8}"
    local __p42_t9="${items}"
    local __p42_t10=1
    local __p42_t11=-1
    p42_str_slice "${__p42_t9}" "${__p42_t10}" "${__p42_t11}"
    local __p42_t12="${__p42_ret}"
    middle="${__p42_t12}"
    local __p42_t13="${items}"
    __p42_ret="${first}"'..'"${last}"' middle='"${middle}"' count='"${#__p42_t13}"
    return 0
    return 0
}

main() {
    local sq words words_1_ w
    __p42_ret=None
    squares_of 5
    local __p42_t14="${__p42_ret}"
    sq="${__p42_t14}"
    printf '%s\n' "${sq}"
    summary "${sq}"
    local __p42_t15="${__p42_ret}"
    printf '%s\n' "${__p42_t15}"
    p42_unresolved 'list or dict value: Bash backend carries scalars only'
    words=''
    p42_unresolved 'assign to an index or attribute: Bash backend carries scalars only'
    p42_unresolved 'for_each over a non-literal sequence: Bash backend has no list values'
    local __p42_t16=False
    if [[ 'gamma' == *'amm'* ]]; then __p42_t16=True; fi
    printf '%s\n' "${__p42_t16}"
    local __p42_t17='cat'
    local __p42_t18=1
    local __p42_t19=''
    p42_str_slice "${__p42_t17}" "${__p42_t18}" "${__p42_t19}"
    local __p42_t20="${__p42_ret}"
    printf '%s\n' "${__p42_t20}"
    return 0
}

main "$@"
exit 0
