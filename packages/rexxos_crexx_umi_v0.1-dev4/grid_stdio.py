"""Bounded JSON-lines entry point for an injected estate transport.

Backend factory returns (program_bytes, allocate_generation, exchange).
The existing host implements allocation, deadlines and bank lifecycle.
"""
import argparse
import importlib
import sys
import grid_task_wire as grid


def serve(source, sink, program, allocate_generation, exchange):
    while True:
        line = source.readline(grid.MAX_LINE + 1)
        if not line:
            return
        if len(line) > grid.MAX_LINE or not line.endswith(b'\n'):
            # An oversized or unterminated line cannot be safely resynchronised.
            raise ValueError('oversized or unterminated message')
        try:
            request = grid.parse(line)
        except (ValueError, TypeError, RecursionError):
            sink.write(grid.canonical(dict(inv=None,status='rejected',code=2,
                msg='invalid request',result=None,result_sha256=None))+b'\n')
            sink.flush()
            continue
        try:
            generation = allocate_generation()
            reply = grid.handle(line, program, generation, exchange)
        except (TimeoutError, OSError, ValueError):
            # The operation may have run. Leave the decision to the MI.
            reply = grid.canonical(dict(inv=request['inv'],status='unknown_outcome',
                code=3,msg='transport or response failure',result=None,result_sha256=None))+b'\n'
        sink.write(reply)
        sink.flush()


def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('backend',help='importable module:factory for the maintained host')
    args=parser.parse_args()
    module,sep,name=args.backend.partition(':')
    if not sep or not module or not name:
        parser.error('backend must be module:factory')
    factory=getattr(importlib.import_module(module),name)
    serve(sys.stdin.buffer,sys.stdout.buffer,*factory())


if __name__=='__main__':
    main()
