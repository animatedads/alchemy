#!/usr/bin/env python3
"""Compile the British English RP/SSB profile from Britfone and UK public-domain prose."""
import argparse, collections as C, json, pathlib, random, re, zipfile
from train import SCALE, BOS, WORD, digits, sha, write_context

# Preserve the canonical contrasts of the UK source, rather than converting
# British vowels to a nearest General American label.
IPA = {
    'p':'P','b':'B','t':'T','d':'D','k':'K','g':'G','ɡ':'G',
    'tʃ':'CH','dʒ':'JH','f':'F','v':'V','θ':'TH','ð':'DH','s':'S','z':'Z',
    'ʃ':'SH','ʒ':'ZH','h':'HH','m':'M','n':'N','ŋ':'NG','l':'L','ɹ':'R','r':'R','w':'W','j':'Y',
    'ɪ':'IH','i':'IX','iː':'IY','ɛ':'EH','æ':'AE','ɐ':'AH','ʌ':'AH',
    'ɑː':'AA','ɒ':'LO','ɔː':'AO','ʊ':'UH','uː':'UW','ə':'AX','ɜː':'ER',
    'eɪ':'EY','aɪ':'AY','ɔɪ':'OY','aʊ':'AW','əʊ':'OW','ɪə':'IA','ɛə':'EA','ʊə':'UA',
}
PHONES = sorted(set(IPA.values()))
TRAIN = ('austen-emma.txt','austen-sense.txt','carroll-alice.txt',
         'chesterton-ball.txt','chesterton-thursday.txt')
HELDOUT = ('austen-persuasion.txt','chesterton-brown.txt')
# Only unambiguous orthographic equivalents, not pairs like licence/license,
# metre/meter or programme/program with distinct British usage.
SPELLING = {
    'color':'colour','colors':'colours','colored':'coloured','coloring':'colouring','colorful':'colourful',
    'favorite':'favourite','favorites':'favourites','favor':'favour','favors':'favours','favored':'favoured',
    'favoring':'favouring','honor':'honour','honors':'honours','honored':'honoured','honorable':'honourable',
    'labor':'labour','laborer':'labourer','laborers':'labourers','laboring':'labouring',
    'neighbor':'neighbour','neighbors':'neighbours','neighborhood':'neighbourhood','neighbourhoods':'neighbourhoods',
    'behavior':'behaviour','behaviors':'behaviours','center':'centre','centers':'centres',
    'centered':'centred','centering':'centring','theater':'theatre','theaters':'theatres',
    'defense':'defence','defenses':'defences','offense':'offence','offenses':'offences',
    'traveling':'travelling','traveled':'travelled','traveler':'traveller','travelers':'travellers',
    'canceled':'cancelled','canceling':'cancelling','counselor':'counsellor','counselors':'counsellors',
    'jewelry':'jewellery','catalog':'catalogue','catalogs':'catalogues','dialog':'dialogue','dialogs':'dialogues',
    'gray':'grey','grays':'greys','mold':'mould','molds':'moulds','molded':'moulded','molding':'moulding',
    'plow':'plough','plows':'ploughs','plowed':'ploughed','plowing':'ploughing',
}
TOKEN = re.compile(r"[a-z]+(?:'[a-z]+)*|[.!?]+|\d+(?:[.,]\d+)*", re.I|re.ASCII)

def lexicon(path):
    lex = C.defaultdict(set)
    skipped = C.Counter()
    for line in pathlib.Path(path).read_text(encoding='utf8').splitlines():
        if not line.strip(): continue
        spelling, sep, transcription = line.partition(',')
        if not sep: raise ValueError(f'Expected CSV row {line!r}')
        word = re.sub(r'\(\d+\)$','',spelling.strip().lower())
        if not WORD.fullmatch(word):
            skipped['not_single_word'] += 1
            continue
        raw = [x.lstrip('ˈˌ') for x in transcription.split()]
        if not raw or any(x not in IPA for x in raw):
            raise ValueError(f'Unmapped Britfone phone in {word}: {raw}')
        lex[word].add(' '.join(IPA[x] for x in raw))
    return lex,dict(skipped)

def documents(path, names):
    with zipfile.ZipFile(path) as z:
        for name in names:
            text = z.read('gutenberg/'+name).decode('latin1').lower().replace('’',"'")
            # Sentence punctuation is a boundary; numeric tokens are explicit unknowns.
            sentences, sent = [], []
            for tok in TOKEN.findall(text):
                if tok[0] in '.!?':
                    if sent: sentences.append(sent); sent=[]
                elif tok[0].isdigit(): sent.append('<unk>')
                else: sent.append(tok)
            if sent: sentences.append(sent)
            yield name,sentences

