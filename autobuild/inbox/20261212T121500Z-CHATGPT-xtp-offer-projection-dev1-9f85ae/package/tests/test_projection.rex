d=.RegisteredSocketOfferProvider~new
p=.XtpOfferProjection~new(d)
n=.SocketNegotiator~new
n~registerOfferProvider(p)
c=.SocketCapabilities~new('xtp','XTP',.true,.true,.true,.false,.true)
md=.directory~new
msg=.SocketAddresses~xtp('LOCAL',.false,'fixture',md)
d~register('fixture',.SocketNegotiationOffer~new('x',msg,1,'LOCAL',.true,'fixture','xtp38',c))
stream=.SocketNegotiationRequest~new('fixture','SENDER',.true)
plain=.SocketNegotiationRequest~new('fixture','SENDER',.false)
secure=.SocketNegotiationRequest~new('fixture','SENDER',.true,.true)
call check \n~negotiate(stream)~selected,'message is not a byte stream'
call check n~negotiate(plain)~address==msg,'message identity'
md['XTP_MODE']='session'
call check \n~negotiate(stream)~selected,'missing service refused'
md['XTP_SERVICE']='fixture.echo'
call check n~negotiate(stream)~address==msg,'session identity and dynamic refresh'
call check \n~negotiate(secure)~selected,'metadata does not establish protection'
call check n~negotiate(.SocketNegotiationRequest~new('fixture','LISTENER',.true))~selected,'listener session'
md['XTP_MODE']='message'
call check \n~negotiate(stream)~selected,'mode changes observed on next turn'
g=.SocketAddresses~xtp('GROUP',.true,'group')
d~register('group',.SocketNegotiationOffer~new('g',g,1,'LOCAL',.true,'fixture','xtp38',c))
call check n~negotiate(.SocketNegotiationRequest~new('group','SENDER',.false,.false,.true))~address==g,'multicast message identity'
call check \n~negotiate(.SocketNegotiationRequest~new('group','SENDER',.true,.false,.true))~selected,'multicast is not interactive stream'
say 'PASS XTP offer projection: 9 assertions'
exit 0
check: procedure
  use strict arg ok,label
  if \ok then do
    say 'FAIL' label
    exit 1
  end
  return
::requires '../src/XtpOfferProjection.cls'
::requires 'SocketProvider.cls'
::requires 'SocketIntentions.cls'
