"""Worked-out values in Java and C, from outside: python3 worked_check.py OUT
OUT holds the folders java and c that were derived from examples/worked_out_tank.p42.
300 tanks with random numbers; each value is worked out here a second time in exact
decimals.  Claude (Opus 5.6), 2 Jan 2027."""
import os, random, subprocess, sys
from decimal import ROUND_HALF_UP, Decimal
out = os.path.abspath(sys.argv[1])
chance = random.Random(64)
rows = [(chance.randint(0, 9000), chance.randint(0, 9900) / 100, chance.randint(10, 300) / 10) for _ in range(300)]
want = ["%s %s" % (Decimal(9000 - a).quantize(Decimal("0.01")), (Decimal(a) * Decimal(str(b))).quantize(Decimal("0.01"), ROUND_HALF_UP)) for a, b, _ in rows]
J = ["package plant;", "public class Outside {", "  static void one(double a, double b, double c) {", "    Tank t = new Tank(a, b, c);",
     '    System.out.println(String.format(java.util.Locale.ROOT, "%.2f %.2f", t.getRoomLeft(), t.getValue()));', "  }", "  public static void main(String[] x) {"]
J += ["    one(%r, %r, %r);" % r for r in rows] + ["  }", "}"]
C = ["#include <stdio.h>", '#include "tank.h"', "static void one(double a, double b, double c) {", "  plant_tank t;",
     '  if (!plant_tank_init(&t, a, b, c)) { puts("refused"); return; }', '  printf("%.2f %.2f\\n", plant_tank_room_left(&t), plant_tank_value(&t));', "}", "int main(void) {"]
C += ["  one(%r, %r, %r);" % r for r in rows] + ["  return 0;", "}"]
open(out + "/java/plant/Outside.java", "w").write("\n".join(J) + "\n")
open(out + "/c/plant/outside.c", "w").write("\n".join(C) + "\n")
for name, where, command in (("Java", "/java", "javac plant/*.java && java -cp . plant.Outside"), ("C", "/c/plant", "gcc -Wall -Werror -o outside tank.c outside.c && ./outside")):
    r = subprocess.run(command, shell=True, cwd=out + where, capture_output=True, text=True)
    got = r.stdout.split("\n")[:-1]
    if got != want:
        bad = [(x, g, w) for x, g, w in zip(rows, got, want) if g != w][:3]
        sys.exit("FAIL %s: %s %s" % (name, bad, r.stderr[:300]))
print("300 tanks: what is worked out in Java and in C is right")
