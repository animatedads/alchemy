# Common Parts / Materials / Physical Manufacturing integration — v0.1-dev19

Rexx-tronics consumes independently versioned peer libraries without absorbing their catalogues:

- **ooRexx Common Parts v0.1-dev10** — reusable part identity, rated/default parameters, package/geometry, material roles, mechanical parts and assemblies.
- **ooRexx Materials v0.1-dev5** — reusable substance/property definitions and provenance.
- **ooRexx Physical Manufacturing v0.1-dev2** — finite-force machine/process interpretation of physical part instances.

The authority split remains:

```
Common Parts           identity / configuration / package metadata
Materials              substance/property reference data
Rexx-tronics           electrical/electronic behaviour and solving
Physical Manufacturing machine/process dynamics
Physics World          physical laws/state
```

## Mixed catalogue projection

`RexxTronicsPartsBridge~instantiate(definition, instanceId)` retains the exact `PartDefinition` in a `RexxTronicsPartBinding` while creating the corresponding electrical behaviour. `RexxTronicsPartsBridge~projectDefinitions(...)` returns a `RexxTronicsCatalogProjection` with separate `bindings` and `unsupported` collections. Mechanical-only parts are therefore retained explicitly rather than dropped or guessed into an electrical equivalent.

`standardElectricalDefinitions` constructs the 13 electrical starter definitions directly. This avoids using the supplied dev10 full `standardBenchSet` while the peer's `metricBolt` constructor defect remains upstream.

Supported electrical families remain resistor, capacitor, diode, Zener, LED, inductor, potentiometer, SPST switch, BJT and seven-segment display.

## Material projection

`RexxTronicsMaterialResolver` resolves exact Materials IDs first. Limited legacy aliases exist only when the target material is unambiguous. For example the legacy `copper-alloy` token maps to Materials' explicit `CU-ALLOY-GENERIC`; it is never treated as pure `CU-C110-REFERENCE`. Unknown material names fail closed.

`bindAllPartRoles` resolves every declared material role, while `unresolvedPartRoles` reports unresolved entries without inventing a substitute. In the supplied peers, the legacy capacitor role token `electrolytic` remains intentionally unresolved because Materials dev5 contains no material definition with that identity.

`MaterialResistiveConductor` derives electrical resistance from the exact material's `ELECTRICAL_RESISTIVITY` and typed geometry:

```
R = rho * length / area
```

The supplied C110 reference therefore gives 0.0168 ohm for 1 m at 1 mm^2 under its stated reference assumptions. Temperature dependence is not invented.

## Catalog-backed DC motor

`RexxTronicsCatalogMotorFactory~bindBrushedDC(...)` consumes a Common Parts `DC_MOTOR` definition while preserving the exact part identity. Rated voltage and stall current may provide an explicitly labeled effective stalled armature resistance `R = Vnom / Istall`; the binding records that derivation as evidence.

Motor torque/back-EMF constant is **not** inferred from insufficient catalogue data. It is an explicit caller/model input, as is optional armature inductance. The resulting winding resistance/inductance/back-EMF are ordinary Rexx-tronics electrical components while Physics owns reciprocal torque and rotor mechanics.

The supplied generic 6 V motor qualification uses explicit `K=0.05 N*m/A`, `L=10 mH` and catalogue-derived effective `R=3 ohm`, reaching about 1.96819 A and 1.95124 rad/s at 200 ms in the qualification fixture. These K/L values are qualification inputs, not claims about the generic catalogue motor.

## Manufacturing join

`RexxTronicsManufacturingBridge~project(...)` creates an electrical binding and a Physical Manufacturing projection over the same authoritative `PartDefinition` and instance id. Identity is shared; domain state is not. Geometry/damage/thermal/process effects require explicit coupling.

## Supplied Common Parts dev10 qualification boundaries

Rexx-tronics does not patch peer source. Under ooRexx 5.3.0 r13196 the supplied dev10 archive has five observed upstream/stale boundaries: `metricBolt` uses local `g` before construction; an older manufacturing-boundary test expects legacy `silicon` text rather than the current exact material identity; `ManufacturedPartProjection.cls` uses an `::attribute ... get set` syntax rejected by r13196; `test_grok_dev5_extension.rex` calls an older `metricBolt` signature; and the representative-family path requests `POISSON_RATIO` from `STEEL-8.8-REFERENCE`, which Materials dev5 does not define. `run_peer_catalog_tests.sh` therefore executes only unaffected peer fixtures and reports these limitations here rather than claiming a full dev10 peer pass.

## Laser catalogue/material boundary (dev19)

Common Parts dev10 adds a generic 650 nm laser diode, collimator, diode mount,
module and `redLaserModule` assembly.  Materials dev5 supplies the referenced
GaAs, optical-glass and anodized-aluminium identities.  Rexx-tronics consumes
those identities but does not infer missing behaviour from catalogue metadata.

`RexxTronicsCatalogLaserFactory~bindDiode(...)` requires an explicit
`CurrentOpticalPowerCurve` and junction on-resistance.  The curve must contain
the Common Parts `DRIVE_CURRENT_REFERENCE` / `OPTICAL_OUTPUT_REFERENCE` point or
the binding fails closed.  The generic definition says `TERMINALS=3` but does
not define a package pinout, so dev19 models only the explicitly specified
emitting junction and does not invent a monitor-photodiode terminal.
