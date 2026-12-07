/* Display only: application consumers get objects. */
parse arg text
if text == '' then text = 'The military commander briefed the army about the operation'
model = .TopicModel~load('data')
session = model~session~observe(text)
say 'SUBJECT' session~status('subject')
do item over session~rank('subject')
  say item~node~id format(item~probability * 100,3,1)'%'
end
say 'REGISTER' session~status('register')
do item over session~rank('register')
  say item~node~id format(item~probability * 100,3,1)'%'
end
say 'engagement:'
do item over session~senses('engagement')
  say item~concept~id format(item~probability*100,3,1)'%'
end
say 'Candidate word ranks:'
do item over session~predict(.array~of('engagement','combat','wedding','court','protocol','subsection','refusal'))
  say item~form~text format(item~probability * 100,3,1)'%'
end
::requires 'TopicFollower.cls'
