"""View selected transparent renders over a dark proof background inside Blender."""
import bpy,sys,os
import numpy as np
from pathlib import Path
args=sys.argv[sys.argv.index('--')+1:]
w,h=448,252
rows=(len(args)+1)//2
out=np.empty((rows*h,2*w,4),dtype='f');out[:]=[.041,.048,.085,1]
for i,f in enumerate(args):
 im=bpy.data.images.load(f)
 im.scale(w,h)
 data=np.empty((h,w,4),dtype='f');im.pixels.foreach_get(data.ravel())
 x,y=i%2*w,(rows-1-i//2)*h
 patch=out[y:y+h,x:x+w,:3]
 patch[:]=(data[:,:,3:]*data[:,:,:3]**2.2+(1-data[:,:,3:])*patch**2.2)**(1/2.2)
 bpy.data.images.remove(im)
grid=bpy.data.images.new("Timing",width=w*2,height=h*rows,alpha=True)
grid.pixels.foreach_set(out.ravel())
folder=Path(args[0]).resolve().parent
if folder.name=='frames':folder=folder.parent
folder=folder/'studies'
folder.mkdir(exist_ok=True)
grid.filepath_raw=str(folder/'Timing.png')
grid.file_format='PNG';grid.save()
