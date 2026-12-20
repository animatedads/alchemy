# Rexx-tronics dev33

Typed voltage comparison is available through RexxTronicsComparison.cls. See DEV33_NOTES.md for scope.

# Rexx-tronics dev31 estate qualification

Run `sh run-estate-tests.sh` with ooRexx and RxMath available. See DEV31_NOTES.md for qualification scope.

# Rexx-tronics v0.1-dev20

## v0.1-dev20: catalogue laser, radiometric Physics loop, and Physics dev16

Rexx-tronics now pins the exact user-supplied **Physics World v0.1-dev16** and
consumes **Common Parts v0.1-dev10** plus **Materials v0.1-dev5** as optional,
independently versioned peers.  The new coordinated laser definitions are used
without moving catalogue, material or optical-propagation authority into
Rexx-tronics.

Dev19 adds an explicit optoelectronic path:

```text
Common Parts laser identity/material roles
        -> explicit Rexx-tronics I/V + current/optical-power calibration
        -> Physics central-ray optical transmission
        -> explicit aperture/beam capture fraction
        -> optical-power observation
        -> explicit photodiode A/W responsivity
        -> ordinary electrical circuit
        -> oscilloscope / downstream electronics
```

The generic catalogue's 650 nm / 30 mA / 5 mW point is treated only as a
reference point.  Rexx-tronics refuses to invent the missing laser slope law,
package monitor-photodiode pinout, detector responsivity, beam divergence or
aperture-overlap law.  Qualification supplies those missing transfer details as
explicit test-model inputs.  Physics dev16 remains authoritative for geometric
optics and also brings its new orientation-sensitive rigid-body aerodynamic
surfaces; Rexx-tronics does not duplicate them.

The core Rexx-tronics suite still does not require Parts, Materials or Physical
Manufacturing.  Set `OOREXX_PARTS_ROOT`, `OOREXX_MATERIALS_ROOT`, and
`OOREXX_MANUFACTURING_ROOT` to run `./run_catalog_integration_tests.sh`.

Executable ooRexx electronics modelling with explicit electrical topology,
simulation time, DC/transient solving, virtual instruments, shared Units, and
optional ooRexx Physics World coupling.

## Current authority split

- **Rexx-tronics** owns electrical/electronic topology, component transfer laws,
  circuit state, MNA/transient solving and electrical instruments.
- **ooRexx Units v0.1-dev4** owns units, dimensions, conversion and typed physical
  quantities.
- **ooRexx Maths v0.8** owns vector/matrix/quaternion/3-D semantics.
- **ooRexx Physics World v0.1-dev16** owns non-electrical world behaviour including
  geometry, optics, mechanics/contact dynamics, deformable/fracture topology, structural vibration, acoustics, fluids/free surfaces, and reciprocal electromechanical actuation.

No peer is reimplemented as a Rexx-tronics compatibility facade.

## Simulation time

Electrical and physical behaviour is defined against authoritative simulation
time, represented in Rexx-tronics as integer picoseconds. Wall-clock execution
speed does not change oscillator frequency, transient duration, Physics sample
time, or virtual-instrument acquisition.

A 500 Hz oscillator remains 500 Hz whether one simulated second requires three
minutes or 0.1 seconds of host computation.

## Electrical foundation

Implemented surfaces include:

