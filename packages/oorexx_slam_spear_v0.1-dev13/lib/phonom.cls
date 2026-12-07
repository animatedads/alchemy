/* Profile-aware integration pinned to released independent Phonom data. */
::class SpearPhonom public
::method profile class
  use strict arg directory
  d=.SpearAudio~sha256(directory||'/words.tsv')
  files=.array~new
  select
    when d=='5B0C2824DE32F4302466886449D0012D5B3EB8200F9CBA32160F69A7FA5130BA' then do
      profile='en-US-CMU'
      f=.stream~new(directory||'/profile.tsv')
      if f~query('EXISTS')\=='' then raise syntax 93.900 array('Unexpected profile alongside US model')
      files~append(.array~of('bigrams.tsv','A2DEEC19EB309252128E672074DFEEFE4A9646EB1C367DCA91C6EB80AE1649ED'))
      files~append(.array~of('trigrams.tsv','A7214B4610B0D813D140DC8B9BD6D85BB101367429FA5695126F37566EB5A3D6'))
    end
    when d=='D24E02A26D54EBFB317DF3A090F597098FFD3A8861604FDCD4B178C1D684F16D' then do
      profile='en-GB-RP'
      files~append(.array~of('bigrams.tsv','701E9E8C792913653CBE0DDD57EB2EB17D83F016661E7A157AF2CD231F59BEC0'))
      files~append(.array~of('trigrams.tsv','AF1AF1BD1C2CE70ED8FD5818B776FBA01C31E9B00C7F56EBE95978FE827E3782'))
      files~append(.array~of('profile.tsv','507559B77F3E1082647CE908B144991936C7953C7807B1E86C70BF0A4328744D'))
    end
    otherwise raise syntax 93.900 array('Unknown Phonom model digest')
  end
  do item over files
    if .SpearAudio~sha256(directory||'/'||item[1])\==item[2] then raise syntax 93.900 array('Pinned Phonom digest mismatch: '||item[1])
  end
  return profile
::method verifyModel class
  use strict arg directory
  profile=self~profile(directory)
  return .true
::method projectPronunciation class
  use strict arg phones,profile
  if profile=='en-US-CMU' then return phones
  if profile\=='en-GB-RP' then raise syntax 93.900 array('Unknown profile')
  projected=.array~new
  do i=1 to words(phones)
    ph=word(phones,i)
    select
      when ph=='LO' then ph='AA'
      when ph=='AX' then ph='AH'
      when ph=='IX' then ph='IY'
      when ph=='IA' then ph='IH'
      when ph=='EA' then ph='EH'
      when ph=='UA' then ph='UH'
      otherwise nop
    end
    if wordpos(ph,'AA AE AH AO AW AY B CH D DH EH ER EY F G HH IH IY JH K L M N NG OW OY P R S SH T TH UH UW V W Y Z ZH')=0 then raise syntax 93.900 array('Invalid canonical pronunciation')
    projected~append(ph)
  end
  return projected~toString('L',' ')
::method decode class
  use strict arg directory,graph,graphSha,beam,useContext,weight,cap,unknownCost,wordBias
  if \self~verifyModel(directory) then raise syntax 93.900 array('Model unverified')
  if .SpearAudio~sha256(graph)\==graphSha then raise syntax 93.900 array('Acoustic graph digest mismatch')
  return SpearPhonomDecode(directory,graph,beam,useContext,weight,cap,unknownCost,wordBias)
::method decodePhone class
  use strict arg directory,graph,graphSha,weight,cap,order
  if \self~verifyModel(directory) then raise syntax 93.900 array('Model unverified')
  if .SpearAudio~sha256(graph)\==graphSha then raise syntax 93.900 array('Acoustic graph digest mismatch')
  return SpearPhonomPhoneDecode(directory,graph,weight,cap,order)
::requires 'lib/acoustic.cls'
::requires 'spearphonom' LIBRARY
