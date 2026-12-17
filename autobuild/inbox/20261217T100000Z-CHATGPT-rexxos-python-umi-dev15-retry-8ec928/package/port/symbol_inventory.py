"""Map actual final-link unresolved entries to source archive members.
Names present only in linker or integration objects have no archive owner."""
import collections,pathlib,subprocess,sys
closure,output,*archives=map(pathlib.Path,sys.argv[1:])
missing={row.split()[-1] for row in subprocess.check_output(['nm','-u',closure],text=True).splitlines() if ' U ' in row}
owners=collections.defaultdict(set)
for archive in archives:
    for line in subprocess.check_output(['nm','-A','-u',archive],text=True).splitlines():
        fields=line.split()
        if len(fields)==3 and fields[1]=='U' and fields[2] in missing:
            member=fields[0].rstrip(':').rsplit(':',1)[-1]
            owners[fields[2]].add(archive.name+':'+member)
output.write_text('symbol\tarchive_members\n'+''.join(n+'\t'+','.join(sorted(owners[n]))+'\n' for n in sorted(missing)))
print(f'{len(missing)} entries; {sum(bool(owners[n]) for n in missing)} have core/archive owners')
counts=collections.Counter(x for n in missing for x in owners[n])
for name,count in counts.most_common(16):print(count,name)