def main():
    p=argparse.ArgumentParser()
    p.add_argument('--dictionary',required=True)
    p.add_argument('--gutenberg',required=True)
    p.add_argument('--out',required=True,type=pathlib.Path)
    p.add_argument('--heldout',required=True,type=pathlib.Path)
    p.add_argument('--sample',type=int,default=480)
    p.add_argument('--dictionary-source',default='local Britfone CSV; SHA256 recorded')
    p.add_argument('--corpus-source',default='local Gutenberg zip; SHA256 recorded')
    a=p.parse_args()
    lex,skipped=lexicon(a.dictionary)
    # Only map spelling pairs that really share a source pronunciation.
    pairs={us:gb for us,gb in SPELLING.items() if us!=gb and us in lex and gb in lex
           and lex[us]&lex[gb]}
    unigram=C.Counter(); bi=C.defaultdict(C.Counter); tri=C.defaultdict(C.Counter)
    held=[]; counts=C.Counter()
    for phase,names in [('train',TRAIN),('heldout',HELDOUT)]:
        for name,sentences in documents(a.gutenberg,names):
            for sent in sentences:
                p2=p1=BOS
                for word in sent:
                    if word!='<unk>':
                        counts[phase+'_word_tokens']+=1
                    # Retain heldout spellings as printed. Never rewrite truth.
                    if phase=='train': word=pairs.get(word,word)
                    if word in lex:
                        counts[phase+'_in_lexicon']+=1
                        if phase=='train':
                            unigram[word]+=1
                            bi[p1][word]+=1
                            tri[p2+' '+p1][word]+=1
                        else: held.append((p2,p1,word))
                    p2,p1=p1,word
    # Even unseen dictionary spelling pairs should prefer the British form.
    # This is a small declared orthographic prior, not a fabricated corpus count.
    preference={gb for gb in pairs.values()}
    weights={w:unigram[w]+(.2 if w in preference else .1) for w in lex}
    denominator=sum(weights.values())
    priors={w:max(1, round(weights[w]*SCALE/denominator)) for w in lex}
    a.out.mkdir(parents=True,exist_ok=True)
    with (a.out/'words.tsv').open('w',encoding='ascii',newline='\n') as f:
        for w in sorted(lex,key=lambda w:(-priors[w],w)):
            f.write(f"{w}\t{priors[w]}\t{digits(w)}\t{'|'.join(sorted(lex[w]))}\n")
    b=write_context(a.out/'bigrams.tsv',bi,64,1)
    t=write_context(a.out/'trigrams.tsv',tri,32,2)
    (a.out/'profile.tsv').write_text('PROFILE\ten-GB-RP\nPHONES\t'+' '.join(PHONES)+'\nALIAS\tQ\tT\n',encoding='ascii')
    a.heldout.parent.mkdir(parents=True,exist_ok=True)
    sample=random.Random(20261207).sample(held,min(a.sample,len(held)))
    with a.heldout.open('w',encoding='ascii',newline='\n') as f:
        for p2,p1,w in sample:
            f.write('\t'.join((p2+' '+p1,w,sorted(lex[w])[0],digits(w)))+'\n')
    meta=dict(schema='phonom-model/1',profile='en-GB-RP',scale=SCALE,
              scope='Standard Southern British/RP; not all regional British accents',
              words=len(lex),pronunciations=sum(map(len,lex.values())),
              training_documents=list(TRAIN),heldout_documents=list(HELDOUT),
              counts=dict(counts),heldout_sample=len(sample),bigram_rows=b,trigram_rows=t,
              bigram_cap=64,trigram_cap=32,skipped_dictionary_rows=skipped,
              dictionary=a.dictionary_source,dictionary_sha256=sha(a.dictionary),
              corpus=a.corpus_source,corpus_sha256=sha(a.gutenberg),
              spelling_equivalents=dict(sorted(pairs.items())),
              phones=PHONES,allophone_aliases={'Q':'T'},
              files={x.name:sha(x) for x in sorted(a.out.glob('*.tsv'))})
    (a.out/'metadata.json').write_text(json.dumps(meta,indent=2)+'\n')
    print(json.dumps(meta,indent=2))

if __name__=='__main__': main()
