/* Strict offline admission. Never deploys or grants approval. */
parse arg action infile
if action\='validate' | infile='' then do
 say 'USAGE: rexx native/publisher_gate.rex validate candidate.json'
 exit 64
end
if stream(infile,'C','QUERY EXISTS')=='' then raise syntax 93.900 additional('INPUT_MISSING')
call stream infile,'C','OPEN READ'
raw=charin(infile,1,chars(infile))
call stream infile,'C','CLOSE'
admitted=.CmsPublisherCandidateGate~new~admit(raw)
say 'CANDIDATE_ACCEPTED' admitted['pages']~items 'PAGES' admitted['state'] admitted['authority']
exit 0
failed:
 say 'CANDIDATE_DENIED' condition('C') condition('D') condition('I')
 exit 2
::requires 'CmsPublisherCandidateGate.cls'
