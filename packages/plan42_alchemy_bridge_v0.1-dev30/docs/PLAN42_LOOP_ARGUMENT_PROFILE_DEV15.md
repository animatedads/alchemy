# Plan42 ooRexx loop and argument profile

Architecture Tom Dyer. Implementation and tests ChatGPT, 19 December 2026.

The dev15 lift records controlled loop targets, initial values and ordered
control clauses. It also records collection iteration and indefinite loops.
Argument binding preserves strict mode and omitted positions. PARSE ARG
and ARG templates record the boundary between argument values explicitly.
The ooRexx lowering path renders these nodes and verifies edited nodes by
parsing the rendered clause again. Source spans remain available unchanged.

Keywords inside quoted strings or nested expressions do not split loop
controls. Duplicate control clauses and unsupported argument defaults are
refused. Compound parse targets remain source-specific.

Tests cover round trips, omitted arguments, loop controls and an edited
loop executed on ooRexx. The full local native suite passed 99 tests with
one expected skip. Grid and independent qualification remain separate gates.
Portable semantics and full scope/control-flow analysis remain open.
