"""Compare visible footprints in a fixed top-down receiver view at each time."""
import numpy as np,sys,csv,json
from PIL import Image
from pathlib import Path
w=Path(__file__).parent
def match(tag,times,sc,out=None):
 rows=[]
 for t in times:
  paths=[sc/(tag+'_'+k+str(t)+'.png') for k in ['empty','stone','red']]
  if not all(p.exists() for p in paths):continue
  def read(p):
   return np.array(Image.open(p).crop((72,245,1848,813)),np.float32)[:,:,1]
  a=read(paths[0]);y,x=np.indices(a.shape,dtype=np.float32);x+=72;y+=245
  valid=(abs(x-960)>70)|(abs(y-540)>37)
  masks=[]
  for p in paths[1:]:
   diff=a-read(p); diff-=np.median(diff[valid])
   level=np.percentile(diff[valid],99.86)
   mask=valid&(diff>max(5.,level*.50))
   masks.append(mask)
  P,Q=masks
  def center(m):return np.array([x[m].mean()-959.5,y[m].mean()-539.5])
  a,b=center(P),center(Q)
  rows.append([t,int(P.sum()),int(Q.sum()),*np.round(a,2),*np.round(b,2),round(float(np.linalg.norm(a-b)),2),round(float((P&Q).sum()/(P|Q).sum()),4)])
  print(*rows[-1])
 if out:
  with out.open("w",newline="") as fp:
   c=csv.writer(fp);c.writerow(['tick','opaque_px','glass_px','opaque_x','opaque_y','glass_x','glass_y','centroid_delta_px','visible_IoU']);c.writerows(rows)
