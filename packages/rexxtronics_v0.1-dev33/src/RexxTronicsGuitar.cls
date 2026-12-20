/* Rexx-tronics electric-guitar building blocks v0.1-dev22.
 * Physics owns string motion / magnetic-field geometry. Rexx-tronics owns the
 * electrical transducer equivalent and passive loading that follows it.
 */

::class MagneticFluxObservation public
::attribute timePs get
::attribute fluxWebers get
::attribute source get
::attribute evidence get
::attribute cause get

::method init
  expose timePs fluxWebers source evidence cause
  numeric digits 50
  use strict arg timeArg, fluxArg, sourceArg=.nil, evidenceArg=.nil, causeArg=.nil
  timePs=.RexxTronicsUnits~timePicoseconds(timeArg)
  fluxWebers=.RexxTronicsUnits~canonical(fluxArg,.Units~weber,'magnetic flux')
  source=sourceArg; evidence=evidenceArg; cause=causeArg

::method flux
  expose fluxWebers
  return .Units~q(fluxWebers,.Units~weber)


::class GuitarMagneticPickup public
::attribute id get
::attribute turns get
::attribute resistanceOhms get
::attribute inductanceHenrys get
::attribute parasiticCapacitanceFarads get

::method init
  expose id turns resistanceOhms inductanceHenrys parasiticCapacitanceFarads
  numeric digits 50
  use strict arg idArg, turnsArg, resistanceArg, inductanceArg, parasiticCapacitanceArg=0
  id=idArg~string
  turns=turnsArg+0
  if turns<=0 then raise syntax 93.900 array('pickup turns must be positive')
  resistanceOhms=.RexxTronicsUnits~canonical(resistanceArg,.Units~ohm,'pickup winding resistance')
  inductanceHenrys=.RexxTronicsUnits~canonical(inductanceArg,.Units~henry,'pickup winding inductance')
  parasiticCapacitanceFarads=.RexxTronicsUnits~canonical(parasiticCapacitanceArg,.Units~farad,'pickup parasitic capacitance')
  if resistanceOhms<0 | inductanceHenrys<0 | parasiticCapacitanceFarads<0 then raise syntax 93.900 array('pickup R/L/C values cannot be negative')

::method inducedVoltageBetween
  expose turns
  numeric digits 50
  use strict arg earlier, later
  dt=(later~timePs-earlier~timePs)/.SimTime~PS_PER_S
  if dt<=0 then raise syntax 93.900 array('pickup flux observations must advance simulation time')
  /* Faraday: emf = -N dPhi/dt. */
  return -turns*(later~fluxWebers-earlier~fluxWebers)/dt

::method inducedVoltageQuantityBetween
  use strict arg earlier,later
  return .Units~q(self~inducedVoltageBetween(earlier,later),.Units~volt)

::method resistance
  expose resistanceOhms
  return .Units~q(resistanceOhms,.Units~ohm)
::method inductance
  expose inductanceHenrys
  return .Units~q(inductanceHenrys,.Units~henry)
::method parasiticCapacitance
  expose parasiticCapacitanceFarads
  return .Units~q(parasiticCapacitanceFarads,.Units~farad)


/* Small complex-value helper used only by the analytic passive guitar network. */
::class RexxTronicsComplex private
::attribute re get
::attribute im get
::method init
  expose re im
  use strict arg reArg=0,imArg=0
  re=reArg+0; im=imArg+0
::method add
  expose re im
  use strict arg z
  return .RexxTronicsComplex~new(re+z~re,im+z~im)
::method multiply
  expose re im
  use strict arg z
  return .RexxTronicsComplex~new(re*z~re-im*z~im,re*z~im+im*z~re)
::method divide
  expose re im
  use strict arg z
  d=z~re*z~re+z~im*z~im
  if d=0 then raise syntax 93.900 array('complex division by zero')
  return .RexxTronicsComplex~new((re*z~re+im*z~im)/d,(im*z~re-re*z~im)/d)
::method magnitude
  expose re im
  numeric digits 50
  x=re*re+im*im
  if x=0 then return 0
  g=x
  if g<1 then g=1
  do 80
    n=(g+x/g)/2
    if abs(n-g)<1e-45 then leave
    g=n
  end
  return g
::method reciprocal
  return .RexxTronicsComplex~new(1,0)~divide(self)


::class GuitarPassiveLoad public
::attribute volumeOhms get
::attribute volumePosition get
::attribute toneOhms get
::attribute tonePosition get
::attribute toneCapacitanceFarads get
::attribute cableCapacitanceFarads get
::attribute amplifierInputOhms get

