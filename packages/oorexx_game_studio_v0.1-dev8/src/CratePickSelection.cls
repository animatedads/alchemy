/* Architecture: Tom Dyer. Implementation: ChatGPT GPT-6.2. */
::class CratePickSelection public
::attribute text get
::method init
  expose text selectedIndex
  text=''
  selectedIndex=.nil
::method pick
  expose text selectedIndex
  selectedIndex=.nil
  use strict arg adapter,view,control,x,y
  signal on syntax name failed
  owner=adapter~pickOwner(view,control,x,y)
  if owner==.nil then do
    text=''
    return
  end
  kind=owner['KIND']
  if kind=='crate' then do
    if owner~hasIndex('INDEX') then do
      selectedIndex=owner['INDEX']
      text='Crate #'selectedIndex
    end
    else text='Crate'
  end
  else text=kind
  text='Last pick:' text
  return
failed:
  selectedIndex=.nil
  text='Pick unavailable'
  say '3D pick failed:' condition('D')

::method clear
  expose text selectedIndex
  text=''
  selectedIndex=.nil

/* Refresh against the current game state after each simulation tick. */
::method refresh
  expose text selectedIndex
  use strict arg game
  if selectedIndex==.nil then return
  total=game~brokenCount + game~cratesLeft
  if selectedIndex<1 | selectedIndex>total then do
    self~clear
    return
  end
  crate=game~brickAt(selectedIndex)
  if crate['broken'] then do
    self~clear
    return
  end
  text='Crate #'selectedIndex '|' crate['kind'] '| hits:' crate['hits']

