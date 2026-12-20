# dev33

Add typed voltage comparison with explicit experiment-context checks and rejection tests.

# dev31

Add offline autobuild qualification entry point and integration manifest. Retain dev30 RUN and journal behaviour.

# Changelog

## 0.1-dev20

- Rebases the pinned Physics peer to exact user-supplied **Physics World v0.1-dev16** (archive SHA-256 `d6c31e80cb34e1fbfa83c332d14a7fec25d848b2ad2683b892c29bbf56d22a87`) while retaining Maths v0.8 and Units v0.1-dev4.
- Advances optional catalogue peers to **Common Parts v0.1-dev10** (`c40143bbc84fe199d91518396fe44249ea74cb08a102b1943b90581a4f9a3b79`) and **Materials v0.1-dev5** (`b8ca79da3bf72785ed0929e5d5f559bd4f3697c32736cdbc7b181f0dd21f37ee`), retaining Physical Manufacturing v0.1-dev2 externally.
- Adds `RexxTronicsOptoelectronics.cls`: explicit current/optical-power calibration points/curves, `CalibratedLaserDiode`, typed `OpticalPowerObservation`, and `PhotodiodeCurrentSensor` with caller-supplied A/W responsivity.
- Adds `RexxTronicsCatalogLaserFactory`: a Common Parts `LASER_DIODE` can be bound only when the caller supplies the missing electrical slope resistance and a calibrated emission curve containing the catalogue's reference current/output point.  The catalogue's third terminal is not guessed into a monitor-photodiode pinout.
- Adds `PhysicsCollimatedLaserAdapter`: Physics owns central-ray reflection/refraction/occlusion/transmission; Rexx-tronics multiplies that transmission by solved emitted optical watts and an explicit capture fraction.  Finite Gaussian-beam diameter/divergence and aperture integration are not claimed.
- Adds end-to-end qualification at the catalogue reference point: 30 mA electrical drive -> 5 mW emitted -> 5 mW received on an unobstructed full-capture qualification path -> 2 mA from an explicit 0.4 A/W detector -> 2 V across 1 kohm.  Inserting an opaque Physics body reduces received power and detector output to zero.
- Adds fail-closed wavelength agreement between the electrical laser source and Physics optical probe.
- Materials dev5 resolves the laser's `GAAS-GENERIC`, `CU-ALLOY-GENERIC`, `OPTICAL-GLASS-GENERIC` and anodized-aluminium optomechanical references without copying material data into Rexx-tronics.
- Fresh qualification passes the complete Rexx-tronics default suite, complete focused Rexx-tronics/Physics integration suite, Maths/optics peer suite, dev19 catalogue-integration suite, Materials dev5 supplied suite, selected unaffected Parts dev10 fixtures including laser/rugby/assembly coverage, all five Physical Manufacturing dev2 tests, Physics dev16 aerodynamic/spectral focused fixtures, the exact Physics dev16 manifest, and `rexxc` compilation of all 25 Rexx-tronics plus 21 Physics source modules.
- Fixes `run_peer_optics_tests.sh` to invoke the non-executable sibling test script through `sh`, so archive/file-mode differences do not cause a false permission failure.
- The full supplied Parts dev10 suite is **not** claimed passing.  The peer archive remains unmodified and still exposes upstream/stale-fixture boundaries including `metricBolt` using `g` before construction, invalid `::attribute stateRef get set` syntax under r13196, the stale legacy-material assertion, an older `metricBolt` call shape in `test_grok_dev5_extension`, and a parameterised-family path that requests `POISSON_RATIO` absent from the selected `STEEL-8.8-REFERENCE`.

## 0.1-dev18

