// Cooled islands follow a warped flow. Vertical faces carry the same thermal
// pattern downwards. Keep the atlas' animated luminance as a fine-scale term.
float bankCooling(vec3 rel){
 ivec3 b=voxel(rel);
 if(!insideGrid(b-1)||!insideGrid(b+1))return 0.;
 vec2 f=fract(rel.xz+fract(cameraPosition.xz));
 int i=indexOf(b);
 vec2 mask=vec2(1.);
 uint a=material(i-1),c=material(i+1),d=material(i-2048),e=material(i+2048);
 if(a!=42u&&!passable(a))mask.x=f.x;
 if(c!=42u&&!passable(c))mask.x=min(mask.x,1.-f.x);
 if(d!=42u&&!passable(d))mask.y=f.y;
 if(e!=42u&&!passable(e))mask.y=min(mask.y,1.-f.y);
 float fade=1.-smoothstep(20.,30.,max(max(abs(rel.x),abs(rel.z)),abs(rel.y)*2.));
 return fade*(1.-smoothstep(.0,.57,min(mask.x,mask.y)));
}
vec3 molten(vec3 world,vec3 n,vec3 base,float dist){
 float t=frameTimeCounter;
 bool side=abs(n.y)<.6;
 vec2 p=side?vec2(abs(n.x)>.5?world.z:world.x,world.y):world.xz;
 p+=side?vec2(0.,t*.69):vec2(.037,-.024)*t;
 vec2 curl=vec2(noise2(p*.64+.088*t),noise2(p.yx*.52-.071*t))-.5;
 vec2 q=p+curl*1.26;
 if(side)q.y*=.48;
 float hot=fbm(q*.81-t*.039);
 float veins=abs(noise2(q*1.51+hot*2.1+t*.055)-.49);
 float fine=1.-smoothstep(18.,72.,dist);
 float cracks=(1.-smoothstep(.014,.077,veins))*(.38+.62*fine);
 float v=hot+.21*cracks+.12*(base.g-.50)+.12*(noise2(q*6.8)-.5)*fine;
 float edge=side?0.:bankCooling(world-cameraPosition-n*.08);
 v-=edge*(.14+.16*noise2(q*3.4));
 float core=smoothstep(.57,.9,v);
 float skin=smoothstep(.282,.515,v);
 vec3 crust=vec3(.137,.019,.009)*(.65+.7*base.g);
 vec3 glow=mix(vec3(1.21,.096,.007),vec3(3.24,.51,.025),smoothstep(.35,.7,v));
 glow+=core*vec3(1.96,1.12,.173);
 return mix(crust,glow,skin)*(.81+.33*base.g);
}
