# Doors provider attachment contract (proposal)

This is the engine boundary required to connect the independent Windows
personality to Rexxmas C and C++ without adding interpreter code to the Doors
package.

## Provider methods

```text
supports(name, arity) -> boolean
dispatchC(name, args) -> scalar or void
dispatchCpp(name, args) -> CppValue
```

One provider session owns all state for one guest process. The C adapter reads
string arguments from modeled C pointers and wraps scalar results in the
prototype's declared C type. The C++ adapter reads modeled string/scalar values
and returns the declared C++ value type. `windows.h` is registered through the
C engine's existing virtual-header facility; the C++ test source declares the
same prototypes and constants until its header model is agreed.

## Dispatch precedence

1. Existing explicit dummy/fault registrations.
2. Guest-defined function bodies.
3. A matching provider import with the declared arity/type checked.
4. Existing engine library and undefined-symbol behavior.

A prototype can bind to Doors. A guest function body with the same name must
continue to run as guest code. A supported API must never fall through to a
Linux syscall or filesystem call.

## Owner review needed

C v0.35 supports `registerHeader` but does not expose `registerDoors`. The
provider API above is implemented on the Doors side, but actual attachment
requires a mutually agreed engine hook or adapter mechanism. No interpreter
release is modified by this package. Request `REQ-00016315` in Rasen Falcon
tracks the design review with Muse.
