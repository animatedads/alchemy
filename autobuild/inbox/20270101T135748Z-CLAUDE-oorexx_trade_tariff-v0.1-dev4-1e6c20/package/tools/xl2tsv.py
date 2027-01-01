# xl2tsv.py IN.xlsx OUT.tsv -- every sheet, one line for each row, as text. Claude (Opus 5.6), 2027-01-01.
import openpyxl,sys,datetime
wb=openpyxl.load_workbook(sys.argv[1],read_only=True); o=open(sys.argv[2],'w'); n=0
def s(v):
    if v is None: return ''
    if isinstance(v,datetime.datetime): return v.strftime('%Y-%m-%d')
    return ' '.join(str(v).split())
for w in wb.worksheets:
    w.reset_dimensions()
    for r in w.iter_rows(values_only=True): o.write('\t'.join(s(v) for v in r).rstrip('\t')+'\n'); n+=1
print(sys.argv[2],[w.title for w in wb.worksheets][:4],n)
