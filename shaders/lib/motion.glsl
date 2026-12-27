// A tapered displacement shared by terrain and shadow draws. Only the
// top vertices of a fluid block are displaced, never the lower seam.
vec3 waveVertex(vec3 rel){
 vec3 p=rel+cameraPosition;
 float t=frameTimeCounter;
 float top=smoothstep(.54,.87,fract(p.y+.002));
 float r=length(rel);
 float gain=top*smoothstep(.73,3.5,r)*(1.-smoothstep(49.,121.,r));
 float swell=.041*sin(dot(p.xz,vec2(.46,.149))+t*.88)+.024*sin(dot(p.xz,vec2(-.28,.69))-t*1.22);
 rel.y+=swell*gain*min(WAVE_GAIN,1.43);
 return rel;
}
vec3 wind(vec3 p,int id,float upper){
 vec3 w=p+cameraPosition;
 if(id==10||id==11||id==12){
  float a=frameTimeCounter*1.85+dot(w.xz,vec2(.65,.33));
  float gust=sin(a)+.38*sin(2.12*a+w.z)+.32*sin(.36*a+w.x);
  float k=(id==11?.028:(id==12?.049:.089)*upper)*(1.+rain())*WIND_GAIN;
  p.xz+=k*vec2(gust,.61*sin(a+1.3));
 }
 return p;
}
