from pathlib import Path
import ast,json
root=Path(__file__).resolve().parent
source=(root/'build_taskbook.py').read_text(encoding='utf-8')
cfg=json.loads((root/'revision.json').read_text(encoding='utf-8'))
tree=ast.parse(source)
lines=source.splitlines(keepends=True)
changes=[]
for node in tree.body:
 if isinstance(node,ast.Assign) and isinstance(node.targets[0],ast.Name):
  name=node.targets[0].id
  if name in ['tasks','contents']:
   changes.append((node.lineno-1,node.end_lineno,name+'='+repr(cfg[name])+'\n'))
  if name=='stages':
   old=ast.literal_eval(node.value)
   new=[(title,desc) for (title,_),desc in zip(old,cfg['stage_descriptions'])]
   changes.append((node.lineno-1,node.end_lineno,'stages='+repr(new)+'\n'))
for start,end,value in sorted(changes,reverse=True):lines[start:end]=[value]
source=''.join(lines)
source=source.replace('本科毕业设计任务书_神经接收机_审阅稿.docx','本科毕业设计任务书_神经接收机_具体方案修改版.docx')
source=source.replace("TMP/'content.json'","TMP/'content_revision.json'")
exec(compile(source,str(root/'build_revision.py'),'exec'))
