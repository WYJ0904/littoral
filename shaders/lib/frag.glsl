#include "/lib/math.glsl"
#include "/lib/shadow.glsl"
#include "/lib/sky.glsl"
#include "/lib/water.glsl"
#define READ_GRID
#include "/lib/grid.glsl"
#include "/lib/light.glsl"
#include "/lib/melt.glsl"
uniform sampler2D gtexture;
uniform vec4 entityColor;
uniform float alphaTestRef;
uniform int biome_precipitation;
in vec2 tex,lightmap;
in vec4 tint;
in vec3 rel,normalW;
flat in int mid;
#ifdef TRANSPARENT
flat in int glassKind;
flat in vec2 centreUV;
bool joined(ivec3 b){
 int i=paneIndex(b);
 if(i<0)return true;
 uint tag=glaze[i];
 return tag==uint(glassKind)||(tag==0u&&any(greaterThan(abs(b),ivec3(58,28,58))));
}
float outerRim(vec3 p,vec3 n){
 vec3 q=p+fract(cameraPosition)-normalize(normalW)*.024;
 ivec3 b=ivec3(floor(q));
 vec3 f=fract(q);
 float edge=1.;
 for(int i=0;i<3;i++){
  if(abs(n[i])>.55)continue;
  ivec3 v=ivec3(0);v[i]=1;
  if(!joined(b-v))edge=min(edge,f[i]);
  if(!joined(b+v))edge=min(edge,1.-f[i]);
 }
 float width=max(.003,min(.042,length(p)*.00071));
 return 1.-smoothstep(.016-width,.026+width,edge);
}
/* RENDERTARGETS: 3,4,8,9 */
layout(location=0) out vec4 layer;
layout(location=1) out vec4 surface;
layout(location=2) out vec4 optical;
layout(location=3) out vec4 fluid;
#elif defined(FORWARD)
/* RENDERTARGETS: 0 */
layout(location=0) out vec4 color;
#else
/* RENDERTARGETS: 0,1,2 */
layout(location=0) out vec4 color;
layout(location=1) out vec4 geo;
layout(location=2) out vec4 emit;
#endif
void main(){
#ifdef BASIC
 vec4 base=tint;
#else
 vec4 base=texture(gtexture,tex)*tint;
#endif
#if defined(PARTICLE) && defined(SURFACE)
 // The vanilla suspended-water sprite writes an opaque square and depth.
 // Isolate its quantized tint in the particle pass, preserving bubbles,
 // breaking effects, status particles, and the rain layer.
 if(distance(tint.rgb,vec3(.4,.4,.7))<.009)discard;
#endif
 vec3 n=normalW;
 if(dot(n,n)<.01)n=cross(dFdx(rel),dFdy(rel));
 n=normalize(n+vec3(0.,.000001,0.));
 vec3 v=normalize(gbufferModelViewInverse[3].xyz-rel);
 if(dot(n,v)<0.)n=-n;
 float sk=lightmap.y,bl=lightmap.x;
 vec3 w=rel+cameraPosition;
#ifdef TRANSPARENT
 optical=vec4(0.);
 fluid=vec4(0.);
 if(mid==1){
  layer=vec4(max(tint.rgb,vec3(.04)),1.);
  // Retain water hit and skylight even when glass is drawn over it.
  fluid=vec4(length(rel-gbufferModelViewInverse[3].xyz),sk,n.y,1.);
 }else if(mid==2||mid==3){
  vec3 tr=transmission(glassKind,textureLod(gtexture,centreUV,0.).rgb);
  float rim=outerRim(rel,n);
  float scale=glassKind>=80?.67:1.;
  optical=vec4(-log(max(tr,vec3(.012)))*scale,1.);
  layer=vec4(tr,.675+.092*rim+(glassKind>=80?.116:0.));
 }else{
  if(base.a<.01)discard;
  layer=vec4(base.rgb,.01+.46*base.a);
 }
 surface=vec4(n*.5+.5,sk);
#else
 if(base.a<max(.004,alphaTestRef))discard;
#ifdef ENTITY
 base.rgb=mix(base.rgb,entityColor.rgb,entityColor.a);
#endif
 vec3 a=lin(base.rgb);
#ifdef TERRAIN
 // Use derivatives of the atlas texels already sampled for this fragment.
 // Estimate the local tangent-plane slope, limiting it on silhouettes and
 // distant mip levels. Smooth block faces remain smooth.
 vec3 gx=dFdx(rel),gy=dFdy(rel);
 float tone=luma(a);
 float dx=dFdx(tone),dy=dFdy(tone);
 vec3 perturb=gx*dx/max(.00006,dot(gx,gx))+gy*dy/max(.00006,dot(gy,gy));
 perturb-=n*dot(perturb,n);
 float strength=mid==30?.042:(mid==31?.012:(mid>=20&&mid<=26?.013:.029));
 if((mid==0||mid==30||mid==31||mid==32||(mid>=20&&mid<=26))&&lightmap.y+lightmap.x>.004){
  float fade=1.-smoothstep(5.,23.,length(rel));
  n=normalize(n-perturb*strength*fade/max(1.,length(perturb)*.27));
 }
#endif
#if defined(PARTICLE) && defined(SURFACE)
 // Suppress saturated blue on the small vanilla rain splashes.
 if(rain()>.1&&base.b>base.r*1.9&&base.b>base.g*1.32)
  a=mix(a,vec3(.25,.35,.46),rain()*.69);
#endif
 float rough=.84,metal=0.,reflectivity=0.,f=.037;
 bool leaf=(mid==10||mid==11||mid==12);
 if(mid==20||mid==13){rough=.29;metal=.88;reflectivity=.834;}
 if(mid==21){rough=.21;metal=.95;reflectivity=.913;}
 if(mid==22){rough=.37;metal=.79;reflectivity=.751;}
 if(mid==23){rough=.46;metal=.82;reflectivity=.28;}
 if(mid==24||mid==25){rough=mid==24?.16:.23;f=mid==24?.17:.10;reflectivity=.23;}
 if(mid==26){rough=.69;metal=.26;reflectivity=.08;}
 if(mid==30||mid==33||mid==34){rough=.91;f=.022;}
 if(mid==31){rough=.57;f=.055;reflectivity=.05;}
 if(mid==2||mid==3){rough=.12;reflectivity=.25;}
 // The atlas itself provides subtle grain variation. No external maps needed.
 float relief=luma(a);
 rough=clamp(rough*(1.13-.24*relief),.105,.97);
 if(metal>.0)reflectivity*=.896+.131*sqrt(relief);
 float puddle=0.;
#if defined(SURFACE) && defined(TERRAIN)
 if(!leaf&&mid<40&&sk>.84&&wetness>.005&&biome_precipitation==1){
  float wet=sat(wetness*WET_GAIN)*smoothstep(.84,.995,sk)*rainAccess(rel-n*.035);
  float porosity=(mid==30||mid==33||mid==34)?.44:(mid==32?.10:1.);
  float pool=fbm(w.xz*.42)+wet*.248;
  puddle=wet*porosity*smoothstep(.747,.866,pool)*smoothstep(.86,.99,n.y);
  a*=1.-.29*wet*(1.-metal);
  rough=mix(rough,.32,wet*porosity*.76);
  rough=mix(rough,.105,puddle);
  reflectivity=max(reflectivity,wet*.019+puddle*.61);
  if(puddle>.03){
   vec2 wave=drops(w.xz);
   n=normalize(n+vec3(wave.x,0.,wave.y)*puddle*.117);
  }
 }
#endif
 vec3 l=keyDir();
 float nl=sat(dot(n,l));
 vec3 visibility=directVisibility(rel,n,sk,true);
#ifdef SURFACE
 if(sk>.025)visibility*=cloudShade(w,l);
#endif
 float diffuse=leaf?.38+.62*abs(dot(n,l)):nl;
 vec3 ambientTerm=ambient(n,sk);
 if(INDIRECT_GAIN>0.&&dot(rel,rel)<2304.){
  vec3 radiance=diffuseVolume(rel+n*.54);
  ambientTerm+=radiance*INDIRECT_GAIN*(.61-.48*max(0.,n.y));
 }
 vec3 torch=vec3(1.46,.737,.321)*bl*bl*(.46+.84*bl);
 vec3 local=vec3(0.);
 if(bl>.01||mid>=40||length(rel)<25.)local=lightVolume(rel+n*.52);
 float intensity=max(local.r,max(local.g,local.b));
 vec3 chroma=local/max(.0001,intensity);
 float colorWeight=smoothstep(.006,.114,intensity);
 torch=mix(torch,chroma*(bl*bl*1.03+intensity*1.09),colorWeight);
#ifdef END
 // Crystals have no vanilla block-light level.
 torch+=local*vec3(1.15,.69,1.22);
#endif
 vec3 f0=mix(vec3(f),mix(a,sqrt(a),.38),metal);
 vec3 localSpec=vec3(0.);
 if(intensity>.021&&rough<.60)localSpec=nearGloss(rel,n,v,f0,rough,local);
 float handSign=isRightHanded?1.:-1.;
 vec3 handheld=inHand(rel,n,heldItemId,heldBlockLightValue,handSign,v,f0,rough,localSpec);
 handheld+=inHand(rel,n,heldItemId2,heldBlockLightValue2,-handSign,v,f0,rough,localSpec);
 vec3 direct=keyColor()*visibility;

 vec3 rgb=localSpec+a*(ambientTerm+torch+handheld+direct*diffuse)*mix(1.,.45,metal);
 rgb+=min(ggx(n,v,l,rough,f0),vec3(3.6))*direct;
 rgb+=f0*(.18+.32*pow5(1.-sat(dot(n,v))))*(sk+.42*bl)*(1.-rough);
#ifdef END
 rgb+=vec3(.036,.061,.134)*pow5(1.-sat(dot(n,v)))*(.43+.57*visibility);
#endif
 if(leaf)rgb+=a*direct*.24*pow5(sat(-dot(v,l)));
 vec3 source=vec3(0.);
 if(mid>=40&&mid<=48){
  float mask=smoothstep(.20,.72,max(base.r,max(base.g,base.b)));
  if(mid==42||mid==48)mask=.42+.58*mask;
  if(mid==40||mid==41)mask*=smoothstep(.26,.63,max(base.g,base.b));
  source=lamp(mid)*mask*(mid==42?1.68:1.93);
  rgb+=source*(.34+.72*a);
 }
#ifdef TERRAIN
 if(mid==42){
  rgb=molten(w,n,base.rgb,length(rel));
  source=rgb*.79;
 }
 if(mid==49){
  source=vec3(1.32,.24,.032)*smoothstep(.35,.79,base.r)*smoothstep(.06,.4,base.g);
  rgb=a*(ambientTerm+.26*torch+direct*diffuse)+source;
 }
#endif
#ifdef BLOCK_ENTITY
 if(mid==47){
  // Sample a distant directional field and nearer drifting layers on
  // camera-relative rays. Using true world rays keeps perspective stable.
  vec3 look=-v;
  float t=frameTimeCounter;
  vec3 direction=normalize(look+vec3(.037*cos(t*.18),.015*sin(t*.15),.0));
  vec2 plane=vec2(direction.x+.32*direction.z,direction.z+.4*direction.y);
  vec3 haze=textureLod(weatherVolume,direction*.51+vec3(.0,.007*t,.0),0.).rgb;
  float stream=abs(haze.x-.44)+.17*abs(haze.z-.58);
  float veil=exp(-stream*14.);
  rgb=vec3(.015,.009,.051)+vec3(.076,.043,.282)*haze.y;
  rgb+=mix(vec3(.22,.051,.55),vec3(.026,.53,.55),haze.z)*veil*1.65;
  rgb+=vec3(.65,1.21,2.04)*(stars(direction,83.)+.63*stars(look,167.));
  rgb+=vec3(.12,.028,.20)*sq(fbm(plane*24.+t*.028));
  source=vec3(.31,.083,.92)*(.36+veil);
 }
#endif
#ifdef GLOW
 rgb+=a*2.;source+=a*2.;
#endif
#ifdef WEATHER
 rgb=mix(a,vec3(.30,.42,.52),.47)*(.12+day()*.85);
 base.a*=.29;
#endif
#ifdef HAND
 rgb=max(rgb,a*.33);
#endif
 color=vec4(rgb,base.a);
#ifndef FORWARD
 // Reserve the top two material codes for screen-space intersections.
 // The eye-space hand is not a second copy of a world-space weapon.
#ifdef HAND
 reflectivity=1.;
#elif defined(ENTITY)
 reflectivity=251./255.;
#endif
 geo=vec4(n*.5+.5,reflectivity);
 emit=vec4(source,sk);
#ifdef TERRAIN
 // Negative alpha identifies actual lava, while preserving its skylight.
 if(mid==42)emit.a=-2.-sk;
#endif
#endif
#endif
}
