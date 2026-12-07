#!/usr/bin/env python3
"""Build-time OEWN 2025 vocabulary hydration for a private Boston source copy.

No runtime Python, no corpus fitting, no changes to the published graph. Noun and selected adjective
senses, rank, hypernym/instance, domain_topic and part-of edges are retained. Reuse
Boston's existing synset and explicit anchor mappings exactly. New source names
follow Boston v0.40 import convention, but remain provisional until upstream
accepts them. The topic runtime reads actual compiled Boston Concept objects.
"""
import argparse, collections, json, re, shutil, subprocess
from pathlib import Path
import yaml

def tokens(s):
    return re.findall(r"[a-z0-9]+", s.lower())

def forms(s):
    out = {s}
    prefix, _, w = s.rpartition(" ")
    for suf, replacement in (("ies","y"),("ves","f"),("ves","fe"),("es",""),("s","")):
        if w.endswith(suf) and len(w)>len(suf)+1:
            out.add((prefix+" "+w[:-len(suf)]+replacement).strip())
    irregular={"men":"man","women":"woman","children":"child","feet":"foot","teeth":"tooth","mice":"mouse","geese":"goose"}
    if w in irregular: out.add((prefix+" "+irregular[w]).strip())
    return out

def captions(path):
    stamp="0:00"; rows=[]
    for line in path.read_text(encoding="utf-8-sig").splitlines():
        line=line.strip()
        if not line or line.startswith("Chapter ") or line=="Sync to video time": continue
        if re.fullmatch(r"(?:\d+:)?\d+:\d\d",line):
            stamp=line; continue
        if re.fullmatch(r"(?:\d+ hours?,? )?(?:\d+ minutes?,? )?\d+ seconds?|\d+ minutes?",line): continue
        if "|" in line: line=line.replace("|"," ")
        rows.append((stamp,line))
    return rows

def records(path):
    return [x.strip().split("|") for x in path.read_text(encoding="utf-8",errors="replace").splitlines() if x.strip() and not x.lstrip().startswith("#")]

