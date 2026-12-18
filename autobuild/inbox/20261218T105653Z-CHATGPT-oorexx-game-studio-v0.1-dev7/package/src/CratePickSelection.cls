/* Architecture: Tom Dyer. Implementation: ChatGPT GPT-6.2. */
::class CratePickSelection public
::attribute text get
::method init
  expose text
  text=''
::method pick
  expose text
  use strict arg adapter,view,control,x,y
  signal on syntax name failed
  owner=adapter~pickOwner(view,control,x,y)
  if owner==.nil then do
    text=''
    return
  end
  kind=owner['KIND']
  if kind=='crate' then do
    if owner~hasIndex('INDEX') then text='Crate #'owner['INDEX']
    else text='Crate'
  end
  else text=kind
  text='Last pick:' text
  return
failed:
  text='Pick unavailable'
  say '3D pick failed:' condition('D')

::method clear
  expose text
  text=''
