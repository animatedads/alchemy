engine = .CppEngine~new
session = engine~recordSession("int main(){int x=1; x=x+1; std::cout<<x; return x;}")
frozen = engine~freezeSession(session)
say frozen
thawed = engine~thawSession(frozen)
say "thawed" thawed["status"] thawed["steps"] thawed["output"] thawed["snapshots"] thawed["writes"] thawed["reads"]
signal on syntax name altered
engine~thawSession(changestr("output-hex 32", frozen, "output-hex 39"))
say "altered freeze accepted - BAD"
return
altered:
say "altered freeze refused:" condition("O")~message
::requires "src/CppInterpreter.cls"
