"""dev38: a "call" node used as a statement by itself, on ooRexx as on python3
(order ruled by lane clarify, REQ-00018369).

Architecture: Tom Dyer.  Code: Claude (Sonnet 5.6), plan42-harvest chat,
1 Jan 2027.
"""
import unittest

import test_plan42_dev33 as base


def var(name):
    return {"op": "var", "name": name}


def call(routine, *args):
    return {"op": "call", "routine": routine, "args": list(args)}


def say(value):
    return {"op": "output", "expr": value}


def routine(name, params, *body):
    return {"op": "routine", "name": name, "params": list(params), "body": list(body)}


class CallStatement(base.StreamLines.__bases__[0]):
    setUp = base.StreamLines.setUp

    def both(self, *nodes):
        return {t: base.run(base.spec(*nodes), t, self.tmp, self.folder) for t in base.TARGETS}

    def same(self, want, *nodes):
        for target, done in self.both(*nodes).items():
            with self.subTest(target=target):
                self.assertEqual(done.returncode, 0, done.stderr)
                self.assertEqual(done.stdout.split(), want)

    def test_runs_once_and_the_result_is_dropped(self):
        self.same(["in", "a", "done"],
                  routine("shout", ["x"], say(base.lit("in")), say(var("x")),
                          {"op": "return", "value": base.lit("unseen")}),
                  call("shout", base.lit("a")), say(base.lit("done")))

    def test_a_routine_that_gives_nothing_back(self):
        self.same(["quiet", "quiet", "7", "done"],
                  routine("quiet", [], say(base.lit("quiet"))),
                  routine("pair", ["x", "y"], say({"op": "add", "left": var("x"), "right": var("y")})),
                  call("quiet"), call("quiet"),
                  call("pair", base.lit(3), base.lit(4)), say(base.lit("done")))

    def test_a_call_inside_a_routine_a_loop_and_an_argument(self):
        self.same(["2", "3", "done"],
                  routine("show", ["x"], say(var("x"))),
                  routine("plus", ["x"], {"op": "return", "value": {"op": "add", "left": var("x"), "right": base.lit(1)}}),
                  routine("outer", [], {"op": "for_range", "var": "i", "from": base.lit(1), "to": base.lit(3),
                                        "body": [call("show", call("plus", var("i")))]}),
                  call("outer"), say(base.lit("done")))

    def test_an_error_inside_stops_the_program(self):
        nodes = (routine("bad", [], {"op": "raise", "condition": "ValueError", "message": base.lit("broken here")}),
                 say(base.lit("before")), call("bad"), say(base.lit("after")))
        for target, done in self.both(*nodes).items():
            with self.subTest(target=target):
                self.assertNotEqual(done.returncode, 0, done.stdout)
                self.assertEqual(done.stdout.split()[0], "before")
                self.assertNotIn("after", done.stdout.split())
                self.assertIn("broken here", done.stdout + done.stderr)


if __name__ == "__main__":
    unittest.main()