::method init
  expose volumeOhms volumePosition toneOhms tonePosition toneCapacitanceFarads cableCapacitanceFarads amplifierInputOhms
  numeric digits 50
  use strict arg volumeArg, toneArg, toneCapArg, cableCapArg, amplifierInputArg, volumePositionArg=1, tonePositionArg=1
  volumeOhms=.RexxTronicsUnits~canonical(volumeArg,.Units~ohm,'guitar volume potentiometer')
  toneOhms=.RexxTronicsUnits~canonical(toneArg,.Units~ohm,'guitar tone potentiometer')
  toneCapacitanceFarads=.RexxTronicsUnits~canonical(toneCapArg,.Units~farad,'guitar tone capacitor')
  cableCapacitanceFarads=.RexxTronicsUnits~canonical(cableCapArg,.Units~farad,'guitar cable capacitance')
  amplifierInputOhms=.RexxTronicsUnits~canonical(amplifierInputArg,.Units~ohm,'amplifier input resistance')
  self~setVolume(volumePositionArg); self~setTone(tonePositionArg)
  if volumeOhms<=0 | toneOhms<0 | toneCapacitanceFarads<0 | cableCapacitanceFarads<0 | amplifierInputOhms<=0 then raise syntax 93.900 array('invalid passive guitar load value')

::method setVolume
  expose volumePosition
  use strict arg p
  p=p+0
  if p<0 | p>1 then raise syntax 93.900 array('volume position must be in [0,1]')
  volumePosition=p
  return self
::method setTone
  expose tonePosition
  use strict arg p
  p=p+0
  if p<0 | p>1 then raise syntax 93.900 array('tone position must be in [0,1]')
  tonePosition=p
  return self

::method transferMagnitude
  expose volumeOhms volumePosition toneOhms tonePosition toneCapacitanceFarads cableCapacitanceFarads amplifierInputOhms
  numeric digits 50
  use strict arg pickup, frequencyArg
  f=.RexxTronicsUnits~canonical(frequencyArg,.Units~hertz,'guitar analysis frequency')
  if f<=0 then raise syntax 93.900 array('guitar analysis frequency must be positive')
  pi=3.1415926535897932384626433832795028841971693993751
  w=2*pi*f
  /* Pickup series winding impedance. */
  zs=.RexxTronicsComplex~new(pickup~resistanceOhms,w*pickup~inductanceHenrys)
  /* Admittance at pickup hot node: volume pot, amplifier, cable C, pickup
   * parasitic C and the conventional variable-R + tone-C shunt branch. */
  y=.RexxTronicsComplex~new(1/volumeOhms + 1/amplifierInputOhms, w*(cableCapacitanceFarads+pickup~parasiticCapacitanceFarads))
  if toneCapacitanceFarads>0 then do
    /* tonePosition=1 => maximum series R (bright); 0 => capacitor directly shunting. */
    rt=toneOhms*tonePosition
    zc=.RexxTronicsComplex~new(0,-1/(w*toneCapacitanceFarads))
    ztone=.RexxTronicsComplex~new(rt,0)~add(zc)
    y=y~add(ztone~reciprocal)
  end
  zl=y~reciprocal
  divider=zl~divide(zs~add(zl))
  /* This first model treats the volume wiper as an ideal post-load divider.
   * Its limitation is explicit; a later nodal model can include wiper loading. */
  return divider~magnitude*volumePosition

::method outputMagnitude
  numeric digits 50
  use strict arg pickup, frequencyArg, sourceVoltageArg
  v=.RexxTronicsUnits~canonical(sourceVoltageArg,.Units~volt,'pickup source voltage')
  return abs(v)*self~transferMagnitude(pickup,frequencyArg)

::requires 'RexxTronicsTime.cls'
::requires 'RexxTronicsUnits.cls'

/* dev23: spatial pickup observation helpers.
 *
 * GuitarIdealStringReference is deliberately a bounded analytic reference for
 * qualification/design work.  It does not become the authoritative string
 * mechanics model: a coupled run should obtain local/modal string motion from
 * Physics World and feed that evidence through MagneticFluxObservation.
 */
::class GuitarIdealStringReference public
::attribute scaleLengthMetres get

::method init
  expose scaleLengthMetres
  numeric digits 50
  use strict arg scaleLengthArg
  scaleLengthMetres=.RexxTronicsUnits~canonical(scaleLengthArg,.Units~metre,'guitar string scale length')
  if scaleLengthMetres<=0 then raise syntax 93.900 array('guitar string scale length must be positive')

::method modeShapeAt
  expose scaleLengthMetres
  numeric digits 50
  use strict arg modeNumber, positionArg
  n=modeNumber+0
  if n<1 | n<>n~trunc then raise syntax 93.900 array('string mode number must be a positive integer')
  x=.RexxTronicsUnits~canonical(positionArg,.Units~metre,'pickup position along string')
  if x<0 | x>scaleLengthMetres then raise syntax 93.900 array('pickup position must lie on string')
  pi=3.1415926535897932384626433832795028841971693993751
  return self~sinReference(n*pi*x/scaleLengthMetres)