- `Circuit`, `ElectricalNet`, `Pin`, explicit `GND`;
- topology validation and electrical path tracing;
- resistors, variable resistors and potentiometers;
- switches;
- capacitors and inductors;
- diode, Zener and LED piecewise-linear semiconductor models;
- explicit NPN/PNP piecewise-linear BJT models with cutoff, forward-active and saturation regions, solved through an MNA voltage-controlled-current-source primitive;
- electrically solved common-cathode/common-anode seven-segment displays with per-segment current/state and digit decoding;
- DC and step voltage sources, DC current sources;
- modified nodal analysis with nonlinear region iteration;
- fixed-step transient analysis using backward-Euler reactive companion models;
- virtual oscilloscope acquisition on simulation time;
- evidence-driven photoresistor and photometric-lamp physical boundaries;
- calibrated laser-diode emission curves and explicit photodiode current receivers, with a Physics radiometric propagation adapter;
- Maxitronix 500-in-1 source-backed fixtures now include Project 7 (Light Telegraph), both PNP/NPN schematics of Project 14 (Meet the Transistor), and Project 15 (Transistors as Switches / digit 8);
- Physics-backed ideal electromechanical converter sources with explicit back-EMF feedback;
- persistent multi-domain transient stepping with electrical C/L history;
- feedback linear-regulator control-loop models whose external output capacitors remain ordinary electrical components.
- Physics-backed brittle-fracture conductors whose electrical path opens only when the authoritative physical load path actually fractures;
- Physics 2-D free-surface depth probes mapped through explicit calibrated electrical level transducers, with two-channel virtual-scope qualification;
- 50-digit MNA stamp accumulation at solver boundaries so high-precision shared Units quantities are not silently rounded by method-local defaults.
- Common Parts dev10 mixed-catalogue projection with explicit unsupported-definition retention and exact identity preservation;
- catalog-backed generic brushed-DC-motor binding into persistent reciprocal Physics electromechanics, with explicit evidence for any derived effective armature resistance;
- Physics rotating-vibration displacement pickup producing a real electrical voltage channel that can be acquired by the existing virtual oscilloscope;
- corrected multi-domain `runFor` duration handling so picosecond scheduler counts are never reinterpreted as naked seconds at the Physics/electrical partition boundary.

Exact part-number definitions are expected to replace qualification/default
parameters as the part library grows.

## Shared Units

Public boundaries accept typed `UnitQuantity` values and supported engineering
text forms rather than requiring callers to pre-normalize to SI:

```rexx
v  = .DCVoltageSource~new('V1', '9000 mV')
r1 = .Resistor~new('R1', '1 kΩ')
c1 = .Capacitor~new('C1', '220 nF')
l1 = .Inductor~new('L1', '10 mH')
```

Dimension mismatches fail closed. Internally the numerical solver uses canonical
values supplied by Units.

## Physics optical boundary

Electrical lamp power can become Physics optical propagation and return as a
physical observation at a light sensor:

```text
Rexx-tronics lamp electrical state
        -> explicit power/intensity transfer
        -> Physics optics / prism / mirror / occlusion / photometry
        -> typed illuminance observation
        -> part-specific photoresistor response
        -> Rexx-tronics electrical state
```

No universal lamp or CdS law is invented.

## Physics acoustic boundary — dev10

Dev10 adds `RexxTronicsAcoustics.cls` and `LinearMicrophoneTransducer`.

Physics `AcousticSampleBuffer` pressure samples can now drive a real two-terminal
time-varying electrical component. The first transducer is deliberately an ideal,
flat linear qualification model with explicit sensitivity in V/Pa, optional DC
bias, output rails, and LINEAR/HOLD sample interpolation.

```rexx
sensitivity = .Units~q('0.010', .Units~volt / .Units~pascal)
mic = .LinearMicrophoneTransducer~new(
        'MIC1', sensitivity, '2.5 V', '0 V', '5 V')
mic~bindAcousticBuffer(physicsBuffer)

trace = .VirtualOscilloscope~new~acquireSignal(
        mic, startPs, durationPs, '96 kHz')
```

A real microphone part definition should eventually provide its actual
frequency response, sensitivity, self-noise, distortion and overload limits.
Those properties are intentionally not guessed by the generic class.

## The deliberately ridiculous qualification

The dev10 peer suite executes the following chain:

```text
1 kg finite-contact rigid block
        -> Physics contact event
        -> explicit structural vibration mode
        -> Physics retarded acoustic pressure
        + 136 dB SPL / 1 kHz pressure at microphone
        -> physical pressure sample buffer
        -> Rexx-tronics microphone transducer
        -> electrical voltage waveform
        -> Rexx-tronics virtual oscilloscope
```

The exact 136 dB value is defined **at the microphone** using the standard
20 µPa SPL reference, which is about 126.191468896 Pa RMS. It is a simulation
qualification input, not a recommendation for a real sound exposure.

The structural mode used for the qualification block is also explicit test data;
Rexx-tronics/Physics do not infer universal acoustic properties merely from the
word "steel".


## Reciprocal electromechanics — dev11

