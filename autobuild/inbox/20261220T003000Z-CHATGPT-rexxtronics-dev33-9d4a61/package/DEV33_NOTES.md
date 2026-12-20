# dev33 — typed voltage comparison

RexxTronicsVoltageComparator compares two experiment observations containing
Units quantities. The result retains both quantities and reports candidate minus
reference in volts. Units performs conversion and rejects incompatible dimensions.

The caller supplies measurement method, time window, excitation description,
solver description and the shared baseline object. Contexts must match, including
baseline object identity. Context declarations are not independently verified.
This first operation covers voltage only. It does not run a simulation or establish
that a physical measurement occurred.

Run sh run-estate-tests.sh with ooRexx and RxMath. The gate includes positive
conversion and negative context, dimension and untyped-value cases. Estate
emulator qualification remains a separate step.
