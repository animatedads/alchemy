"""Draft 2 JSON-lines entry point. The host owns invocation and recovery."""
import argparse
import importlib
import sys
import grid_task_wire_v2 as grid


def serve(source, sink, program, descriptor, allocate_generation, exchange):
    while True:
        line = source.readline(grid.MAX_LINE + 1)
        if not line:
            return
        if len(line) > grid.MAX_LINE or not line.endswith(b'\n'):
            raise ValueError('oversized or unterminated message')
        try:
            request = grid.parse_request(line)
            if descriptor == grid.CUSTOMERFILE_DESCRIPTOR:
                grid.validate_block(request['args'][0])
        except (ValueError, TypeError, RecursionError):
            reply = grid.canonical(dict(inv=None, status='rejected', code=2,
                msg='invalid request', result=None, result_sha256=None)) + b'\n'
        else:
            try:
                generation = allocate_generation()
                reply = grid.handle(line, program, descriptor, generation, exchange)
            except (TimeoutError, OSError, ValueError, RecursionError):
                reply = grid.canonical(dict(inv=request['inv'], status='unknown_outcome',
                    code=3, msg='transport or response failure', result=None,
                    result_sha256=None)) + b'\n'
        sink.write(reply)
        sink.flush()


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('backend', help='module:factory returning program, descriptor, allocator, exchange')
    args = parser.parse_args()
    module, sep, name = args.backend.partition(':')
    if not sep or not module or not name:
        parser.error('backend must be module:factory')
    factory = getattr(importlib.import_module(module), name)
    serve(sys.stdin.buffer, sys.stdout.buffer, *factory())


if __name__ == '__main__':
    main()