def main():
    a=argparse.ArgumentParser()
    a.add_argument("--wordnet",type=Path,required=True)
    a.add_argument("--boston",type=Path,required=True)
    a.add_argument("--topics",type=Path,required=True)
    a.add_argument("--text",type=Path,required=True)
    a.add_argument("--out",type=Path,required=True)
    q=a.parse_args()
    if q.out.exists(): raise SystemExit("output must be a new directory")
    d=q.wordnet/"src/yaml"
    rows=captions(q.text)
    if not rows: raise SystemExit("no text")
    seen=set()
    for _,txt in rows:
        ws=tokens(txt)
        for i in range(len(ws)):
            for n in range(1,min(5,len(ws)-i)+1):
                seen.add(" ".join(ws[i:i+n]))
    wanted=set().union(*(forms(w) for w in seen))
    anchors=records(q.boston/"wordnet/anchors.src")
    wanted.update(" ".join(tokens(x[0])) for x in anchors if x[1]=="n")
    # Parse only lexical blocks needed by this input, not a training corpus.
    topics=records(q.topics)
    roots={sid for topic,parent,ids in topics for sid in ids.split()}
    entries={}
    for f in sorted(d.glob("entries-*.yaml")):
        raw=f.read_text()
        for block in re.split(r"(?m)(?=^[^ \t\n#][^\n]*:\s*$)",raw):
            if not block.strip() or block.startswith("#"): continue
            first=block.splitlines()[0].rstrip(":").strip().strip("'").strip('"')
            key=" ".join(tokens(first))
            if key not in wanted: continue
            try: item=yaml.load(block,Loader=yaml.CSafeLoader)
            except yaml.YAMLError: continue
            if not isinstance(item,dict):continue
            for lemma, bypos in item.items():
                if not isinstance(bypos,dict):continue
                for pos, info in bypos.items():
                    ids=[s["synset"] for s in info.get("sense",[])]
                    if not pos.startswith("n"):
                        # Only adjective families with an explicitly authorised
                        # OEWN topic anchor enter this projection. Preserve all
                        # senses of that adjective, not just the anchor.
                        if not pos.startswith("a") or not roots.intersection(ids):continue
                    if ids:
                        target=entries.setdefault(" ".join(tokens(lemma)),[])
                        target.extend(i for i in ids if i not in target)
    syn={}
    for f in sorted(list(d.glob("noun.*.yaml"))+list(d.glob("adj.*.yaml"))):
        syn.update(yaml.load(f.read_text(),Loader=yaml.CSafeLoader))
    oldmap=dict(records(q.boston/"wordnet/wn_map.words"))
    mapping=dict(oldmap)
    taken={r[0] for f in [q.boston/"concepts.src",q.boston/"wordnet/concepts_wn.src"] for r in records(f)}
    for lemma,pos,rank,gloss in anchors:
        if pos!="n":continue
        ids=[i for i in entries.get(" ".join(tokens(lemma)),[]) if i.endswith("-n")]
        if len(ids)>=int(rank) and gloss in taken:
            sid=ids[int(rank)-1]
            if sid in mapping and mapping[sid]!=gloss: raise SystemExit("Boston anchor map conflict "+sid)
            mapping[sid]=gloss
    missing=roots-syn.keys()
    if missing: raise SystemExit("missing topic synsets: "+repr(missing))
    lex=[]
    for w in sorted(seen):
        if w in entries: lemma=w
        else:
            matches=sorted(forms(w)&entries.keys(),key=lambda x:(-len(x),x))
            if not matches:continue
            lemma=matches[0]
        ids=entries[lemma]
        if ids: lex.append((w,lemma,ids))
    requested=roots|{sid for _,_,ids in lex for sid in ids}
    closure=set(); edges=set()
    def visit(sid):
        if sid in closure or sid not in syn:return
        closure.add(sid)
        node=syn[sid]
        for kind in ("hypernym","instance_hypernym","domain_topic"):
            for dest in node.get(kind,[]):
                if dest not in syn:continue
                edges.add((sid,kind,dest,"1"));visit(dest)
    for sid in sorted(requested): visit(sid)
    # A part may support the topic of its whole, never become a subtype of it.
    # Only verified parts of a configured topic branch are used, at lower
    # weight and never recursively followed as part-of chains.
    from functools import lru_cache
    @lru_cache(maxsize=None)
    def reaches_root(sid):
        pending=[sid]; seen2=set()
        while pending:
            node=pending.pop()
            if node in roots:return True
            if node in seen2 or node not in syn:continue
            seen2.add(node)
            for kind in ("hypernym","instance_hypernym","domain_topic"):
                pending.extend(syn[node].get(kind,[]))
        return False
    inverse=collections.defaultdict(set)
    for whole,obj in syn.items():
        for part in obj.get("mero_part",[]):
            if part in requested: inverse[part].add(whole)
    for part,wholes in sorted(inverse.items()):
        for whole in sorted(wholes):
            if reaches_root(whole):
                edges.add((part,"part_of",whole,format(0.5/len(wholes),".9g")))
                visit(whole)
    extra=[]
    def ensure(sid):
        if sid in mapping:return mapping[sid]
        node=syn[sid]
        base=node["members"][0].lower().replace(" ","-").replace("'","").replace("|","-")
        name=base if base not in taken else base+"~"+sid
        if name in taken:raise SystemExit("name collision "+sid)
        taken.add(name);mapping[sid]=name
        parents=node.get("hypernym",[])+node.get("instance_hypernym",[])
        if node.get("partOfSpeech") in ("a","s"):
            at=node.get("attribute",[])
            parent=ensure(at[0]) if at and at[0] in syn else "quality"
        else: parent=ensure(parents[0]) if parents and parents[0] in syn else "thing"
        extra.append((name,parent,sid))
        return name
    for sid in sorted(closure):ensure(sid)
    q.out.mkdir(parents=True)
    (q.out/"wordnet").mkdir()
    for f in ("concepts.src","lexicon.src","lexicon_uk.src","rules.src"):
        shutil.copyfile(q.boston/f,q.out/f)
    for f in ("concepts_wn.src","lexicon_wn.src","wn_map.words"):
        shutil.copyfile(q.boston/"wordnet"/f,q.out/"wordnet"/f)
    with (q.out/"wordnet/concepts_wn.src").open("a",encoding="utf-8") as s:
        s.write("\n# OEWN 2025 provisional topic-analysis overlay (local only)\n")
        for name,parent,sid in extra:s.write(f"# wn {sid}\n{name}|{parent}|\n")
    with (q.out/"wordnet/wn_map.words").open("a",encoding="utf-8") as s:
        s.write("\n")
        for sid,name in sorted(mapping.items()):
            if sid not in oldmap:s.write(f"{sid}|{name}\n")
    (q.out/"graph-topics.txt").write_text(q.topics.read_text())
    (q.out/"projection-lexicon.txt").write_text("".join(f"{w}|{lemma}|{' '.join(ids)}\n" for w,lemma,ids in lex))
    (q.out/"projection-edges.txt").write_text("".join("|".join(e)+"\n" for e in sorted(edges)))
    (q.out/"captions.txt").write_text("".join(f"{t}|{s}\n" for t,s in rows))
    try: rev=subprocess.check_output(["git","-C",str(q.wordnet),"rev-parse","HEAD"],text=True).strip()
    except subprocess.CalledProcessError: rev="unknown"
    meta={"source":"Open English WordNet 2025","revision":rev,"captions":len(rows),"tokens":sum(len(tokens(s)) for _,s in rows),"lexical_forms":len(lex),"synsets":len(closure),"new_concepts":len(extra),"edges":len(edges),"topics":len(topics),"license":"CC BY 4.0 and Princeton WordNet license","method":"noun and explicitly anchored adjective families, all senses; typed part-of; up to five-word phrases; no fitting"}
    (q.out/"provenance.json").write_text(json.dumps(meta,indent=2)+"\n")
    print(json.dumps(meta,indent=2))

if __name__=="__main__":main()
