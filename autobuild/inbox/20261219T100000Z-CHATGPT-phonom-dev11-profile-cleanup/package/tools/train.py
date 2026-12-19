#!/usr/bin/env python3
"""Offline, deterministic model compiler; the deployed predictor is pure ooRexx."""
import argparse, collections as C, hashlib, json, pathlib, random, re, zipfile

SCALE = 10**9
BOS = "<s>"
WORD = re.compile(r"[a-z]+(?:'[a-z]+)*")
T9 = str.maketrans("abcdefghijklmnopqrstuvwxyz", "22233344455566677778889999")

def digits(word):
    return word.replace("'", "").translate(T9)

def read_lexicon(path):
    result = C.defaultdict(set)
    for line in pathlib.Path(path).read_text(encoding="utf8").splitlines():
        fields = line.split()
        if not fields or fields[0].startswith(";"):
            continue
        word = re.sub(r"\(\d+\)$", "", fields[0].lower())
        if not WORD.fullmatch(word):
            continue
        # CMUDict can contain inline comments following #; ignore them.
        phones = " ".join(re.sub(r"[012]$", "", x) for x in line.split("#",1)[0].split()[1:])
        if phones:
            result[word].add(phones)
    return result

def brown_documents(path):
    with zipfile.ZipFile(path) as corpus:
        for name in sorted(corpus.namelist()):
            if not re.fullmatch(r"brown/c[a-z][0-9]{2}", name):
                continue
            sentences = []
            for line in corpus.read(name).decode("latin1").splitlines():
                sent = []
                for tagged in line.split():
                    raw = tagged.rsplit("/", 1)[0].lower()
                    if WORD.fullmatch(raw):
                        sent.append(raw)
                    elif raw in (".", "?", "!"):
                        if sent:
                            sentences.append(sent)
                            sent = []
                    elif re.search("[a-z]",raw):
                        # Preserve an unknown-word barrier rather than joining
                        # ngrams across numbers/compound spellings.
                        sent.append("<unk>")
                if sent:
                    sentences.append(sent)
            yield name, sentences

def sha(path):
    return hashlib.sha256(pathlib.Path(path).read_bytes()).hexdigest()

def write_context(path, table, cap, min_count):
    rows = 0
    with path.open("w",encoding="ascii", newline="\n") as f:
        for context, counts in sorted(table.items()):
            total = sum(counts.values())
            if total < 2:
                continue
            best = sorted(counts.items(), key=lambda kv:(-kv[1],kv[0]))[:cap]
            for word,count in best:
                if count >= min_count:
                    f.write(f"{context}\t{total}\t{word}\t{count}\n")
                    rows += 1
    return rows

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--dictionary", required=True)
    ap.add_argument("--brown", required=True)
    ap.add_argument("--out", type=pathlib.Path, required=True)
    ap.add_argument("--heldout", type=pathlib.Path, required=True)
    ap.add_argument("--sample", type=int, default=240)
    ap.add_argument("--dictionary-source", default="local supplied dictionary; SHA256 recorded")
    ap.add_argument("--corpus-source", default="local supplied Brown corpus; SHA256 recorded")
    args = ap.parse_args()
    lex = read_lexicon(args.dictionary)
    unigram = C.Counter()
    bi, tri = C.defaultdict(C.Counter), C.defaultdict(C.Counter)
    heldout = []
    train_docs = test_docs = 0
    for doc, sentences in brown_documents(args.brown):
        is_test = int(hashlib.sha256(doc.encode()).hexdigest()[:8], 16) % 10 == 0
        if is_test: test_docs += 1
        else: train_docs += 1
        for sentence in sentences:
            prev2 = prev = BOS
            for word in sentence:
                if word in lex:
                    if is_test:
                        heldout.append((prev2, prev, word))
                    else:
                        unigram[word] += 1
                        bi[prev][word] += 1
                        tri[prev2 + " " + prev][word] += 1
                prev2, prev = prev, word
    args.out.mkdir(parents=True,exist_ok=True)
    # Use pseudocount smoothing for unobserved dictionary entries.
    norm = sum(unigram.values()) + .1 * len(lex)
    with (args.out/"words.tsv").open("w",encoding="ascii",newline="\n") as f:
        for word in sorted(lex,key=lambda w:(-unigram[w],w)):
            prior = max(1, round((unigram[word]+.1)*SCALE/norm))
            # sort order uses true score, so no context-free candidate can
            # outrank the top global subset merely because it was omitted.
            f.write(f"{word}\t{prior}\t{digits(word)}\t{'|'.join(sorted(lex[word]))}\n")
    # Re-sort by the integer prior and lexical tie-break used by runtime.
    p = args.out/"words.tsv"
    rows = p.read_text().splitlines()
    rows.sort(key=lambda line:(-int(line.split("\t",2)[1]),line.split("\t",1)[0]))
    p.write_text("\n".join(rows)+"\n", encoding="ascii")
    b = write_context(args.out/"bigrams.tsv",bi,64,1)
    t = write_context(args.out/"trigrams.tsv",tri,32,2)
    rng = random.Random(20261207)
    sample = rng.sample(heldout,min(args.sample,len(heldout)))
    args.heldout.parent.mkdir(parents=True,exist_ok=True)
    with args.heldout.open("w",encoding="ascii",newline="\n") as f:
        for p2,p1,w in sample:
            # Deterministic first variant, not selection based on ranking.
            phones = sorted(lex[w])[0]
            f.write("\t".join((p2+" "+p1,w,phones,digits(w)))+"\n")
    metadata = dict(schema="phonom-model/1",scale=SCALE,words=len(lex),
        pronunciations=sum(map(len,lex.values())), training_documents=train_docs,
        heldout_documents=test_docs, training_in_lexicon_tokens=sum(unigram.values()),
        heldout_in_lexicon_tokens=len(heldout),heldout_sample=len(sample),
        bigram_rows=b,trigram_rows=t,bigram_cap=64,trigram_cap=32,
        dictionary_sha256=sha(args.dictionary),corpus_sha256=sha(args.brown),
        dictionary=args.dictionary_source,
        corpus=args.corpus_source,
        scope="English, CMU North-American phone inventory; Brown edited text; not a speech corpus",
        files={p.name:sha(p) for p in sorted(args.out.glob("*.tsv"))})
    (args.out/"metadata.json").write_text(json.dumps(metadata,indent=2)+"\n")
    print(json.dumps(metadata,indent=2))

if __name__ == "__main__":
    main()
