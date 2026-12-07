::class Target public
::method invoke
  return 1
::class Parent public
::method semanticAction
  receiver = .Target~new
  return receiver~invoke
::class Child public subclass Parent
::method semanticAction
  if arg() > 0 then return self~semanticAction:super
  return self~semanticAction:super
::class OtherParent public
::method semanticAction
  return 2
::class Decoy public subclass OtherParent
::method semanticAction
  return self~semanticAction:super
::class Quoted public subclass Parent
::method semanticAction
  return "self~semanticAction:super"
