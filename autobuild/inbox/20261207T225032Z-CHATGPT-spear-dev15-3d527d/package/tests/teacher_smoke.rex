parse arg root pcm dict
raw=.SpearAudio~slice(pcm,0,2500)
a=SpearTeacherPhones(raw,root,dict,'S AW TH JH AO R JH AH L AY Z F IH F T IY F AO R D IH G R IY Z S AW TH AH V')
say 'forced' a[1]~items 'unrestricted' a[2]~items
do x over a[1]; say x~toString('L',' '); end
::requires 'lib/acoustic.cls'
::requires 'spearteacher' LIBRARY
