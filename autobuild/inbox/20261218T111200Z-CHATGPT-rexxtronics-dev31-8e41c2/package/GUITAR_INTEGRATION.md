# Electric guitar integration — v0.1-dev22

The electric guitar is now an executable Rexx-tronics use case, while the new objects remain reusable transducer/electrical building blocks.

## Authority boundary

Physics World owns string displacement/velocity, structural vibration, magnetic field geometry and any future field solver. Rexx-tronics owns the pickup electrical equivalent, Faraday conversion of accepted flux observations into source voltage, and downstream passive/active electronics.

`MagneticFluxObservation` is the seam: a Physics calculation may provide flux-through-turn evidence without Rexx-tronics inventing string mechanics.

## Initial pickup model

`GuitarMagneticPickup` exposes turns, winding resistance, winding inductance and parasitic capacitance. Two time-ordered magnetic-flux observations produce induced EMF by `-N dPhi/dt`.

## Initial passive guitar load

`GuitarPassiveLoad` models the first useful frequency-domain load: volume pot, tone pot + tone capacitor, cable capacitance, amplifier input resistance, and pickup parasitic capacitance. The pickup winding is a series R-L source.

The current volume-wiper treatment is deliberately an ideal post-load divider. This is documented rather than hidden; a later full nodal AC solver should model both pot sections and wiper loading exactly.

## Next physical coupling

A complete guitar path should become:

`string state -> Physics magnetic-flux observation -> GuitarMagneticPickup -> pickup/circuit network -> cable/load -> amplifier input`

Multiple pickups and selector-switch topology can then be composed from the same objects rather than creating guitar-specific simulation rules.

## dev23 — pickup position and sensing aperture

`GuitarIdealStringReference` is a deliberately bounded analytic design/qualification helper for an ideal fixed string.  It evaluates the normalized mode shape `sin(n*pi*x/L)` and the average response over a finite pickup sensing aperture.  It is **not** the coupled-run mechanics authority: Physics World remains responsible for real string motion, material/tension/damping, magnetic geometry and resulting flux evidence.

This reference makes pickup placement testable without a canned tone/EQ rule. Two pickups observing the same mode at different positions can naturally have different harmonic response, and a finite sensing aperture attenuates modes whose spatial wavelength becomes short relative to the aperture.

`GuitarPickupSelector` adds NECK/BOTH/BRIDGE selection for source-level design experiments. BOTH is explicitly an ideal in-phase source reference; mutual loading of two real pickup R/L/C networks is reserved for the nodal AC/transient network rather than hidden here.

## dev24 — loaded selector and output network

`GuitarLoadedNetwork` is the first shared AC solve across the selected pickup source(s) and the guitar output network.  Each selected pickup is a Thevenin source behind its winding `R+jwL`; its parasitic capacitance participates at the hot node.  The tone branch shunts that node.  Both halves of the volume potentiometer are represented explicitly, while cable capacitance and amplifier input impedance load the wiper/output node.

This removes the dev22/dev23 ideal post-load volume-divider assumption for this path and gives `BOTH` a real parallel electrical interaction.  Mutual magnetic coupling and inter-winding capacitance between separate pickups remain outside this bounded model and must not be inferred from it.
