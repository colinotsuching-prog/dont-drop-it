from pathlib import Path
root=Path(__file__).resolve().parents[1]
for p in list((root/'src').rglob('*.lua')):
 if not p.is_file():continue  # A smaller rebuild may remove old chunks in this listing.
 text=p.read_text()
 if len(text)<180000:continue
 data=text.split('[==[',1)[1].rsplit(']==]',1)[0];directory=p.with_suffix('');directory.mkdir(exist_ok=True)
 for old in directory.glob("Chunk*.lua"):old.unlink()
 requires=[]
 for i,start in enumerate(range(0,len(data),60000),1):
  name=f'Chunk{i:03d}';(directory/(name+'.lua')).write_text('return [==['+data[start:start+60000]+']==]\n');requires.append('require(script.'+name+')')
 (directory/'init.lua').write_text('return game:GetService("HttpService"):JSONDecode(table.concat({'+','.join(requires)+'}))\n');p.unlink()
 print(p.name,len(requires))