Physics World dev8 introduced the ideal reciprocal linear and rotary transducers retained by the dev10 peer. Rexx-tronics
now consumes that boundary without moving winding resistance, inductance, switching
or terminal topology into Physics.

The electrical image of the ideal converter is `PhysicsBackEmfSource`; it is placed
in series with ordinary Rexx-tronics winding components. `PhysicsElectromechanicalDriveBridge`
turns the solved converter current into Physics `ElectricalDriveObservation` evidence.
`QuasiStaticElectromechanicalCoupler` performs an explicit staggered loop:

```text
electrical solve including present back EMF
        -> solved converter current
        -> Physics force/torque
        -> mechanics step
        -> new velocity/angular velocity
        -> Physics reciprocal back EMF
        -> next electrical solve
```

Qualification includes both a linear voice-coil-style actuator and a rotary motor.
For the rotary fixture, a 3 V source, 1 ohm winding resistance and 0.5 N*m/A
converter begin at 3 A; after 200 ms the rotor is at 0.29625 rad/s, back EMF is
0.148125 V and current has fallen to 2.851875 A. Conversion power closure is
checked against Physics' reciprocal `tau*omega = e*i` evidence.

The dev11 coupler remains intentionally quasi-static on the electrical side. Dev12 adds a separate persistent transient coupler for R-L/C history rather than changing the meaning of the quasi-static API.

## BJT and display foundation — dev15

`RexxTronicsSemiconductors.cls` adds `BipolarJunctionTransistor`,
`NPNTransistor` and `PNPTransistor`.  The compact model is deliberately
piecewise-linear and inspectable: `CUTOFF`, `ACTIVE`, and `SATURATED` are
explicit operating regions.  Forward-active collector current is controlled by
the base-emitter branch through an MNA voltage-controlled current source;
saturation is an explicit finite `Vce(sat)` / resistance branch.  Parameters are
qualification defaults until replaced by exact part-number definitions.

`RexxTronicsDisplays.cls` adds an electrically solved seven-segment display.
Each segment is its own protected LED branch to a common terminal and therefore
contributes real current and power to the surrounding circuit.  `displayedDigit`
is derived from the seven solved segment states; it is not an independently
assigned UI value.

The source-backed Project 14 fixtures reproduce the manual's separate PNP and
NPN demonstration schematics, including their stacked positive and negative
rails.  Project 15 ties all seven display segment inputs to +9 V and uses the
NPN transistor as the low-side common switch, so pressing S1 produces a solved
`8`.  The manual identifies built-in display protection resistors but not their
value; the fixture's 1 kOhm segment resistance is therefore explicit
qualification data rather than a claim about the historical display.

## Powered digital logic — dev16

`RexxTronicsLogic.cls` introduces the first supply-aware logic-IC layer.
`IC74HC00` and `IC74HC02` are quad two-input NAND/NOR packages with the real
14-pin package topology used by the reference kit manuals.  Their inputs are
interpreted from solved voltages relative to VCC/GND; their outputs are finite
electrical drive paths to the package rails rather than ideal Boolean values.

The initial `HCLogicProfile` makes VIL/VIH fractions, minimum supply, input/high-Z
resistance, HIGH/LOW output resistance and propagation delay explicit.  These are
qualification defaults until an exact manufacturer/part-number definition replaces
them.  Voltages between VIL and VIH remain `UNDEFINED`; an unpowered package
releases its output as `HIGH_Z` rather than inventing a logic value.

Propagation delay is on authoritative simulation time.  The transient solver now
splits a nominal integration interval at scheduler events, so an input edge at
100 ns plus an 8 ns configured delay produces an electrical solve at exactly
108 ns even if the caller requested 50 ns nominal steps.

```text
solved input voltage
    -> LOW / HIGH / UNDEFINED
    -> NAND/NOR function
    -> scheduled propagation event
    -> finite output driver changes state
    -> MNA solves the loaded output voltage
```

## Qualification

Default electrical suite:

```sh
./run_tests.sh
```

Physics peer integration:

```sh
./run_physics_tests.sh
```

Focused Maths/Physics optics peer checks:

```sh
./run_peer_optics_tests.sh
```

