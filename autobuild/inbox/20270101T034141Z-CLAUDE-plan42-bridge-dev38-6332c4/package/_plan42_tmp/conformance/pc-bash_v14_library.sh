#!/usr/bin/env bash
# Generated from Plan42 by plan42c.py (Bash backend, dev10)
set -uo pipefail

# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
# H4sIAAAAAAAC/81abW/iOBD+K1Y+3UksKrTbXvut0q20H3Zv78NJd1JbVU48EHeNHdkOpUX893MC
# FKjiiQmGrSoV8Ns8M+OXecaeJwxMpnlhuZLJTfK3oPJiSAb9ixticyCCp5rqF2JpKoD8ZmFme67Q
# uP+MZ1UnV9sjspykoH93XbQqxznhk0I8lgZ6hEpWD2ToBMiolHUfQzTQLAdG0hfy/cs/X3/8SaRy
# SJJeMlGsFOCgTAcXjyvxrnhZfXM3T1LFXuov0g3p2lWdVOG+MMgE1eB+TqkoXdV8WS64BU3Fpjwh
# 5CsIoXrkX6UFIyRZLHrzBGaFrjpRPTb15+ZHg7Qp1cniobcuLzSMQGtgfWM1l+P6o1g3XtujErQs
# GSk9odbVW3B11FZj3M3p4iFZt1ClLUqbxEcmPi40fTxod97ZMJvlfDaru/hadPF0d0Df+X/AcBeq
# Z9CnFVkWRVyR+Zdv336gIjNacEsFf4WYcmkv7fUyzN093N2F6xETECH2WRFCnpVmhtxbkoMGcloM
# SsK9dDDutfvINbhf7QAEl2BiovhUt3bFE9yDmPNSrDKrlVpVGouq+KS4jKlcSqX7w9BRidXe/oVv
# neA2xAxOi1hSfJqMuGSnRTT7YHhaDJSpUgYt5LeoZw3NI89Yqq0hz9zmJK0n1O5QDkumnBGiKJe2
# aLcEU2HxqshHe6kHkq2Uk8dWrm1uV1B8qoEw8BiqE1NgXPhriRsR1a2LwRgfc2sOsdTwbHiJGoKb
# WkgsFwuwruggyDTNBi2QqShyerDrKq8pKV4IAnrbBsEH4cUQmZqXmGqvIy7E/nvc+8jda1kE1wUa
# sj6VpnGOpBHk+ldxHz80m0G10o27eXoY57hFYblAMOIpdX2FnkB5UFS/6u6IPsa320K3z35Pnfur
# BmfvorZG5RsQ1nTTP2yjWSoJferIDhIp1LJjgfBWXfnxcWlA23B8Xljtc8rX1YvNKG2h2/ztJOtj
# WkHD1J0H8DHBFaqI6h/vFD6LhuEI5gmgmufYftXOJGtFXcr0RHvJFTYdJ2r6a2cjbknfPsdgdpqp
# iqAIJmlBydA9drdy0h4w7T3qpDmtkR04Kp3tF0e5MIq4KIrMs0WQQ1uzQgWg/k1ui0IA1mDEx0no
# oj7gkGtTBIkIhhG2o9XBxGImHah0N0S6hCDO1qb/GeKiNvIRYgAHNhZVpULE03twbL2baeHefBdT
# etuIKxQMoQsgHQdZXev9hBfM0pW0lmu9Qc0L8HHSgHGGizdVqjtOnG6wsNOlUqDJM5WA/hjsIWdc
# KITXVzTd5a4A4mGMgbUTlozWhN6qOheqj2HHbO8ookZtwDIY0VKcxNkYyOvro6HE4XqlukXbcJF0
# jNO3I8DacieCGHFnOZDo7QHBXznGN5bYEMPPlNeQs+Dy/WHgVaQsWBXZtlKsVW+rLBV7P105W+zE
# J3UjagwfVzG9u22ptsbN2G+DCRjZLVq3I3ub11FW2VPzcb7dfLrTtDaI4xA3nRfTMhLyGcqRhcfq
# dVCNX1fjJz+r78lDA0H1anJgovvT50b4jsXkfZqarnns806JwKEfSxCZ2x/LAJF4VKIX6J1hH/HP
# SCilu3po2Ed0z4CLruYeIORt8Idf5jhjUe29krKzBpFMfkDiPeQmfpNQT5+2lu8Oiu3lOwGbKxaQ
# JPMIf/mFwjEC+7yNa5PFj4zLO9BG9vp1y1Ky/yFUs2j/wbyR8PZGCRVBSUpItr8cjOFtMKyYwo55
# WYBpO8iVqoDATHhEVF7rv/l+bykC5EGvKbftv0k7x5nhbf23UhGrphO6OSHd22Trnqy5nwXVdLm9
# VU1NAW4HT9yj52TxPy70PH4RLQAA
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
    local s nums d total items
    __p42_ret=None
    s='  Hello, World  '
    p42_unresolved 'impl_use: preferred.string.strip has no bash implementation'
    local __p42_t1="${__p42_ret}"
    printf '%s\n' '['"${__p42_t1}"']'
    p42_unresolved 'impl_use: preferred.string.lstrip has no bash implementation'
    local __p42_t2="${__p42_ret}"
    printf '%s\n' '['"${__p42_t2}"']'
    p42_unresolved 'impl_use: preferred.string.rstrip has no bash implementation'
    local __p42_t3="${__p42_ret}"
    printf '%s\n' '['"${__p42_t3}"']'
    p42_unresolved 'impl_use: preferred.string.strip has no bash implementation'
    local __p42_t4="${__p42_ret}"
    printf '%s\n' "${__p42_t4}"
    p42_unresolved 'impl_use: preferred.string.lower has no bash implementation'
    local __p42_t5="${__p42_ret}"
    printf '%s\n' "${__p42_t5}"
    p42_unresolved 'impl_use: preferred.string.upper has no bash implementation'
    local __p42_t6="${__p42_ret}"
    printf '%s\n' "${__p42_t6}"
    p42_unresolved 'impl_use: preferred.string.capitalize has no bash implementation'
    local __p42_t7="${__p42_ret}"
    printf '%s\n' "${__p42_t7}"
    p42_unresolved 'impl_use: preferred.string.split has no bash implementation'
    local __p42_t8="${__p42_ret}"
    printf '%s\n' "${__p42_t8}"
    p42_unresolved 'impl_use: preferred.string.split has no bash implementation'
    local __p42_t9="${__p42_ret}"
    printf '%s\n' "${__p42_t9}"
    p42_unresolved 'impl_use: preferred.string.splitlines has no bash implementation'
    local __p42_t10="${__p42_ret}"
    printf '%s\n' "${__p42_t10}"
    p42_unresolved 'impl_use: preferred.string.join has no bash implementation'
    local __p42_t11="${__p42_ret}"
    printf '%s\n' "${__p42_t11}"
    p42_unresolved 'impl_use: preferred.string.replace has no bash implementation'
    local __p42_t12="${__p42_ret}"
    printf '%s\n' "${__p42_t12}"
    p42_unresolved 'impl_use: preferred.string.find has no bash implementation'
    local __p42_t13="${__p42_ret}"
    printf '%s\n' "${__p42_t13}"
    p42_unresolved 'impl_use: preferred.string.find has no bash implementation'
    local __p42_t14="${__p42_ret}"
    printf '%s\n' "${__p42_t14}"
    p42_unresolved 'impl_use: preferred.string.count has no bash implementation'
    local __p42_t15="${__p42_ret}"
    printf '%s\n' "${__p42_t15}"
    p42_unresolved 'impl_use: preferred.string.startswith has no bash implementation'
    local __p42_t16="${__p42_ret}"
    if p42_truthy "${__p42_t16}"; then
        printf '%s\n' 'starts with ban'
    fi
    p42_unresolved 'impl_use: preferred.string.endswith has no bash implementation'
    local __p42_t17="${__p42_ret}"
    if p42_truthy "${__p42_t17}"; then
        printf '%s\n' 'ends with nan'
    else
        printf '%s\n' 'does not end with nan'
    fi
    p42_unresolved 'impl_use: preferred.string.isdigit has no bash implementation'
    local __p42_t18="${__p42_ret}"
    if p42_truthy "${__p42_t18}"; then
        printf '%s\n' 'digits'
    fi
    p42_unresolved 'impl_use: preferred.string.isalpha has no bash implementation'
    local __p42_t19="${__p42_ret}"
    if p42_truthy "${__p42_t19}"; then
        printf '%s\n' 'letters'
    else
        printf '%s\n' 'not only letters'
    fi
    p42_unresolved 'impl_use: preferred.string.zfill has no bash implementation'
    local __p42_t20="${__p42_ret}"
    printf '%s\n' "${__p42_t20}"
    p42_unresolved 'impl_use: preferred.string.ljust has no bash implementation'
    local __p42_t21="${__p42_ret}"
    p42_unresolved 'impl_use: preferred.string.rjust has no bash implementation'
    local __p42_t22="${__p42_ret}"
    printf '%s\n' '['"${__p42_t21}"']['"${__p42_t22}"']'
    p42_unresolved 'impl_use: preferred.string.ord has no bash implementation'
    local __p42_t23="${__p42_ret}"
    printf '%s\n' "${__p42_t23}"
    p42_unresolved 'impl_use: preferred.string.chr has no bash implementation'
    local __p42_t24="${__p42_ret}"
    printf '%s\n' "${__p42_t24}"
    p42_unresolved 'list: no Bash form'
    nums=''
    p42_unresolved 'impl_use: preferred.list.append has no bash implementation'
    p42_unresolved 'impl_use: preferred.list.insert has no bash implementation'
    printf '%s\n' "${nums}"
    p42_unresolved 'impl_use: preferred.list.sorted has no bash implementation'
    local __p42_t25="${__p42_ret}"
    printf '%s\n' "${__p42_t25}"
    p42_unresolved 'impl_use: preferred.list.sort has no bash implementation'
    printf '%s\n' "${nums}"
    p42_unresolved 'impl_use: preferred.list.reverse has no bash implementation'
    printf '%s\n' "${nums}"
    p42_unresolved 'impl_use: preferred.list.pop has no bash implementation'
    local __p42_t26="${__p42_ret}"
    printf '%s\n' "${__p42_t26}"
    p42_unresolved 'impl_use: preferred.list.pop has no bash implementation'
    local __p42_t27="${__p42_ret}"
    printf '%s\n' "${__p42_t27}"
    printf '%s\n' "${nums}"
    p42_unresolved 'impl_use: preferred.list.extend has no bash implementation'
    p42_unresolved 'impl_use: preferred.list.remove has no bash implementation'
    printf '%s\n' "${nums}"
    p42_unresolved 'impl_use: preferred.list.index has no bash implementation'
    local __p42_t28="${__p42_ret}"
    printf '%s\n' "${__p42_t28}"
    p42_unresolved 'impl_use: preferred.list.count has no bash implementation'
    local __p42_t29="${__p42_ret}"
    printf '%s\n' "${__p42_t29}"
    p42_unresolved 'impl_use: preferred.list.sum has no bash implementation'
    local __p42_t30="${__p42_ret}"
    p42_unresolved 'impl_use: preferred.list.min has no bash implementation'
    local __p42_t31="${__p42_ret}"
    p42_unresolved 'impl_use: preferred.list.max has no bash implementation'
    local __p42_t32="${__p42_ret}"
    printf '%s\n' "${__p42_t30}"' '"${__p42_t31}"' '"${__p42_t32}"
    p42_unresolved 'impl_use: preferred.list.sorted has no bash implementation'
    local __p42_t33="${__p42_ret}"
    printf '%s\n' "${__p42_t33}"
    p42_unresolved 'impl_use: preferred.list.reversed has no bash implementation'
    local __p42_t34="${__p42_ret}"
    printf '%s\n' "${__p42_t34}"
    p42_unresolved 'impl_use: preferred.list.any has no bash implementation'
    local __p42_t35="${__p42_ret}"
    if p42_truthy "${__p42_t35}"; then
        printf '%s\n' 'any true'
    fi
    p42_unresolved 'impl_use: preferred.list.all has no bash implementation'
    local __p42_t36="${__p42_ret}"
    if p42_truthy "${__p42_t36}"; then
        printf '%s\n' 'all true'
    else
        printf '%s\n' 'not all true'
    fi
    p42_unresolved 'dict: no Bash form'
    d=''
    p42_unresolved 'impl_use: preferred.dict.get has no bash implementation'
    local __p42_t37="${__p42_ret}"
    printf '%s\n' "${__p42_t37}"
    p42_unresolved 'impl_use: preferred.dict.get has no bash implementation'
    local __p42_t38="${__p42_ret}"
    printf '%s\n' "${__p42_t38}"
    p42_unresolved 'impl_use: preferred.dict.get has no bash implementation'
    local __p42_t39="${__p42_ret}"
    printf '%s\n' "${__p42_t39}"
    p42_unresolved 'impl_use: preferred.dict.setdefault has no bash implementation'
    local __p42_t40="${__p42_ret}"
    printf '%s\n' "${__p42_t40}"
    p42_unresolved 'impl_use: preferred.dict.setdefault has no bash implementation'
    local __p42_t41="${__p42_ret}"
    printf '%s\n' "${__p42_t41}"
    p42_unresolved 'impl_use: preferred.list.sorted has no bash implementation'
    local __p42_t42="${__p42_ret}"
    printf '%s\n' "${__p42_t42}"
    p42_unresolved 'impl_use: preferred.list.sorted has no bash implementation'
    local __p42_t43="${__p42_ret}"
    printf '%s\n' "${__p42_t43}"
    p42_unresolved 'impl_use: preferred.dict.pop has no bash implementation'
    local __p42_t44="${__p42_ret}"
    printf '%s\n' "${__p42_t44}"
    p42_unresolved 'impl_use: preferred.dict.pop has no bash implementation'
    local __p42_t45="${__p42_ret}"
    printf '%s\n' "${__p42_t45}"
    p42_unresolved 'impl_use: preferred.dict.update has no bash implementation'
    total=0
    p42_unresolved 'for_each over a non-literal sequence: Bash backend has no list values'
    printf '%s\n' "${total}"
    p42_unresolved 'impl_use: preferred.math.abs has no bash implementation'
    local __p42_t46="${__p42_ret}"
    p42_unresolved 'impl_use: preferred.math.min has no bash implementation'
    local __p42_t47="${__p42_ret}"
    p42_unresolved 'impl_use: preferred.math.max has no bash implementation'
    local __p42_t48="${__p42_ret}"
    printf '%s\n' "${__p42_t46}"' '"${__p42_t47}"' '"${__p42_t48}"
    p42_unresolved 'impl_use: preferred.math.floor has no bash implementation'
    local __p42_t49="${__p42_ret}"
    p42_unresolved 'impl_use: preferred.math.ceil has no bash implementation'
    local __p42_t50="${__p42_ret}"
    p42_unresolved 'impl_use: preferred.math.gcd has no bash implementation'
    local __p42_t51="${__p42_ret}"
    printf '%s\n' "${__p42_t49}"' '"${__p42_t50}"' '"${__p42_t51}"
    p42_unresolved 'list: no Bash form'
    items=''
    p42_unresolved 'method: no Bash form'
    : ''
    p42_unresolved 'method: no Bash form'
    : ''
    p42_unresolved 'method: no Bash form'
    : ''
    p42_unresolved 'method: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'method: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'method: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'method: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'method: no Bash form'
    local __p42_t52=''
    printf '%s\n' "${#__p42_t52}"
    p42_unresolved 'method: no Bash form'
    : ''
    printf '%s\n' "${items}"
    return 0
}

main "$@"
exit 0