- Rebased the pinned Physics peer to exact user-supplied **Physics World v0.1-dev14** (SHA-256 `7a8b966890073ed4017310c16b7621fa3a7ab78d87018e18fd6dfe78540bc9c8`) and optional catalogue peers to **Common Parts v0.1-dev7** (`7909f4187ee09aa19f9eb7dda2495d33b4c359a378351057fce0a60d6d07f890`) and **Materials v0.1-dev4** (`adbf99e1cfc21d12e06ea03eba1d4f05e331f3d28f04c3a4583aedf20392feea`), retaining Physical Manufacturing v0.1-dev2, Maths v0.8 and Units v0.1-dev4.
- Extended `RexxTronicsParts.cls` for mixed catalogues. `RexxTronicsCatalogProjection` retains both electrically projected bindings and unsupported definitions; the 13 supported electrical starter definitions can be projected without traversing unrelated mechanical/manufacturing parts.
- Extended Materials integration to resolve exact Materials dev4 IDs first, added all-role binding/unresolved-role reporting, and kept legacy `electrolytic` unresolved instead of inventing a dielectric identity. The explicit legacy `copper-alloy` token maps only to Materials `CU-ALLOY-GENERIC`, never to C110 copper.
- Added `RexxTronicsMotors.cls`. A Common Parts `DC_MOTOR` definition can drive ordinary winding R/optional L/back-EMF components plus Physics reciprocal rotary electromechanics while retaining exact part identity. Effective stalled armature resistance may be explicitly derived from nominal voltage/stall current with provenance; motor constant and winding inductance are not guessed.
- Hardened the catalog-motor boundary so the supplied electromechanical object must expose both reciprocal back-EMF and drive methods; a dedicated fail-closed regression rejects unrelated objects.
- Added `RexxTronicsVibration.cls` with a Physics modal-displacement -> calibrated electrical-voltage pickup and shared-time vibration/electrical coupler. A 50 Hz Physics mode is measured as 50 Hz by the Rexx-tronics scope.
- Fixed a real duration-unit defect in electromechanical/free-surface `runFor`: integer-picosecond scheduler counts are now converted back to typed seconds before calling step APIs, preventing raw picoseconds from being interpreted as seconds. Added direct regressions.
- Freshly passes the complete Rexx-tronics default suite, focused Physics integration suite, catalog integration suite, Materials dev4 supplied tests, selected unaffected Common Parts dev7 peer tests, and all five Physical Manufacturing dev2 tests.
- The supplied Common Parts dev7 full peer suite is **not** claimed passing: the archive contains an upstream `metricBolt` uninitialized-local defect, a stale legacy-material assertion, and `ManufacturedPartProjection.cls` syntax rejected by ooRexx 5.3.0 r13196. Rexx-tronics does not patch those peer sources.

## 0.1-dev17

- Added optional, non-embedded integration with **ooRexx Common Parts v0.1-dev2**, **ooRexx Materials v0.1-dev1**, and **ooRexx Physical Manufacturing v0.1-dev2**. Their catalogues remain independently versioned authorities rather than becoming Rexx-tronics data.
- Added `RexxTronicsParts.cls`: `RexxTronicsPartBinding` retains exact Common Parts identity/provenance while `RexxTronicsPartsBridge` projects all 13 starter-bench definitions into authoritative Rexx-tronics behaviour. Supported families now include R/C/diode/Zener/LED/L/potentiometer/SPST/BJT/seven-segment display.
- Normalizes the Common Parts dev2 `1 mOhm` switch-model spelling to Units dev4's `mohm` parser token only at the consumer boundary; the catalogue definition remains unchanged.
- Added `RexxTronicsMaterials.cls` with explicit fail-closed part-material role resolution and `MaterialResistiveConductor`. The latter derives resistance from Materials `ELECTRICAL_RESISTIVITY` plus typed geometry rather than carrying a duplicate resistivity table.
- Added copper reference qualification: 1 m length at 1 mm^2 cross-section resolves to 0.0168 ohm and carries 10 A under a 0.168 V qualification source. No temperature coefficient is invented.
- Added `RexxTronicsManufacturing.cls`: an electrical binding and Physical Manufacturing projection must retain the same Common Parts `PartDefinition` object and instance id. Machine dynamics remain owned by Physical Manufacturing.
- Added optional integration/peer qualification scripts and examples. Common Parts dev2's five tests, Materials dev1's core catalogue test, Physical Manufacturing dev2's five tests, Rexx-tronics' complete default suite, the three new cross-catalogue fixtures, and `rexxc` compilation of all 22 Rexx-tronics source modules pass under ooRexx 5.3.0 r13196.
- Retains dev16 powered 74HC00/74HC02 logic and the exact event-partition propagation boundary.

