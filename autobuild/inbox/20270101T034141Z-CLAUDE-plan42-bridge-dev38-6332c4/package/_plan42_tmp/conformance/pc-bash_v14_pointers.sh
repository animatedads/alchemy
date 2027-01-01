#!/usr/bin/env bash
# Generated from Plan42 by plan42c.py (Bash backend, dev10)
set -uo pipefail

# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
# H4sIAAAAAAAC/8VZ246bOhT9FYunHimtJmk67cnj+YK+V6PIgMm4NcaxzYRMxL/X5hYDtoEkp30Y
# DeDL3mvtq51LECMRccwkzmiwC74TSLcbsP603QGWYSoRFwAKwAiMkAAf3iDHMCRIrADBQgIsUaqe
# OYoyHoMEIxKLf1btUpAliUASQBqDGCcJ4ohGqJ0uwAnLV/AGSY5AlLHzCkDAs1xiirRMWA8FqyDN
# 4pwgpd7bertv1VLfaaa0D3Y/LkEtuXqkMNVTCzUuz0w/qvlBuepGzoORl1U78l1vrUYzpl6E5HlU
# LxzvrvSniF83qlfquVGWq6fdpttUwoNwSvwvKyzywiw+m9I6nWIUEcg1JTU1u0v7naNEfWWS62/N
# MtguU1YLylLvXL1CIfCBap0gPyC5bJd5osOHiA6doofE1BOuvIoTZO1Y41J6d8hhqu1YgQqDlx7Z
# NyjInAoSlCxeXCsQx+o7x4fX63qiwoxDcjX7ujTBhnnqBcsGQFvyMlnt6fWskein0gglAoXXN6vw
# NyDTHuTmWbGyb2ZOUDTDXB2qkSVsqE01bMTPMpzHu6upFjpcVl3OiPKCKKOxBSizgSTSxGixYs8X
# T69YpV0NDxWMzyGRI5lzamY4kad7XSr8DqqmD5y0lThAZfWgNCfTMbMp3UrKE46QT0NqD6Ficfis
# y0ElWrZ8U5rWUF4mjFiIY+02vdw11LMx7/SK8yizVm8RJBXVDUVNom2JrfQaK6j+O3XRadgptXlJ
# Mp5C7UCq2VCNiNQzL7AEl7DsRCuFWN4r82yK3Pl8WTm3hpmTpypHT/D04E0dfDvoonkqPIxVjd7V
# 18Z+/dR51dhpPWOfPWPbpw56lUEW+j6mMSp8hUztHf40c4tBgUlWvVHpUdQTH236czN/vMVRJ8Ct
# F4O7sUU7+rvDsS+se1Z8NAwnyXxWm+JKutN1+ejOGB72uDXfGdo7qiB39VH6lGWp8McpOaOya2ci
# EGq/+jA44trSifwPxLbJ7mhBOWITEYH2c6G1B1Tpxld7WrKIMQawABrYDL58nRvtQ66/YXKlpNGr
# 2eN9Kqk0a+cDeddAqlWzgbzbgCzDAT04+iXAljzcjqeVVn2vGJ76KToFZosWeuQPCi20odX3GoE3
# uZplupfqQuspRUqOw1xW/jmRa/8tZ/ViPaFwUmh4l9J39nTwjqZuwXWI2Y7W8HzHQWg/yC+w1NfS
# 0ridbzCOi7fi3mZ4kR6+EzH0RFDoj6AZBZUVU5WuFVVMJxYjRxj3dF2GWBzQ3aXhIGSKeWZd4lBf
# vBou7rqaO8zb9O5aswmdv/XybrGZn3ntmtyRep2W2jzeVM9/xFSbx9rq8w2l5ZHuH/4580V/MWLi
# v+cCMwo1uETqL7YW7M41QqxN9O15/7z9SDDNi48Hmuvb97PUv91s218/8Duqy4/5m40reyee3GC7
# 0ktyGu11vfBcIdiOqroCqBM9MjdO7MfPt+yX9czQrEohpp4Lxhc9VTCknC1QP74F5W9nGlG6mRsA
# AA==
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
p42_unresolved 'struct: no Bash form'
swap() {
    local a="${1-}"
    local b="${2-}"
    local t
    __p42_ret=None
    p42_unresolved 'deref: no Bash form'
    t=''
    p42_unresolved 'assign to an index or attribute: Bash backend carries scalars only'
    p42_unresolved 'assign to an index or attribute: Bash backend carries scalars only'
    return 0
}

bump() {
    local p="${1-}"
    __p42_ret=None
    p42_unresolved 'assign to an index or attribute: Bash backend carries scalars only'
    return 0
}

