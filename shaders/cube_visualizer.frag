#include <flutter/runtime_effect.glsl>
uniform vec2 uSize;
uniform float uTime;
uniform float uBass;
uniform float uMid;
uniform float uTreble;
uniform float uEnergy;
uniform float uWorld;
out vec4 fragColor;
#define PI 3.14159265359

float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.0),f.x),f.y);}
void main(){
 vec2 uv=FlutterFragCoord().xy/uSize;
 vec2 p=(uv-.5)*vec2(uSize.x/uSize.y,1.0);
 float t=uTime*(.22+uEnergy*.18), b=clamp(uBass,0.,1.), m=clamp(uMid,0.,1.), h=clamp(uTreble,0.,1.);
 float r=length(p), a=atan(p.y,p.x);
 vec3 c=vec3(.008,.012,.035);
 float n=noise(p*8.+t*.2);
 if(uWorld<.5){ // Galaxy Universe
   float arms=5.+floor(m*4.); float s=sin(a*arms+log(r+.025)*(5.+b*4.)-t);
   float stars=pow(hash(floor(uv*vec2(420,760))),22.);
   c=mix(c,vec3(.34,.18,.92),pow(max(0.,.5+.5*s*sin(r*26.-t*2.)),4.));
   c+=vec3(.35,.75,1.)*stars*(.5+h);
 }else if(uWorld<1.5){ // Cosmic Collision
   float d1=length(p-vec2(sin(t)*.18,0)),d2=length(p+vec2(sin(t)*.18,0));
   float wave=sin(d1*42.-t*4.)+sin(d2*42.-t*4.);
   c+=vec3(.15,.55,1.)*exp(-abs(wave)*2.)*(.4+b);
   c+=vec3(1.,.18,.48)*exp(-d1*7.)*.5;
 }else if(uWorld<2.5){ // Space Journey
   vec2 q=p/(abs(p.y)+.18); float stars=pow(hash(floor((q+vec2(t*2.,t))*18.)),18.);
   c=mix(c,vec3(.04,.18,.42),.3+ .2*sin(t+q.x));
   c+=vec3(.7,.85,1.)*stars*(.5+h);
 }else if(uWorld<3.5){ // Ocean World
   float wave=sin(p.x*9.+t*1.4+sin(p.y*8.-t))*0.5+sin(p.x*17.-t*1.8)*.25;
   float crest=smoothstep(.05,.22,wave-p.y*2.);
   c=mix(vec3(.005,.025,.10),vec3(.02,.55,.72),crest);
   c+=vec3(.15,.75,1.)*pow(max(0.,1.-abs(wave-p.y*2.)*8.),5.)*(.4+b);
 }else if(uWorld<4.5){ // Storm & Fire
   float fire=noise(vec2(p.x*5.,p.y*8.-t*2.))*(.6+.4*sin(p.x*12.+t));
   float bolt=pow(max(0.,sin(p.x*24.+sin(p.y*12.+t)*3.)),35.);
   c=mix(vec3(.015,.01,.045),vec3(1.,.18,.025),smoothstep(.15,.8,fire-p.y*.6));
   c+=vec3(.55,.8,1.)*bolt*(.5+h);
 }else if(uWorld<5.5){ // Swargaloka
   float rays=pow(max(0.,cos(a*12.+t*.2)),12.)*exp(-r*1.3);
   c=mix(vec3(.025,.012,.09),vec3(.85,.55,.18),rays*(.7+b));
   c+=vec3(.4,.25,.9)*exp(-abs(p.x-sin(p.y*5.+t)*.12)*18.)*.35;
 }else if(uWorld<6.5){ // Nature World
   float hills=sin(p.x*5.+t*.15)*.12+sin(p.x*11.)*.04;
   float sun=exp(-length(p-vec2(.2,.22))*8.);
   c=mix(vec3(.005,.035,.04),vec3(.04,.28,.12),smoothstep(-.2,.2,p.y-hills));
   c+=vec3(1.,.65,.22)*sun;
   c+=vec3(.1,.5,.18)*n*.25;
 }else if(uWorld<7.5){ // Neon Dimension
   float grid=pow(max(0.,sin(p.x*28.)*sin(p.y*28.)),18.);
   float rings=pow(max(0.,sin(r*34.-t*2.)),10.);
   c=vec3(.015,.005,.06)+vec3(.1,.9,1.)*grid*(.4+h)+vec3(1.,.05,.65)*rings*(.4+b);
 }else if(uWorld<8.5){ // Liquid Dreams
   float flow=sin(p.x*8.+sin(p.y*7.+t)*2.)+cos(p.y*11.-t*1.3);
   c=mix(vec3(.015,.02,.08),vec3(.35,.12,.8),smoothstep(-1.,1.5,flow));
   c=mix(c,vec3(.08,.8,.9),smoothstep(.7,1.7,flow+h*.4));
 }else{ // NeuroFocus
   float kale=abs(sin(a*8.+t*.15)*cos(r*34.-t*.5));
   float rings=abs(sin(r*42.+kale*5.-t));
   c=mix(vec3(.01,.015,.05),vec3(.18,.55,.8),pow(kale*rings,3.));
   c+=vec3(.8,.3,.9)*pow(max(0.,1.-abs(fract(r*8.)-.5)*8.),8.)*(.3+h);
 }
 c*=.86+.14*sin(t*2.+b*4.);
 fragColor=vec4(c,1.);
}