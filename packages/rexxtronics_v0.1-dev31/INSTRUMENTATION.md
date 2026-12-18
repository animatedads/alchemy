# Rexx-tronics instrumentation — dev25

Instrumentation is simulation state, not UI state. `VoltageMeter` has real terminal impedance, a measured voltage, and a damped movement with position and velocity. A renderer may project that state as an analogue needle, digital readout, control-room gauge, 3D instrument, or other presentation without becoming measurement authority.

The same abstraction is intentionally scale-independent: a high-impedance guitar bench meter and a suitably ranged grid/control-room meter differ in range/transduction and connection, not in the fundamental observation model.

The dev25 movement is a bounded second-order reference movement. Physics World may later supply richer authoritative mechanical movement while retaining the same renderer-neutral observation boundary.
