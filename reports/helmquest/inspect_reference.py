import sys, json
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'report_tools'))
import pymupdf as fitz
sys.stdout.reconfigure(encoding='utf-8', errors='replace')
out = Path(__file__).parent
ref = fitz.open(r'C:\Users\kevin\Downloads\VISTA Progress-Report.pdf')
text = []
styles = []
for i, page in enumerate(ref):
    text.append(f'\n--- PAGE {i+1} ---\n{page.get_text()}')
    spans = [s for b in page.get_text('dict')['blocks'] if 'lines' in b for l in b['lines'] for s in l['spans']]
    styles.append({'page':i+1,'size':list(page.rect),'spans':[{'font':s['font'],'size':s['size'],'bbox':s['bbox'],'text':s['text']} for s in spans]})
    if i < 2 or i == len(ref)-1:
        page.get_pixmap(matrix=fitz.Matrix(1.3,1.3)).save(out / f'reference-page-{i+1}.png')
(out/'reference-text.txt').write_text(''.join(text),encoding='utf8')
(out/'reference-layout.json').write_text(json.dumps(styles,indent=2),encoding='utf8')
print('REFERENCE PAGES',len(ref))
print('Body fonts:', sorted({(s['font'], round(s['size'],1)) for p in styles for s in p['spans'] if s['bbox'][1] > 130 and s['bbox'][3] < 840}))
ref[0].get_pixmap(matrix=fitz.Matrix(2,2),clip=fitz.Rect(0,0,612,121)).save(out/'institution-header.png')
ref[0].get_pixmap(matrix=fitz.Matrix(2,2),clip=fitz.Rect(0,852,612,936)).save(out/'institution-footer.png')
chapter = fitz.open(r'C:\Users\kevin\3D Simulation\capstone-main\HelmQuest Chapt 1&2.pdf')
(out/'chapter-background.txt').write_text('\n'.join(p.get_text() for p in chapter),encoding='utf8')
print('CHAPTER PAGES',len(chapter))
print('\n'.join(chapter[i].get_text() for i in range(min(3,len(chapter)))))
