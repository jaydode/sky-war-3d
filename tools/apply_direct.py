import pathlib,re,sys
patch=pathlib.Path(sys.argv[1]).read_text().strip()
patch=re.sub(r'^```(?:diff)?\n','',patch);patch=re.sub(r'\n```$','',patch)
idx=patch.find('--- a/')
if idx>0: patch=patch[idx:]
target=pathlib.Path.home()/"workspace/dev/sky-war-3d/main.gd"
src=target.read_text().splitlines()
lines=patch.splitlines();i=0;search_from=0;applied=0
while i<len(lines):
    if not (lines[i].startswith('@@ ') or lines[i]=='@@'): i+=1;continue
    j=i+1;body=[]
    while j<len(lines) and not lines[j].startswith('@@ ') and lines[j]!='@@' and not lines[j].startswith('--- a/'):
        if lines[j].startswith((' ','+','-')) or lines[j]=='':
            body.append(lines[j] if lines[j] else ' ')
        j+=1
    while body and body[-1]==' ': body.pop()
    ctx=[l[1:] for l in body if l.startswith(' ') or l.startswith('-')]
    new=[l[1:] for l in body if l.startswith(' ') or l.startswith('+')]
    pos=None
    for s in range(search_from,len(src)-len(ctx)+1):
        if src[s:s+len(ctx)]==ctx: pos=s;break
    if pos is None:
        for s in range(0,len(src)-len(ctx)+1):
            if src[s:s+len(ctx)]==ctx: pos=s;break
    if pos is None:
        print("NOT FOUND",ctx[:3]);sys.exit(1)
    src[pos:pos+len(ctx)]=new
    search_from=pos+len(new);applied+=1;i=j
target.write_text("\n".join(src)+"\n")
print("applied hunks",applied)