::method apertureModeResponse
  expose scaleLengthMetres
  numeric digits 50
  use strict arg modeNumber, centreArg, widthArg=0
  n=modeNumber+0
  x=.RexxTronicsUnits~canonical(centreArg,.Units~metre,'pickup sensing centre')
  w=.RexxTronicsUnits~canonical(widthArg,.Units~metre,'pickup sensing aperture')
  if w<0 then raise syntax 93.900 array('pickup sensing aperture cannot be negative')
  if x-w/2<0 | x+w/2>scaleLengthMetres then raise syntax 93.900 array('pickup sensing aperture must lie on string')
  centre=self~modeShapeAt(n,x)
  if w=0 then return centre
  pi=3.1415926535897932384626433832795028841971693993751
  z=n*pi*w/(2*scaleLengthMetres)
  if abs(z)<1e-40 then aperture=1
  else aperture=self~sinReference(z)/z
  return centre*aperture

::method sinReference private
  numeric digits 50
  use strict arg x
  pi=3.1415926535897932384626433832795028841971693993751
  twoPi=2*pi
  /* Range reduction keeps the Taylor reference deterministic in ooRexx decimal arithmetic. */
  do while x>pi; x=x-twoPi; end
  do while x< -pi; x=x+twoPi; end
  term=x; sum=x
  do k=1 to 80
    term=-term*x*x/((2*k)*(2*k+1))
    sum=sum+term
    if abs(term)<1e-45 then leave
  end
  return sum


::class GuitarPickupSelector public
::attribute position get

::method init
  expose position
  use strict arg positionArg='BRIDGE'
  self~select(positionArg)

::method select
  expose position
  use strict arg positionArg
  p=positionArg~string~upper
  if p<>'NECK' & p<>'BOTH' & p<>'BRIDGE' then raise syntax 93.900 array('pickup selector must be NECK, BOTH or BRIDGE')
  position=p
  return self

::method combine
  expose position
  numeric digits 50
  use strict arg neckVoltage, bridgeVoltage
  n=.RexxTronicsUnits~canonical(neckVoltage,.Units~volt,'neck pickup voltage')
  b=.RexxTronicsUnits~canonical(bridgeVoltage,.Units~volt,'bridge pickup voltage')
  if position='NECK' then return n
  if position='BRIDGE' then return b
  /* Ideal in-phase parallel-selection source reference.  Loading between real
   * pickup impedances belongs in the subsequent nodal-network model. */
  return (n+b)/2

/* dev24: loaded two-node passive guitar network.
 *
 * This is the first network in which pickup winding impedances, selector
 * topology, both halves of the volume potentiometer, tone branch, cable
 * capacitance and amplifier input load participate in one AC solve.  Pickup
 * sources are Thevenin sources behind their winding R+jwL.  Selected pickup
 * parasitic capacitances shunt the pickup-hot node.  The tone branch also
 * shunts that node.  The cable and amplifier load the volume wiper/output.
 */
::class GuitarLoadedNetwork public
::attribute volumeOhms get
::attribute volumePosition get
::attribute toneOhms get
::attribute tonePosition get
::attribute toneCapacitanceFarads get
::attribute cableCapacitanceFarads get
::attribute amplifierInputOhms get

::method init
  expose volumeOhms volumePosition toneOhms tonePosition toneCapacitanceFarads cableCapacitanceFarads amplifierInputOhms
  numeric digits 50
  use strict arg volumeArg, toneArg, toneCapArg, cableCapArg, amplifierInputArg, volumePositionArg=1, tonePositionArg=1
  volumeOhms=.RexxTronicsUnits~canonical(volumeArg,.Units~ohm,'guitar volume potentiometer')
  toneOhms=.RexxTronicsUnits~canonical(toneArg,.Units~ohm,'guitar tone potentiometer')
  toneCapacitanceFarads=.RexxTronicsUnits~canonical(toneCapArg,.Units~farad,'guitar tone capacitor')
  cableCapacitanceFarads=.RexxTronicsUnits~canonical(cableCapArg,.Units~farad,'guitar cable capacitance')
  amplifierInputOhms=.RexxTronicsUnits~canonical(amplifierInputArg,.Units~ohm,'amplifier input resistance')
  if volumeOhms<=0 | toneOhms<0 | toneCapacitanceFarads<0 | cableCapacitanceFarads<0 | amplifierInputOhms<=0 then raise syntax 93.900 array('invalid loaded guitar network value')
  self~setVolume(volumePositionArg); self~setTone(tonePositionArg)

