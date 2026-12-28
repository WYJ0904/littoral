import numpy as np,sys,csv
from PIL import Image
from pathlib import Path
w=Path(__file__).parent
def line_metrics(p):
 # First upward intensity transition at the white strip on the black wall.
 a=np.asarray(Image.open(p).crop((656,234,1008,330)),dtype='float64')[:,:,1]
 edge=(a>100).argmax(axis=0)
 x=np.arange(len(edge))
 if np.any(edge<6) or np.any(edge>len(a)-7):
  print('reject',p,edge.min(),edge.max());return
 line=a[edge[None,:]+np.arange(-6,7)[:,None],x[None,:]]
 low=line[:2].mean(0);high=line[-2:].mean(0)
 if (high-low).min()<55:print('low contrast',p);return
 f=np.clip((line-low)/(high-low),0,1)
 depth=edge+7-f.sum(0)
 fit=np.polyval(np.polyfit(x,depth,1),x)
 error=np.sqrt(np.mean((fit-depth)**2))
 width=np.mean((4*f*(1-f)).sum(0))
 return [error,width,np.mean(high-low),np.mean(depth),np.std(depth)]
def analyse(tag,sc,output=None):
 rows=[]
 for run in ['static','drift','rotate','run']:
  vals=[]
  for p in sorted(sc.glob(tag+'_'+run+'_*.png')):
   v=line_metrics(p)
   if v is not None:vals.append(v);rows.append([tag,run,p.stem]+v)
  if vals:
   a=np.array(vals)
   print(tag,run,len(vals),np.round(a[:,:3].mean(0),4),'height',np.round([a[:,3].min(),a[:,3].max(),np.std(a[:,3])],3))
 return rows
