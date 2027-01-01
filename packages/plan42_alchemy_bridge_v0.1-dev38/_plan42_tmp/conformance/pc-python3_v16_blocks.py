#!/usr/bin/env python3
"""
Generated from Plan42 module: v16_blocks
Plan42 1.6: BLOCK and LEAVE -- directly, from two loops deep, from a block inside, of the same name, and with a RETURN through a block

This file was emitted by plan42c.py.  Do not hand-edit generated output
unless you are deliberately breaking the Ouroboros loop.
"""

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


class _P42Leave(BaseException):
    """LEAVE of a BLOCK from inside a loop: carries the block's name."""


def size(x):
    for _p42_once in (0,):  # block q
        if (x > 2):
            return 'big'
        if (x > 1):
            break
        return 'small'
    return 'mid'

def main():
    total = 0
    for _p42_once in (0,):  # block a
        total = (total + 1)
        break
        total = (total + 100)
    print(total)
    try:  # block b
        for i in range(0, 5):
            for j in range(0, 5):
                if ((i * j) == 6):
                    raise _P42Leave("b")
                total = (total + 1)
        total = (total + 1000)
    except _P42Leave as _p42_leave:
        if _p42_leave.args[0] != "b":
            raise
    print(total)
    try:  # block outer
        for _p42_once in (0,):  # block inner
            total = (total + 1)
            raise _P42Leave("outer")
        total = (total + 500)
    except _P42Leave as _p42_leave:
        if _p42_leave.args[0] != "outer":
            raise
    print(total)
    for _p42_once in (0,):  # block outer
        for _p42_once in (0,):  # block inner
            break
            total = (total + 500)
        total = (total + 2)
    print(total)
    print(size(3))
    print(size(2))
    print(size(1))
    for _p42_once in (0,):  # block r
        for _p42_once in (0,):  # block r
            break
            print('not reached')
        print('inner left')


if __name__ == "__main__":
    import argparse as _p42_argparse
    _p42_parser = _p42_argparse.ArgumentParser()
    _p42_args = _p42_parser.parse_args()
    main()
