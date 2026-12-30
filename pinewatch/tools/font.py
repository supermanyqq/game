"""Build the renamed OFL Chinese subset from all user-facing source strings."""
from fontTools.ttLib import TTFont
from fontTools import subset
from pathlib import Path
import sys
root=Path(__file__).resolve().parent.parent
text="".join(p.read_text() for area in ['ui','core','view'] for p in (root/area).glob('*.gd'))
for p in [root/'main.gd',root/'project.godot']:
    if p.exists(): text+=p.read_text()
text+='１２３４５６７８９０＋－％〇一二三四五六七八九十★☆／→←…·×「」。，？！　：'
f=TTFont(sys.argv[1],fontNumber=2)
points=set(map(ord,text))|set(range(32,127))
missing=points-set(f.getBestCmap())
print("Font subset",len(points),"missing", [chr(i) for i in missing if i>31])
s=subset.Subsetter()
s.populate(unicodes=points)
s.subset(f)
names={1:'Woodland SC',2:'Bold',3:'WoodlandSC-Bold',4:'Woodland SC Bold',6:'WoodlandSC-Bold',16:'Woodland SC',17:'Bold'}
for n in f['name'].names:
    if n.nameID in names:n.string=names[n.nameID].encode(n.getEncoding())
if 'CFF ' in f:
    c=f['CFF '].cff
    c.fontNames=['WoodlandSC-Bold']
    c.topDictIndex[0].FamilyName=names[1]
    c.topDictIndex[0].FullName=names[4]
f.save(root/'art'/'WoodlandSC.otf')