## 0.1-dev16

- Added `RexxTronicsLogic.cls` with powered, electrically embedded 74HC-family logic rather than instantaneous Boolean-only objects.
- Added `IC74HC00` quad NAND and `IC74HC02` quad NOR packages with the historical kit/manual 14-pin package maps, real VCC/GND pins, high-impedance inputs, supply-relative input thresholds, explicit undefined input band, unpowered/high-Z output state, and finite output resistance.
- Added `HCLogicProfile` so thresholds, output resistance, input leakage/high-Z resistance and propagation delay are explicit replaceable parameters; defaults are qualification values, not manufacturer claims.
- Added exact simulation-time propagation evidence. `LogicTransitionEvidence` records the output-state transition and cause; inertial generation fencing prevents an obsolete pending edge from committing after the input has changed again.
- `SimulationClock~nextEventPs` and the persistent transient stepper now split a nominal integration interval at scheduled event timestamps. A NAND input edge at 100 ns with 8 ns configured delay therefore solves the output transition at 108 ns even when the caller requested 50 ns electrical steps.
- Added mutable `DCVoltageSource~setVoltage`, used by electrically real logic stimuli and useful for future programmable-I/O modelling.
- Added 74HC00/74HC02 truth-table, pinout, finite-drive, undefined-band, unpowered high-Z and propagation-delay qualification.
- Fresh default Rexx-tronics and focused Physics integration suites pass after the event-partition change.

## 0.1-dev15

- Added `DCStampContext~stampVCCS` as an explicit MNA controlled-source primitive.
- Added polarity-symmetric compact `BipolarJunctionTransistor`, `NPNTransistor`, and `PNPTransistor` models with explicit CUTOFF / ACTIVE / SATURATED regions, signed base/collector/emitter currents, and power accounting.
- Saturation region selection compares requested beta-driven collector current with the finite saturation branch/load capacity, avoiding ACTIVE/SATURATED nonlinear iteration chatter.
- Added electrically solved common-cathode/common-anode `SevenSegmentDisplay` with seven protected LED branches, per-segment current/state, total power, and digit decoding from solved currents.
- Added source-backed Maxitronix 500-in-1 Project 14 PNP/NPN schematic fixtures and Project 15 transistor-switch/display fixture.
- Project 15 derives digit `8` from seven conducting electrical segment branches; the unknown historical built-in resistor value remains explicit qualification data rather than an invented part specification.
- Default and focused Physics integration suites remain passing.


## 0.1-dev14

- Rebased the optional Physics peer from the earlier fracture-only dev10 line to the exact user-supplied **Physics World v0.1-dev10.1** reconciliation archive (SHA-256 `936737a18d2c96a627e86d322b3dbf6bda06134a2410fc7eafb58c750cf6cc3c`), retaining both `FreeSurfaceFluids2D.cls` and `Fracture.cls` unchanged.
- Added `RexxTronicsFluids.cls` with `FreeSurfaceDepthObservation`, `PhysicsFreeSurfaceDepthProbe2D`, `LinearLiquidLevelTransducer`, `FreeSurfaceDepthSensorBinding`, and `FreeSurfaceElectricalCoupler2D`. Physics owns the liquid surface; Rexx-tronics owns only the explicit depth-to-voltage calibration and electrical network.
- Added a 2-D slosh -> two physical level probes -> two electrical voltage channels -> virtual oscilloscope qualification. A 0.6 m x 0.4 m tank driven diagonally for 90 ms resolves corner depths of about 0.1770717 m and 0.1254843 m, producing about 3.17679 V and 1.88711 V from the explicit 5–25 cm / 0–5 V qualification calibration.
- Uses the persistent transient stepper for the fluid/electrical partition, so capacitor/inductor history remains available and Physics/electrical endpoints share the same simulation time.
- Fixed a real high-precision MNA boundary leak: `DCStampContext` matrix/RHS accumulation now establishes 50-digit working precision, and resistor solved-current calculation does the same. A 3.1697464752475247524752475247524752475 V source now survives through the electrical solve and 1 kOhm branch-current calculation without collapsing to default method precision.
- Hardened the sine-source scope regression against exact-threshold endpoint sensitivity exposed by the precision repair by acquiring slightly beyond the second complete crossing rather than relying on a numerically exact final midline sample.
- Freshly passes the complete Rexx-tronics default suite and complete focused Physics peer-integration suite, including the new 2-D slosh/electrical test. `rexxc` passes all 16 Rexx-tronics and all 15 Physics dev10.1 source modules. The exact Physics manifest passes; all four fracture-authority fixtures and direct 2-D mass/forcing fixtures were also rerun successfully.
- Does not claim that a generic level sensor has the supplied linear calibration; exact part-number definitions must provide real transfer curves/limits. Nor does Rexx-tronics reproduce Physics hydrostatics/free-surface evolution.

