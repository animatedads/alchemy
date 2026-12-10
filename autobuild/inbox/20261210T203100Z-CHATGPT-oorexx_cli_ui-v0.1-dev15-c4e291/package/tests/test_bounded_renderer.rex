base=.CliUiHeadlessRenderer~new(8,20)
clip=.CliUiBoundedRenderer~new(base,8,20,2)
clip~beginFrame
clip~drawText(2,18,'LONG VALUE','default')
clip~drawText(7,1,'must not draw','default')
clip~drawFooter(7,1,'READY','status')
clip~endFrame
if base~cell(2,18) <> 'default:LON' then raise syntax 93.900 array('Width clipping failed')
if base~cell(7,1) <> 'status:READY' then raise syntax 93.900 array('Footer isolation failed')
say 'PASS bounded renderer content clipping and reserved footer'

::requires 'CliUiBoundedRenderer.cls'
::requires 'CliUiHeadlessRenderer.cls'