The dev19 optoelectronic round trip also has an executable example at
`examples/catalog_laser_physics_photodiode.rex`; it requires Common Parts dev10
and Materials dev5 on `REXX_PATH` in addition to the pinned Physics dependencies.

Optional catalogue integration (set `OOREXX_PARTS_ROOT`, `OOREXX_MATERIALS_ROOT`, and `OOREXX_MANUFACTURING_ROOT`):

```sh
./run_catalog_integration_tests.sh
./run_peer_catalog_tests.sh
```

The supplied Common Parts dev10 archive is consumed without modification. Its complete upstream peer suite is not claimed passing under r13196 because the supplied archive contains known peer-side defects documented in `DEPENDENCIES.md`; Rexx-tronics runs its own mixed-catalogue tests plus unaffected peer fixtures instead.

The pinned Physics dev16 package remains unmodified. Rexx-tronics runs its focused optical, acoustic, thermal, electromechanical, fracture/electrical, free-surface/electrical and rotating-vibration/electrical integration surfaces against that exact tree. Physics dev16 additionally owns rotating-machinery imbalance/bearing/friction models and modal vibration/contact-friction excitation; Rexx-tronics consumes those only through explicit electrical transducers. The peer package retains its own supplied validation evidence; Rexx-tronics does not relabel the entire peer suite as freshly rerun.

## Pinned qualification dependencies

- Units v0.1-dev4 — `b0916df3d8b68f1681f219e0e8770e490a6f7c00165cc5959b84d14354d4fa46`
- Maths v0.8 — `a28fdc39d375b5fa871fd229ee30ddcf2cdc3f2ee0c4e65861ad4907876d0793`
- Physics World v0.1-dev16 — `d6c31e80cb34e1fbfa83c332d14a7fec25d848b2ad2683b892c29bbf56d22a87`
- ooRexx 5.3.0 r13196 Internal Test Version

### New in dev18

Dev18 consumes Common Parts v0.1-dev7 and Materials v0.1-dev4 as external peers and Physics World v0.1-dev14 as the pinned physical-law peer. Mixed part catalogues are projected selectively: the 13 supported electrical starter definitions become Rexx-tronics bindings while unsupported mechanical/manufacturing definitions remain retained explicitly.

`RexxTronicsCatalogMotorFactory` binds a Common Parts `DC_MOTOR` identity to ordinary Rexx-tronics winding R/optional L/back-EMF components and Physics reciprocal rotary electromechanics. The generic 6 V motor qualification derives only an effective stalled resistance of 3 ohm from catalogue nominal voltage/stall current; its `K=0.05 N*m/A` and `L=10 mH` remain explicit qualification inputs. At 200 ms the fixture resolves about 1.96819 A, 1.95124 rad/s and 0.09756 V back EMF.

`LinearVibrationVoltagePickup` turns Physics dev16 modal displacement into an explicitly calibrated electrical voltage. The qualification Physics mode is 50 Hz and the ordinary Rexx-tronics virtual oscilloscope measures 50 Hz.

Dev18 also fixes an internal time-unit bug in multi-domain `runFor` helpers: scheduler picoseconds are converted back into typed seconds before calling public step APIs. Dedicated motor and free-surface regressions prove 5 ms and 3 ms runs advance exactly 5 and 3 one-millisecond partitions.

### New in dev14

Dev14 consumes Physics World dev10.1's merged 2-D free-surface plus fracture authority. `PhysicsFreeSurfaceDepthProbe2D` samples the authoritative `RectangularTankSlosh2D` state; `LinearLiquidLevelTransducer` turns that physical depth into a real two-terminal electrical source only through an explicit calibration; `FreeSurfaceElectricalCoupler2D` advances Physics and the persistent electrical solver to the same simulation-time endpoint.

The qualification drives a rectangular tank diagonally, reads two opposite corner cells, and watches the resulting two electrical level-sensor channels on the ordinary Rexx-tronics virtual oscilloscope. No hydrostatic/free-surface approximation is duplicated in Rexx-tronics.

Dev14 also fixes a method-boundary precision leak in MNA stamping. High-precision Units quantities now remain high precision through matrix/RHS accumulation and resistor current calculation rather than falling back to ooRexx's default activation precision.

### New in dev13