## 0.1-dev13

- Rebases the pinned Physics peer from v0.1-dev9 to the exact user-supplied Physics World v0.1-dev10 archive (SHA-256 `7d3e0c1974a8f474b17a388132d45ee2e86199be6567a8711240efc8c1db92d4`) while retaining Maths v0.8 and Units v0.1-dev4 authorities.
- Adds `RexxTronicsFracture.cls` and `PhysicsFractureConductor`: one Physics `DeformableLink` can now be the physical authority behind an ordinary two-terminal electrical conductor.
- Keeps fracture causality in Physics. Rexx-tronics never applies an impact-damage heuristic; it opens the electrical path only after the exact linked Physics load path reports `broken`.
- Retains Physics `FractureEvent` evidence including simulation time, criterion, stress, released elastic energy and unresolved released energy at the electrical boundary.
- Adds `FractureElectricalCoupler`, which advances Physics deformation/contact first and the persistent electrical transient solver to the same partition endpoint, preserving the shared simulation-time contract.
- Adds direct tensile-fracture qualification: an energized 5 V / 1 kΩ path falls from about 4.99995 mA to ~5 pA when Physics breaks the conductor; post-fracture Physics topology contains two fragments.
- Adds contact -> compression -> fracture -> open-circuit qualification: the first 1 ms partition creates only the Physics contact impulse; the second 0.1 ms partition fractures by the configured `COMPRESSION` criterion at Physics time 1 ms, and the electrical solution at 1.1 ms loses load current.
- Explicitly does not claim arcing, air-gap breakdown, strain-dependent resistance, electrically/thermally driven fracture, electromigration or fracture-generated acoustics.
- Freshly passes the Rexx-tronics default suite, focused Physics integration suite, all four Physics dev10 fracture authority fixtures, and `rexxc` compilation of all 15 Rexx-tronics and all 14 Physics source modules.

## 0.1-dev12

