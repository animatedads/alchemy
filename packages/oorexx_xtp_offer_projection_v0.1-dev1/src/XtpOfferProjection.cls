/* Endpoint-specific offer projection for the XTP dev38 adapter.
 * No socket acquisition, route discovery or security authority is added. */
::class XtpOfferProjection public subclass SocketOfferProvider
::method init
  expose delegate
  use strict arg delegate
::method offers
  expose delegate
  use strict arg request, context=.nil
  projectedOffers=.array~new
  do offer over delegate~offers(request,context)
    a=offer~address
    if a~transport<>.SocketTransportKind~XTP then do
      projectedOffers~append(offer)
      iterate
    end
    caps=offer~capabilities
    md=a~metadata
    session=.false
    service=''
    if md<>.nil then do
      if md~hasIndex('XTP_MODE') then session=(md['XTP_MODE']~string~lower='session')
      if md~hasIndex('XTP_SERVICE') then service=md['XTP_SERVICE']~string~strip
    end
    valid=offer~available
    if session & (a~multicast | service='') then valid=.false
    stream=session & valid & caps~stream
    group=a~multicast & \session & caps~multicast
    projected=.SocketCapabilities~new(caps~scheme,caps~addressFamily,stream,caps~listener,caps~sender,.false,group)
    projectedOffers~append(.SocketNegotiationOffer~new(offer~offerId,a,offer~priority,offer~localityClass,valid,offer~evidence,offer~providerId,projected))
  end
  return projectedOffers
::requires 'SocketProvider.cls'
::requires 'SocketIntentions.cls'
