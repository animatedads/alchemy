/* Exhaustive offline PCM vectors. Large packets here are never put on UDP. */
numeric digits 20
parse arg dir
pcm=charin(dir||"/pcm.in",1,131072)
call stream dir||"/pcm.in","C","CLOSE"
if pcm~length<>131072 then exit 1
do pt over .array~of(0,8)
  packet=rtp_packet_encode(pcm,pt,65535,4294967295,4294967295,1)
  if packet~length<>65548 then exit 2
  call save dir||"/"||pt||".enc",packet~substr(13)
  decoded=rtp_packet_decode(packet,pt,65536)
  if decoded[2]<>65535 | decoded[3]<>4294967295 | decoded[4]<>4294967295 | decoded[5]<>pt | decoded[6]<>1 | decoded[7]<>65536 then exit 3
  call save dir||"/"||pt||".round",decoded[1]
  codepoints=""
  do n=0 to 255
    codepoints||=d2c(n)
  end
  raw=packet~left(12)||codepoints
  decoded=rtp_packet_decode(raw,pt,256)
  call save dir||"/"||pt||".dec",decoded[1]
  padded="a0"x||raw~substr(2)||"000003"x
  decoded=rtp_packet_decode(padded,pt,1000)
  if decoded==.nil then exit 4
  if decoded[7]<>256 then exit 5
  if decoded[1]\==rtp_packet_decode(raw,pt,1000)[1] then exit 6
  if rtp_packet_decode("a0"x||raw~substr(2)||"00"x,pt,1000)\==.nil then exit 7
  if rtp_packet_decode("a0"x||raw~substr(2,12)||"05"x,pt,1000)\==.nil then exit 8
  if rtp_packet_decode("a0"x||raw~substr(2,11)||"01"x,pt,1000)\==.nil then exit 9
end
say "PASS RTP padding, invalid padding and unsigned metadata"
exit 0
save: procedure
  use strict arg path,bytes
  if charout(path,bytes,1)<>0 then exit 10
  call stream path,"C","CLOSE"
  return
::requires "oorexx_rtp" LIBRARY