- Rebases the optional Physics peer to the exact user-supplied Physics World v0.1-dev9 tree (archive SHA-256 `89b83dee9fda3566291ac41b4a097db1ce3afbc318c3daf47762b346b8c0e5bd`) while retaining Maths v0.8 and Units v0.1-dev4 as external authorities.
- Adds persistent `TransientSolver` operation through `begin`, `step`, `advance`, retained `lastSolution`, and accumulated `TransientResult`; dynamic component history is initialized once rather than per partition.
- Adds `Circuit~newTransientStepper(clock)` as the public history-preserving electrical co-simulation boundary while preserving the existing one-shot `simulateTransient` API.
- Adds `TransientElectromechanicalCoupler` and `TransientElectromechanicalCouplingStep`, interleaving a persistent backward-Euler electrical partition with Physics mechanics and reciprocal back EMF.
- Adds full R-L motor qualification: a 3 V source, 1 ohm winding resistance and 0.1 H winding inductance ramp current continuously rather than jumping to the DC value; reciprocal back EMF is retained across all partitions.
- Adds `RexxTronicsThermal.cls` using Physics dev9 `ThermalNode`/`ThermalPowerObservation`; electrical dissipation becomes heat only through an explicit `ElectricalDissipationThermalBridge`. Negative electrical power is never silently reclassified as heat.
- Adds an end-to-end electrical loudspeaker fixture using the real winding R/L plus reciprocal voice-coil mechanics, Physics dev9 `RigidRadiatingPatch`/`ContinuousMechanicalAcousticRenderer`, a Rexx-tronics microphone, and the virtual oscilloscope. Pressure is generated from resolved diaphragm motion, not from an electrical-current-to-pressure shortcut.
- Adds `FeedbackLinearRegulator`, a finite VIN->VOUT pass path with explicit three-pole control-loop state. It is not an ideal voltage clamp and it does not inspect the circuit for a capacitor or hard-code a no-Cout failure.
- Adds the missing-output-capacitor qualification. For one explicit high-loop-gain test profile, a 100 ohm -> 50 ohm load step produces 7.592 Vpp late oscillation with `Cout=0`; adding a real 100 uF electrical capacitor reduces late ripple to about 0.000742 Vpp and settles near 4.941 V. A lower-gain control profile remains stable with `Cout=0`, proving instability is model-derived rather than triggered by capacitor absence.
- Adds the regulator/capacitor experiment as an ordinary electrical transient and oscilloscope fixture; exact regulator part-number definitions are expected to supply loop poles/gain/output-stage parameters from datasheet evidence.
- Retains the dev11 quasi-static electromechanical coupler for memoryless/DC use; dev12 does not mislabel the persistent staggered coupler as a fully implicit iterative multi-domain solve.

## 0.1-dev11

- Rebased the optional Physics peer from v0.1-dev6 to the user-supplied Physics World v0.1-dev8, preserving Maths v0.8 and Units v0.1-dev4 authorities.
- Added `RexxTronicsElectromechanics.cls` and a reciprocal Physics back-EMF electrical source.
- Added typed electrical-drive bridging into Physics dev8 linear and rotary electromechanical transducers.
- Added an explicit quasi-static staggered electrical/mechanical coupling step: solve current/back-EMF state, apply force/torque, advance mechanics, then re-solve with new back EMF.
- Kept winding resistance and electrical loss in Rexx-tronics rather than hiding them inside Physics; preserved Physics conversion/mechanical power evidence.
- Added linear voice-coil-style and rotary motor feedback qualifications. The rotary fixture falls from 3 A at rest to 2.851875 A after 200 ms as 0.148125 V reciprocal back EMF develops.
- Explicitly did not claim coupled winding-inductance history in the quasi-static stepper; full R-L electromechanical co-simulation required a persistent transient stepper.
- Pinned Physics dev8 unchanged at SHA-256 `08f6a7c40b27c8b0612df7e5e8ec5def8369725a0379e4aaec9aea5610121c07`.

## 0.1-dev10

- rebased the pinned shared unit authority to unmodified ooRexx Units v0.1-dev4;
- rebased the optional Physics peer to unmodified ooRexx Physics World v0.1-dev6;
- added `RexxTronicsAcoustics.cls`;
- added `LinearMicrophoneTransducer`, a deliberately explicit ideal flat pressure-to-voltage qualification model with typed V/Pa sensitivity, DC bias, optional output rails, and LINEAR/HOLD interpolation over Physics pressure samples;
- made the microphone a real two-terminal electrical component that can stamp a time-varying voltage source into transient MNA;
- added Physics -> microphone -> virtual oscilloscope qualification at exactly 136 dB SPL (pressure specified at the microphone);
- added 1 kg finite-contact box impact -> structural mode -> acoustic pressure -> electrical microphone -> scope qualification using Physics dev6 ContactDynamics and MechanicalAcoustics;
- added a combined block-impact + 136 dB / 1 kHz acoustic-pressure -> microphone -> oscilloscope regression;
- retained simulation-time authority: Physics sample time is projected to the existing integer-picosecond timeline and wall-clock time does not affect the acquired waveform.

## 0.1-dev7

