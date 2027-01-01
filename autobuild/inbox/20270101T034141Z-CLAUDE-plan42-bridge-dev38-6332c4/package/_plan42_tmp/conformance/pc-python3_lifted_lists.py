#!/usr/bin/env python3
# Generated from Plan42 module: PyLists, by plan42c.py.  Do not hand-edit
# generated output unless you are deliberately breaking the Ouroboros loop.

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


def squares_of(n):
    squares = []
    for x in range(0, n):
        (squares).append((x * x))
    return squares

def summary(items):
    first = items[0]
    last = items[-1]
    middle = items[1:-1]
    return '{_f1}..{_f2} middle={_f3} count={_f4}'.format(_f1=first, _f2=last, _f3=middle, _f4=len(items))

def main():
    sq = squares_of(5)
    print(sq)
    print(summary(sq))
    words = ['alpha', 'beta']
    words[1] = 'gamma'
    for w in words:
        print(w)
    print(('amm' in 'gamma'))
    print('cat'[1:])


if __name__ == "__main__":
    main()
