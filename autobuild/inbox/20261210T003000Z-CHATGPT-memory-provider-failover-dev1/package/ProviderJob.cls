/* Architecture: Tom Dyer. Consumer job: no node address, owner, failover, shell, or file knowledge. */
::class ProviderJob public
::method run
  use strict arg memory
  numeric digits 30
  sum=0
  do p=1 to 32
    bytes=memory~readPage('DATA',p)
    if bytes\==copies(d2c(p),65536) then raise syntax 88.900 array('job received corrupt page')
    sum+=c2d(bytes~left(1))*bytes~length
  end
  return 32 2097152 sum