- Rebased the pinned, unmodified shared Units dependency to user-supplied `oorexx_units_v0.1-dev3`.
- Qualified dev3 engineering scales numerically, including micro/milli/kilo electrical units and GHz plus Unicode micro input aliases supported by Units.
- Kept upstream Units dev3 packaging/version observations documented rather than forking the dependency.
- Added `LightResistancePoint` and `LightResistanceCurve` for explicit, datasheet-driven illuminance-to-resistance characteristics with fail-closed extrapolation by default.
- Added `IlluminanceObservation` carrying physical input, simulation time, source and causal provenance.
- Added `PhotoResistor`, converting Physics/environment observations into ordinary electrical resistance and supporting scheduled illuminance changes on `SimulationClock`.
- Added DC and transient qualification proving the same photoresistor circuit changes from 2.5 V at 100 lx to 0.454545... V at 1000 lx at an exact scheduled 2 ms simulation-time boundary.
- Fixed the stale `RexxTronicsBuild~RELEASE` constant to `0.1-dev7`.
- Retained all dev6 nonlinear semiconductor, kit-project, timing, aliasing, RLC, switching and Units qualifications.

## 0.1-dev6

- Added bounded nonlinear operating-region iteration to both DC and transient MNA solves.
- Added `Diode` with deterministic OFF/FORWARD piecewise-linear behaviour and observable current, power, voltage drop and state.
- Added optional reverse-breakdown region and `ZenerDiode` convenience type.
- Added `LED` electrical model with explicit light-current threshold plus optional radiant-efficiency and wavelength metadata for the Physics boundary; unspecified optical efficiency remains unknown rather than invented.
- Ensured transient nonlinear trials do not advance capacitor/inductor history until the timestep has converged.
- Added forward/reverse diode, zener-breakdown and nonlinear LED transient qualification.
- Added `RexxTronicsKits.cls` and the first source-backed project fixture: Maxitronix 500-in-1 Hardware Entry Course Project 7, LIGHT TELEGRAPH (3 V source, 270 ohm resistor, LED and S1 key).
- Added executable Project 7 example and closed/open-key behaviour qualification.
- Retained all dev5 Units, timing, aliasing, topology, DC, controls, RC and RL qualification.

## 0.1-dev5

- Rebased the shared quantity authority from `oorexx_units_v0.1-dev1` to user-supplied `oorexx_units_v0.1-dev2` without forking it.
- Confirmed Units dev2 closes the high-precision scalar leakage observed during dev4 integration; 50-digit quantity construction now survives the Units boundary unchanged.
- Added Rexx-tronics acceptance of parseable textual quantities at typed electrical boundaries, for example `4.7 kΩ`, `250 mV`, `220 nF`, `10 mH`, `5 V` and `2 ms` where the shared Units parser recognizes the unit token.
- Added validated quantity reconstruction from the Units `oorexx.units.quantity/0.1` metadata schema for persistence and Physics/cross-library exchange.
- Added ideal `Inductor` with quantity-valued inductance/current/power/stored-energy observations.
- Added DC ideal-short inductor stamping with observable branch current.
- Added backward-Euler transient inductor companion model with explicit initial current and retained current state.
- Added RL step-response qualification and example using typed/textual Units inputs.
- Retained every dev4 timing, aliasing, topology, DC, controls, RC transient and mixed-unit qualification.

## 0.1-dev4

- Adopted `oorexx_units_v0.1-dev1` as the shared Units/Quantity authority.
- Added `RexxTronicsUnits` boundary adapter; dimensional validation occurs before canonical numeric values enter the solver.
- Added UnitQuantity input support for voltage/current sources, resistors, variable resistors, potentiometers, switches, capacitors, oscillator frequency/levels, simulation time and oscilloscope acquisition.
- Added quantity-valued DC/transient result accessors and quantity-valued component/instrument observations.
- Added direct time-quantity projection to the integer-picosecond simulation timeline with fail-closed sub-picosecond handling.
- Added mixed-unit qualification covering mV/V, kohm/Mohm, mA/A, uF/F, kHz/Hz, ms/us and percent/dimensionless values.
- Added fail-closed regression proving that a voltage quantity cannot be supplied as a resistance.
- Pinned an unmodified Units v0.1-dev1 qualification snapshot under `deps/`, while preserving Units as a separate shared authority.
- Documented an upstream Units v0.1-dev1 scalar-precision observation rather than locally forking the shared dependency.
- Retained all dev3 timing, aliasing, topology, DC, control and transient qualifications.