::method setVolume
  expose volumePosition
  use strict arg p
  p=p+0
  if p<0 | p>1 then raise syntax 93.900 array('volume position must be in [0,1]')
  volumePosition=p
  return self

::method setTone
  expose tonePosition
  use strict arg p
  p=p+0
  if p<0 | p>1 then raise syntax 93.900 array('tone position must be in [0,1]')
  tonePosition=p
  return self

::method outputForSelector
  use strict arg selector, neckPickup, neckSourceVoltage, bridgePickup, bridgeSourceVoltage, frequencyArg
  p=selector~position
  pickups=.array~new; sources=.array~new
  if p='NECK' | p='BOTH' then do
    pickups~append(neckPickup); sources~append(neckSourceVoltage)
  end
  if p='BRIDGE' | p='BOTH' then do
    pickups~append(bridgePickup); sources~append(bridgeSourceVoltage)
  end
  return self~outputForSelected(pickups,sources,frequencyArg)

::method outputForSelected
  expose volumeOhms volumePosition toneOhms tonePosition toneCapacitanceFarads cableCapacitanceFarads amplifierInputOhms
  numeric digits 50
  use strict arg pickups, sourceVoltages, frequencyArg
  if pickups~items=0 | pickups~items<>sourceVoltages~items then raise syntax 93.900 array('selected pickups and source voltages must be non-empty and aligned')
  f=.RexxTronicsUnits~canonical(frequencyArg,.Units~hertz,'guitar analysis frequency')
  if f<=0 then raise syntax 93.900 array('guitar analysis frequency must be positive')
  pi=3.1415926535897932384626433832795028841971693993751
  w=2*pi*f
  /* Fully grounded wiper is an exact mute and avoids a numerical zero-ohm branch. */
  if volumePosition=0 then return .RexxTronicsComplex~new(0,0)

  yPickup=.RexxTronicsComplex~new(0,0)
  iPickup=.RexxTronicsComplex~new(0,0)
  do k=1 to pickups~items
    pickup=pickups[k]
    sourceV=.RexxTronicsUnits~canonical(sourceVoltages[k],.Units~volt,'selected pickup source voltage')
    zs=.RexxTronicsComplex~new(pickup~resistanceOhms,w*pickup~inductanceHenrys)
    ys=zs~reciprocal
    yPickup=yPickup~add(ys)
    iPickup=iPickup~add(.RexxTronicsComplex~new(sourceV,0)~multiply(ys))
    if pickup~parasiticCapacitanceFarads>0 then yPickup=yPickup~add(.RexxTronicsComplex~new(0,w*pickup~parasiticCapacitanceFarads))
  end

  /* Conventional variable resistance + tone capacitor shunt. */
  if toneCapacitanceFarads>0 then do
    rt=toneOhms*tonePosition
    zc=.RexxTronicsComplex~new(0,-1/(w*toneCapacitanceFarads))
    yPickup=yPickup~add(.RexxTronicsComplex~new(rt,0)~add(zc)~reciprocal)
  end

  yOut=.RexxTronicsComplex~new(1/amplifierInputOhms,w*cableCapacitanceFarads)

  /* At full volume the wiper and hot node coincide.  The complete pot remains
   * a shunt to ground; cable and amplifier are on the same node. */
  if volumePosition=1 then do
    yTotal=yPickup~add(.RexxTronicsComplex~new(1/volumeOhms,0))~add(yOut)
    return iPickup~divide(yTotal)
  end

  rTop=volumeOhms*(1-volumePosition)
  rBottom=volumeOhms*volumePosition
  yTop=.RexxTronicsComplex~new(1/rTop,0)
  yBottom=.RexxTronicsComplex~new(1/rBottom,0)

  /* 2x2 nodal system:
   * [ yPickup+yTop      -yTop ] [Vhot] = [Ipickup]
   * [ -yTop  yTop+yBottom+yOut] [Vout]   [0      ]
   */
  a=yPickup~add(yTop)
  d=yTop~add(yBottom)~add(yOut)
  det=a~multiply(d)~add(yTop~multiply(yTop)~multiply(.RexxTronicsComplex~new(-1,0)))
  if det~magnitude=0 then raise syntax 93.900 array('singular guitar nodal network')
  /* inverse(A) * [I,0]: Vout = yTop*I/det */
  return yTop~multiply(iPickup)~divide(det)

::method outputMagnitudeForSelector
  use strict arg selector, neckPickup, neckSourceVoltage, bridgePickup, bridgeSourceVoltage, frequencyArg
  return self~outputForSelector(selector,neckPickup,neckSourceVoltage,bridgePickup,bridgeSourceVoltage,frequencyArg)~magnitude
