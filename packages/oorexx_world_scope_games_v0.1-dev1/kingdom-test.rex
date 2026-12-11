/* Architecture: Tom Dyer. Implementation: ChatGPT GPT-6.2. */
g = .KingdomSession~new
v = .KingdomView~new(g)
control = .KingdomSession~new
other = .KingdomView~new(control)
call check 'initial actor population', g~scene~snapshot~items = 4
call check 'initial camera hides East', v~commands[1][1] = 'VILLAGER' & v~commands~items = 3
before = g~east~state
do i = 1 to 300
  g~advance
  control~advance
  other~pan(400 * (i//2*2-1))
  discard = other~commands
end
call check 'five simulated minutes elapsed', g~clock~ticks = 300
call check 'East gathered resources', g~east~gathered > 0
call check 'East built houses', g~east~houses = 4
call check 'East spawned actors', g~east~population = 5
call check 'East has retained stock', g~east~stock > 0
call check 'West also grew', g~west~population = 5
call check 'combat reached offscreen settlement', g~east~raids > 0
call check 'camera invariance East', g~east~state == control~east~state
call check 'camera invariance West', g~west~state == control~west~state
call check 'camera invariance actors', g~scene~snapshot~items = control~scene~snapshot~items
v~pan(400)
call check 'return to East reveals more objects', v~commands~items = 11
call check 'view does not advance simulation', g~clock~ticks = 300
say 'East before:' before
say 'East after: ' g~east~state
oldGuard = g~west~guard
oldStock = g~west~stock
call check 'manual fortification consumes 15', g~west~fortify & g~west~guard = oldGuard+5 & g~west~stock = oldStock-15
old = g~east~raids
g~raid
call check 'player raid delivered', g~east~raids = old+1
say 'PASS 16 kingdom checks'
exit 0
check: procedure
  use strict arg label, ok
  if \ok then do
    say 'FAIL' label
    exit 1
  end
  say 'PASS' label
  return
::requires 'Kingdom.cls'