## 0.1-dev3

- Added fixed-step transient solver using the existing MNA topology.
- Added backward-Euler capacitor companion model and explicit capacitor initial voltage.
- Added `StepVoltageSource` for deterministic transient excitation.
- Added `VariableResistor` with normalized 0..1 position and bounded resistance.
- Added three-terminal `Potentiometer` with normalized wiper position.
- Added open/closed `Switch` with both solver and topology semantics.
- Added `TransientResult`, time-indexed solution points, voltage/current interpolation, and signal projection.
- Extended `VirtualOscilloscope` with generic `acquireSignal()` so transient and event-driven signals share one simulation-time instrument model.
- Integrated transient stepping with `SimulationClock`, allowing scheduled component events to affect subsequent electrical solutions.
- Documented the Physics-library boundary: non-electrical propagation stays outside Rexx-tronics; exchanged quantities must preserve simulation time and causal provenance.
- Retained all dev2 DC/topology and dev1 timing/aliasing qualifications.


## 0.1-dev8

- pinned the user-supplied ooRexx Physics World v0.1-dev4 as an optional, unmodified peer snapshot;
- added `RexxTronicsPhysical.cls` with data-driven electrical-power -> luminous-intensity transfer and `PhotometricLamp`;
- added `RexxTronicsPhysics.cls` implementing the concrete Physics `OpticalBeamProbe` -> typed illuminance observation boundary;
- Physics sampling scheduled for a future simulation instant occurs at event execution time, so changed world geometry is observed rather than precomputed;
- added retained physical provenance/evidence to `IlluminanceObservation` and `PhotoResistor`;
- added ordinary qualification for the electrical->photometric transducer and provenance retention;
- added optional end-to-end Physics optical round-trip qualification;
- documented the current central-ray + exact rectangular-photometry scope without claiming full aperture/spectral integration.

## 0.1-dev9

- Pins the user-supplied ooRexx Maths v0.8 tree unchanged under `deps/` for reproducible Physics qualification.
- `run_physics_tests.sh` is now self-contained by default; `REXXTRONICS_MATHS_ROOT` / `MATHS_REXX` can still override the pinned qualification copy.
- Executes the previously pending real Physics World optical round-trip against Maths v0.8.
- Adds scheduled Physics sampling qualification: geometry may change earlier on the same `SimulationClock`, and the optical observation is sampled at the scheduled instant rather than precomputed at schedule time.
- Adds `run_peer_optics_tests.sh` for focused Maths 3-D + Physics optical peer qualification without conflating the Rexx-tronics adapter test with the full Physics mechanics/acoustics suite.
- Repairs a scheduler defect exposed by the new peer test: `Array~remove()` left sparse indexes, so a second queued event could be skipped/nil-dereferenced. `SimulationClock` now compacts its queue deterministically after dispatch and retains sequence ordering for equal timestamps.
- Adds a three-event scheduler regression covering out-of-order insertion and equal-time ordering.
## v0.1-dev20
- Added coherent Rexx-tronics transient freeze/restore checkpoints aligned with Physics World's continuation-state model.
- Checkpoints bind SimulationClock state, pending event queue, transient solver continuation, circuit component inventory/schema/kind, capacitor history, inductor history, 74HC logic state, and feedback-regulator control state.
- Restore validates the complete component inventory and checkpoint schemas before mutating live component state.
- Added deterministic continuation qualification: advance -> freeze -> advance -> restore -> re-advance reproduces the same capacitor future state.
- Transient observation history is copied at the checkpoint boundary so subsequent execution cannot mutate the checkpoint image.
- Durable Journal Pointed State persistence remains an adapter boundary over this authoritative freeze image; dev20 does not claim a durable codec without qualification against that package.