Dev13 adopts Physics World v0.1-dev10's explicit brittle-fracture evidence and topology without copying its fracture laws. `PhysicsFractureConductor` lets a Physics `DeformableLink` be the physical authority behind an energized two-terminal electrical path. When Physics leaves the link intact, the configured conductor resistance is stamped normally; when Physics fractures that exact link, Rexx-tronics opens the internal path and the next electrical solution reflects the loss of continuity.

`FractureElectricalCoupler` demonstrates a contact-driven failure without an electrical damage heuristic: an ordinary Physics plane impact produces compression, Physics subsequently emits a `COMPRESSION` fracture event and splits the deformable body, then the powered 5 V / 1 kΩ electrical path falls from about 4.99995 mA to approximately 5 pA at the next common simulation-time endpoint.

The bridge retains fracture time, stress, criterion and energy evidence. It does not claim arcing, strain-dependent resistance, Joule-heating fracture, electromigration or fracture-generated acoustics.

### New in dev12

Dev12 makes transient electrical state persistent across externally partitioned simulation. `Circuit~newTransientStepper(clock)` allows one R/L/C timestep at a time without reinitializing capacitor or inductor history, and `TransientElectromechanicalCoupler` uses that facility to couple real winding inductance to Physics World reciprocal motor/voice-coil mechanics and back EMF.

Physics World is rebased to the exact user-supplied dev9 tree. Its new continuous driven-acoustic and lumped-thermal surfaces are consumed without copying their physics: the loudspeaker fixture generates pressure from actual resolved diaphragm motion, and `ElectricalDissipationThermalBridge` projects explicit positive electrical dissipation into a Physics `ThermalNode`.

Dev12 also adds a genuinely electrical regulator-stability experiment. `FeedbackLinearRegulator` has a finite VIN-to-VOUT pass path plus explicit three-pole internal control state; `COUT` is an ordinary Rexx-tronics `Capacitor`. The model never checks whether a capacitor exists and never declares all capacitor-less regulators unstable. In the qualification profile, a high loop gain oscillates after a load step when `COUT=0`, while 100 uF damps the same loop. A lower-gain no-Cout profile stays settled, demonstrating that the behavior comes from the configured loop dynamics rather than a hard-coded missing-cap rule.

```text
Vin -> finite regulator pass element -> OUT -> load
                                  |
                                  +-> optional real COUT -> GND

OUT -> feedback error -> pole 1 -> pole 2 -> pole 3 -> pass conductance
```

Exact regulator part definitions should supply target voltage, pass limits, loop gain/poles and any datasheet-required output-network constraints.

## dev22 electric-guitar path

The electric-guitar build is now a first executable application of the reusable electromechanical/electrical boundaries. `RexxTronicsGuitar.cls` adds magnetic-flux-to-EMF pickup transduction plus a passive pickup/load response model covering winding R/L/C, volume/tone controls, tone capacitor, cable capacitance and amplifier input loading. Physics remains authoritative for string motion and magnetic-field geometry. See `GUITAR_INTEGRATION.md`.

### dev23 guitar spatial transduction

The electric-guitar path now has a bounded ideal-string spatial reference for pickup-placement design and finite pickup-aperture effects, plus a three-position pickup selector.  Coupled simulations still obtain authoritative string/magnetic state from Physics World; Rexx-tronics owns the electrical transducer and circuit response.

### dev24 guitar loaded network

The guitar path now includes a complex two-node nodal network for real pickup selector loading, both halves of the volume pot, tone branch, cable capacitance and amplifier input impedance. The earlier ideal selector/divider objects remain useful bounded references; `GuitarLoadedNetwork` is the loaded electrical path.

### dev25 instrumentation

Rexx-tronics now includes a renderer-neutral finite-impedance `VoltageMeter` with damped movement state. The same component model can instrument a millivolt guitar bench or, with appropriate range/transduction, a high-voltage virtual control room. The meter electrically loads the observed circuit and its needle position/velocity participate in freeze/restore.

### dev28 journal-aware intention experiments

Rexx-tronics intentions can now discover a shared `StateOfNationController` and propose READY-gated `CHECKPOINT` / `REWIND` experiment steps. Native checkpoint objects are retained through the plan and observation path, enabling reversible experiments without inventing a Rexx-tronics-specific rewind controller.
