/* Incremental XOT receive boundary. The caller owns the TCP connection.
 * A malformed frame permanently closes this decoder to further input.
 */
::class XotStreamDecoder public
::method init
  expose framer maxData failed
  use strict arg maxPacket=4096, maxData=128
  if \datatype(maxData,'W') | maxData<1 | maxData>4096 then raise syntax 88.900 array('invalid XOT maxData')
  framer=.XotFramer~new(maxPacket)
  failed=.false

::attribute failed get

::method push
  expose framer maxData failed
  use strict arg chunk
  if failed then raise syntax 88.900 array('XOT decoder already failed')
  /* Install the condition handler before either framing or packet parsing.
   * The original condition is propagated after the decoder is poisoned. */
  signal on syntax name invalid
  rawFrames=framer~push(chunk)
  packets=.array~new
  do raw over rawFrames
    packet=.X25Packet~new(raw,maxData)
    /* Apply the same RFC 1613 profile restrictions to both directions. */
    ignored=framer~frame(packet)
    packets~append(packet)
  end
  signal off syntax
  return packets
invalid:
  failed=.true
  signal off syntax
  raise syntax 88.900 array('XOT decoder rejected frame')

::method finish
  expose framer failed
  if failed then return .false
  if \framer~finish then do
    failed=.true
    return .false
  end
  return .true
::requires 'X25Packet.cls'