sum_list() {
    local p="${1-}"
    local n="${2-}"
    local total last
    __p42_ret=None
    total=0
    p42_unresolved 'ptr_offset: no Bash form'
    last=''
    [[ "${p}" =~ ^[+-]?[0-9]+$ ]] || p42_int "${p}"
    [[ "${last}" =~ ^[+-]?[0-9]+$ ]] || p42_int "${last}"
    while (( ${p} < ${last} )); do
        local __p42_t1="${total}"
        p42_unresolved 'deref: no Bash form'
        local __p42_t2=''
        p42_add "${__p42_t1}" "${__p42_t2}"
        local __p42_t3="${__p42_ret}"
        total="${__p42_t3}"
        p42_unresolved 'ptr_offset: no Bash form'
        p=''
    done
    __p42_ret="${total}"
    return 0
    return 0
}

twice() {
    local n="${1-}"
    __p42_ret=None
    [[ "${n}" =~ ^[+-]?[0-9]+$ ]] || p42_int "${n}"
    __p42_ret="$(((${n} * 2)))"
    return 0
    return 0
}

main() {
    local x y p nums q r z a b pa px bx bx2 f
    __p42_ret=None
    x=1
    y=2
    p42_unresolved 'addr_of: no Bash form'
    p42_unresolved 'addr_of: no Bash form'
    swap '' ''
    printf '%s\n' "${x}"' '"${y}"
    p42_unresolved 'addr_of: no Bash form'
    p=''
    bump "${p}"
    bump "${p}"
    printf '%s\n' "${x}"
    p42_unresolved 'list: no Bash form'
    nums=''
    p42_unresolved 'addr_of: no Bash form'
    sum_list '' 4
    local __p42_t4="${__p42_ret}"
    printf '%s\n' "${__p42_t4}"
    p42_unresolved 'addr_of: no Bash form'
    q=''
    p42_unresolved 'assign to an index or attribute: Bash backend carries scalars only'
    local __p42_t5="${nums}"
    local __p42_t6=1
    p42_str_index "${__p42_t5}" "${__p42_t6}"
    local __p42_t7="${__p42_ret}"
    printf '%s\n' "${__p42_t7}"
    p42_unresolved 'ptr_offset: no Bash form'
    r=''
    p42_unresolved 'deref: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'ptr_diff: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'ptr_offset: no Bash form'
    if [[ '' == "${r}" ]]; then
        printf '%s\n' 'same place'
    else
        printf '%s\n' 'different place'
    fi
    if [[ "${p}" != None ]]; then
        printf '%s\n' 'p is set'
    fi
    z=None
    if [[ "${z}" == None ]]; then
        printf '%s\n' 'z is nil'
    fi
    p42_unresolved 'new: no Bash form'
    a=''
    p42_unresolved 'copy: no Bash form'
    b=''
    p42_unresolved 'assign to an index or attribute: Bash backend carries scalars only'
    p42_unresolved 'attribute: no Bash form'
    p42_unresolved 'attribute: no Bash form'
    printf '%s\n' ''' '''
    p42_unresolved 'addr_of: no Bash form'
    pa=''
    p42_unresolved 'assign to an index or attribute: Bash backend carries scalars only'
    p42_unresolved 'attribute: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'addr_of: no Bash form'
    px=''
    p42_unresolved 'copy: no Bash form'
    a=''
    p42_unresolved 'deref: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'new: no Bash form'
    bx=''
    p42_unresolved 'assign to an index or attribute: Bash backend carries scalars only'
    p42_unresolved 'assign to an index or attribute: Bash backend carries scalars only'
    p42_unresolved 'copy: no Bash form'
    bx2=''
    p42_unresolved 'assign to an index or attribute: Bash backend carries scalars only'
    p42_unresolved 'assign to an index or attribute: Bash backend carries scalars only'
    p42_unresolved 'attribute: no Bash form'
    p42_unresolved 'attribute: no Bash form'
    p42_unresolved 'attribute: no Bash form'
    local __p42_t8=''
    local __p42_t9=1
    p42_str_index "${__p42_t8}" "${__p42_t9}"
    local __p42_t10="${__p42_ret}"
    p42_unresolved 'attribute: no Bash form'
    local __p42_t11=''
    local __p42_t12=1
    p42_str_index "${__p42_t11}" "${__p42_t12}"
    local __p42_t13="${__p42_ret}"
    printf '%s\n' ''' '''' '"${__p42_t10}"' '"${__p42_t13}"
    p42_unresolved 'sizeof: no Bash form'
    printf '%s\n' ''
    p42_unresolved 'func_ref: no Bash form'
    f=''
    p42_unresolved 'invoke: no Bash form'
    printf '%s\n' ''
    return 0
}

main "$@"
exit 0