## v0.1-dev21
- Added `RexxTronicsJournalParticipant`, adapting the dev20 coherent transient checkpoint to the supplied Journal Pointed State v0.1 contract.
- The adapter implements the participant surface expected by `StateOfNationController` and deliberately does not create or own a controller, allowing Physics and Rexx-tronics to share one external State-of-the-Nation rewind authority.
- Rewind retains the old future; advancing after rewind creates a branch while the previous electrical future remains selectable.
- Added deterministic rewind/branch/reselect qualification in `test_journal_pointed_state.rex`.
- Journal Pointed State remains an in-process history primitive by its own contract; durable process-exit/reload remains the explicit freeze/codec boundary and is not falsely claimed here.

## v0.1-dev22 — electric-guitar transduction and passive load

- Adds `RexxTronicsGuitar.cls` with a reusable magnetic-pickup electrical equivalent.
- `MagneticFluxObservation` carries Physics-owned magnetic-flux observations into the electrical domain with provenance/evidence hooks.
- `GuitarMagneticPickup~inducedVoltageBetween()` implements Faraday transduction (`-N dPhi/dt`) while keeping string motion and magnetic-field geometry outside Rexx-tronics.
- Adds pickup winding R/L and parasitic-C parameters plus a bounded passive guitar load model covering volume/tone potentiometers, tone capacitor, cable capacitance and amplifier input loading.
- Adds executable pickup-transduction and passive-load/frequency-response qualification.
- Existing dev21 Journal Pointed State participation and all recovered component families are retained unchanged.

## v0.1-dev23

- Adds `GuitarIdealStringReference` for deterministic ideal fixed-string mode-shape and finite sensing-aperture qualification.
- Pickup-position tests now prove harmonic differences arise from spatial string geometry rather than arbitrary EQ.
- Adds `GuitarPickupSelector` with explicit NECK/BOTH/BRIDGE source selection; real two-pickup impedance interaction remains a later nodal-network concern.
- Preserves Physics World as authority for actual string mechanics and magnetic flux in coupled simulations.

## v0.1-dev24
- Added `GuitarLoadedNetwork`, a two-node complex AC nodal solve for selected pickup winding impedances, pickup parasitic capacitance, both halves of the volume potentiometer, tone branch, cable capacitance and amplifier input impedance.
- `BOTH` selector operation now has an executable loaded-network path in which neck and bridge Thevenin sources interact through their real winding impedances instead of being arithmetically averaged.
- Added qualification proving non-ideal BOTH loading, real volume-wiper loading, and cable-capacitance high-frequency loss.

## v0.1-dev25
- Adds renderer-neutral `VoltageMeter` instrumentation as an electrically real finite-input-resistance component.
- Adds damped meter movement state (position/velocity), typed reading and indication surfaces.
- Meter movement participates in Rexx-tronics coherent freeze/restore, so rewind/replay preserves indication dynamics.
- Qualification proves high-Z versus low-Z measurement loading and deterministic meter continuation across a checkpoint.

## v0.1-dev26
- Added dynamic, per-turn Rexx-tronics intention capability discovery.
- Added object-preserving structured intention proposals.
- Added stale-discovery rejection and explicit READY gate for mutations.
- Added initial guitar control and renderer-neutral meter capabilities.
- Preserved dev25 guitar, instrumentation, JPS and recovered component inventory.

## 0.1-dev27
- Added object-preserving `RexxTronicsExperimentPlan`, ordered experiment steps
  and typed observations.
- Whole-plan stale-topology validation occurs before execution.
- READ/OBSERVE remain non-mutating; mutations retain the Intention READY gate.
- Experiment layer deliberately does not invent a second journal controller.

## v0.1-dev28 — shared journal experiment intentions

- Adds live `CHECKPOINT` and `REWIND` capabilities for a discovered `STATE_OF_NATION_CONTROLLER`.
- Checkpoint and rewind proposals retain the native `StateOfNationController` / `StateOfNationCheckpoint` objects; no identifier or JSON reconstruction is introduced.
- Experiment execution records checkpoint/rewind results as native observations.
- Rewind remains owned by the shared Journal Pointed State controller; Rexx-tronics does not create a competing controller.
- Whole-plan generation validation occurs before checkpoint or restore mutation, so stale topology fails closed.
- Adds `test_intentions_journal_experiment.rex` covering native controller/checkpoint identity, real solver rewind, and stale-plan rejection.
