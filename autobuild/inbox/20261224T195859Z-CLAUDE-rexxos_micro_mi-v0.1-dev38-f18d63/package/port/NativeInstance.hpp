#pragma once
namespace umi {
// Same ordering as upstream platform dispatch. Short-circuit on first resolution;
// an exception from a resolved routine must propagate, not fall through.
template<class Before,class Native,class Rexx,class After>
bool resolve_external(Before before,Native native,Rexx rexx,After after) {
    return before() || native() || rexx() || after();
}
}
