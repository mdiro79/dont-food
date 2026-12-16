"""Run with Pillow + libraqm and Noto Sans Arabic installed on Linux."""
from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
import re
p=Path(__file__).parent
rows=re.findall(r'^## (.+)\n(.+)',(p.parent/'roadmap.md').read_text(),re.M)
assert len(rows)==8
im=Image.new('RGB',(1400,1690),'#161529')
d=ImageDraw.Draw(im)
def label(x,y,t,size,color,bold=False):
    f=ImageFont.truetype('/usr/share/fonts/truetype/noto/NotoSansArabic-'+('Bold' if bold else 'Regular')+'.ttf',size)
    assert d.textlength(t,font=f)<x-52,t
    d.text((x,y),t,font=f,fill=color,anchor='rm',direction='rtl')
gold='#ffc780'
mint='#86ded1'
d.ellipse((80,45,204,169),fill=gold)
d.ellipse((116,27,222,133),fill='#161529')
label(1310,80,'نقشه‌راه توسعه',62,gold,True)
label(1310,165,'از حیاط روستا تا انقلاب صنعتی',33,'#f8ece0')
d.line((1260,285,1260,1520),fill='#776c92',width=5)
for i,(title,desc) in enumerate(rows):
    y=300+i*168+(60 if i>=4 else 0)
    c=mint if i<4 else gold
    d.rounded_rectangle((70,y-71,1175,y+71),20,fill='#232b40' if i<4 else '#32283f')
    d.ellipse((1240,y-20,1280,y+20),fill=c)
    label(1134,y-32,title,36,c,True)
    label(1134,y+29,desc,29,'#fff6ee')
label(1140,918,'اولین نسخهٔ قابل‌بازی   ـ   یک روستا، یک اختراع، یک پرونده',26,mint,True)
im.save(p/'roadmap.png')
import json,base64,html
steps=[s.split('|') for s in (p/'steps.txt').read_text().splitlines()]
assert len(steps)==32 and all(len(s)==6 for s in steps)
hero=Image.open(p/'valley.jpg')
im=Image.new('RGB',(2200,7780),'#101929')
d=ImageDraw.Draw(im)
im.paste(hero.resize((2200,1238)))
label(2100,1330,'نقشه‌راه مهندسی   ـ   توسعهٔ بازی',70,gold,True)
md=['# دفتر توسعه ـ نقشه‌راه مهندسی','[نقشهٔ بزرگ](art/atlas.png) · [نمای کلی](roadmap.md) · [نسخهٔ تعاملی](atlas.html)','فایل HTML را دانلود و در مرورگر باز کن. تیک‌های شخصی در مرورگر ذخیره می‌شوند. برای ثبت رسمی، تیک‌های همین سند را با شاهد آزمون در گیت به‌روز کن. هر ایستگاه پس از آزمون قبلی شروع می‌شود.']
for i,(title,_) in enumerate(rows):
    y=1450+i*785
    c=mint if i<4 else gold
    label(2100,y,title,49,c,True)
    md+=['','## '+title]
    for j in range(4):
        k=4*i+j
        name,*tasks,test=steps[k]
        ident=f'S{k+1:02}'
        dep=f'S{k:02}' if k else 'شروع آزاد'
        md+=['',f'### {ident} ـ {name}',f'پیش‌نیاز — {dep}','']+[f'- [ ] {ident}.{n+1} {t}' for n,t in enumerate(tasks)]+['- [ ] آزمون پایان — '+test]
        x=1120 if j%2==0 else 60
        a=y+55+(j//2)*335
        d.rounded_rectangle((x,a,x+1020,a+310),22,fill='#1d3040' if i<4 else '#30283a')
        def line(off,t,col,size):
            while True:
                f=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',size)
                if d.textlength(t,font=f)<935:break
                size-=1
            d.text((x+975,a+off),t,font=f,anchor='rm',direction='rtl',fill=col)
        line(39,ident+'   ـ   '+name,c,36)
        for n,t in enumerate(tasks):line(94+n*42,'□  '+t,'#fff6ee',28)
        line(268,'آزمون  ـ  '+test,gold,27)
im.save(p/'atlas.png')
tasks_path=p.parent/'tasks.md'
checked=set()
if tasks_path.exists():
    checked={line.replace('- [x]', '- [ ]',1) for line in tasks_path.read_text().splitlines() if line.startswith('- [x]')}
tasks_path.write_text('\n'.join(line.replace('- [ ]','- [x]',1) if line in checked else line for line in md)+'\n')
data=json.dumps([[r[0],steps[i*4:i*4+4]] for i,r in enumerate(rows)],ensure_ascii=False)
(p.parent/'atlas.html').write_text((p/'template.html').read_text().replace('DATA_HERE',data).replace('HERO_HERE',base64.b64encode((p/'valley.jpg').read_bytes()).decode()))
