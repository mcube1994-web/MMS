#include <flutter/runtime_effect.glsl>
uniform vec2 uSize;
uniform float uTime;
uniform float uBass;
uniform float uMid;
uniform float uTreble;
uniform float uEnergy;
uniform float uWorld;
uniform vec2 uTouch;
uniform float uTouchStrength;
uniform float uZoom;
uniform float uRotation;
uniform float uGalaxyBlend;
out vec4 fragColor;
#define PI 3.14159265359

float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p);
float fbm(vec2 p){
 float value=0.0, amplitude=0.5;
 for(int i=0;i<5;i++){
  value+=amplitude*noise(p);
  p=p*2.03+vec2(17.1,9.2);
  amplitude*=0.48;
 }
 return value;
}
float starLayer(vec2 p,float density){
 vec2 cell=floor(p*density);
 vec2 local=fract(p*density)-.5;
 float seed=hash(cell);
 float radius=mix(.018,.11,hash(cell+7.3));
 float star=1.0-smoothstep(radius*.25,radius,length(local));
 return star*pow(seed,18.0);
}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.0),f.x),f.y);}
float segmentMask(vec2 p, vec2 a, vec2 b, float width){
 vec2 pa=p-a, ba=b-a;
 float h=clamp(dot(pa,ba)/max(dot(ba,ba),.00001),0.0,1.0);
 return 1.0-smoothstep(width,width+.006,length(pa-ba*h));
}
float discMask(vec2 p, vec2 center, float radius){
 return 1.0-smoothstep(radius-.003,radius+.003,length(p-center));
}

float stickmanParty(vec2 q, float phase){
 float bounce=abs(sin(phase*2.0))*.13;
 float sway=sin(phase)*.22;
 float armL=sin(phase+1.0)*.25;
 float armR=sin(phase+2.2)*.25;
 float head=discMask(q,vec2(sway*.22,.37+bounce),.105);
 float body=segmentMask(q,vec2(0.0,.25+bounce),vec2(sway*.35,-.16+bounce),.026);
 float arms=segmentMask(q,vec2(0.0,.16+bounce),vec2(-.30+armL,.34+armL*.35+bounce),.023)
           +segmentMask(q,vec2(0.0,.16+bounce),vec2(.30+armR,.34-armR*.3+bounce),.023);
 float legs=segmentMask(q,vec2(sway*.35,-.16+bounce),vec2(-.22+sin(phase*1.7)*.18,-.48+bounce),.026)
           +segmentMask(q,vec2(sway*.35,-.16+bounce),vec2(.22+cos(phase*1.7)*.18,-.48+bounce),.026);
 return clamp(head+body+arms+legs,0.0,1.0);
}
float tinyMug(vec2 q, vec2 at){
 vec2 d=q-at;
 float body=(1.0-smoothstep(.006,.018,abs(d.x)-.045))*(1.0-smoothstep(.006,.018,abs(d.y)-.065));
 float handle=segmentMask(q,at+vec2(.045,.025),at+vec2(.085,.025),.012)
             +segmentMask(q,at+vec2(.085,.025),at+vec2(.085,-.025),.012)
             +segmentMask(q,at+vec2(.085,-.025),at+vec2(.045,-.025),.012);
 float foam=discMask(q,at+vec2(-.012,.066),.018)+discMask(q,at+vec2(.015,.07),.016);
 return clamp(body+handle+foam,0.0,1.0);
}
void main(){
 vec2 uv=FlutterFragCoord().xy/uSize;
 vec2 p=(uv-.5)*vec2(uSize.x/uSize.y,1.0);
 float t=uTime*(.22+uEnergy*.18), b=clamp(uBass,0.,1.), m=clamp(uMid,0.,1.), h=clamp(uTreble,0.,1.);
 p/=max(.72,uZoom);
 float ca=cos(uRotation),sa=sin(uRotation); p=mat2(ca,-sa,sa,ca)*p;
 float r=length(p),a=atan(p.y,p.x),n=noise(p*8.+t*.2);
 vec3 c=vec3(.004,.008,.025);
 if(uWorld<.5){ // 0 wire terrain
  float ridge=sin(p.x*8.+t*1.8+b*2.)*(.11+b*.18)+cos(p.y*6.-t)*.08;
  float gx=abs(fract((p.x+ridge*.35)*17.)-.5),gy=abs(fract((p.y+ridge)*17.)-.5);
  float wire=1.-smoothstep(.015,.075,min(gx,gy));
  c=vec3(.004,.012,.03)+vec3(.06,.42,.7)*wire*(.25+b*1.4)+vec3(.1,.7,.95)*exp(-abs(p.y+ridge)*15.)*(.1+m);
 }else if(uWorld<1.5){ // 1 radial bars
  float bars=0.;
  for(int i=0;i<72;i++){float fi=float(i),aa=fi/72.*6.28318,d=abs(mod(a-aa+3.14159,6.28318)-3.14159),amp=.12+.12*sin(fi*.31+t*1.9)+b*.16+m*.07+h*.035;bars+=exp(-d*d*1200.)*smoothstep(amp+.015,amp-.015,r)*smoothstep(amp+.18,amp+.11,r);}
  c=vec3(.004,.008,.025)+vec3(.08,.6,.95)*bars+vec3(.55,.16,.82)*exp(-abs(r-(.29+b*.12))*75.)*(.2+h);
 }else if(uWorld<2.5){ // 2 flowing ribbons
  float y0=sin(p.x*5.5+t*2.1)*(.08+b*.25),y1=.22+sin(p.x*8.-t*1.45+m*3.)*(.035+m*.15),y2=-.22+cos(p.x*14.+t*2.9)*(.02+h*.08);
  c=vec3(.006,.009,.03)+vec3(.04,.68,.98)*exp(-abs(p.y-y0)*65.)+vec3(.72,.23,.95)*exp(-abs(p.y-y1)*85.)+vec3(.14,.95,.72)*exp(-abs(p.y-y2)*105.);
 }else if(uWorld<3.5){ // 3 faceted sphere
  float rad=.27+b*.12+.025*sin(a*9.+t)+.018*cos(a*17.-t*1.4),orb=1.-smoothstep(0.,.014,abs(r-rad)),facet=step(.52,fract(a/6.28318*18.+r*4.));
  c=vec3(.006,.01,.028)+vec3(.1,.32,.65)*orb*(.35+facet*.9)+vec3(.8,.28,.85)*exp(-abs(r-rad-.028)*70.)*(.15+h);
 }else if(uWorld<4.5){ // 4 particles
  float cloud=0.;
  for(int i=0;i<96;i++){float fi=float(i);vec2 q=vec2(hash(vec2(fi,1.7)),hash(vec2(fi,8.3)))*2.-1.;float speed=.08+hash(vec2(fi,3.1))*.7;q.y=mod(q.y+t*speed+b*.18+1.3,2.6)-1.3;q.x+=sin(t*.45+fi)*(.03+m*.04);float sz=.003+hash(vec2(fi,5.4))*.009;cloud+=exp(-dot(p-q,p-q)/(sz*sz*2.));}
  c=vec3(.003,.012,.035)+vec3(.12,.54,.95)*cloud*(.35+h)+vec3(.6,.2,.92)*starLayer(p+t*.025,95.)*(.15+m);
 }else if(uWorld<5.5){ // 5 galaxy spiral
  float arms=4.+floor(m*3.),spiral=a*arms+log(r+.025)*(5.+b*3.)-t*(.5+m),arm=pow(max(0.,.5+.5*cos(spiral+fbm(p*4.)*2.)),7.),neb=fbm(p*3.5+vec2(t*.035,-t*.02));
  c=vec3(.003,.006,.025)+vec3(.1,.1,.42)*neb+vec3(.24,.08,.72)*arm*(.3+b*1.1)+vec3(.15,.65,1.)*starLayer(uv,430.)*(.2+h);
 }else if(uWorld<6.5){ // 6 ocean caustics
  float wave=sin(p.x*4.+t*.55)*(.12+b*.2)+sin(p.x*7.-t*.8)*.04,current=sin(p.y*7.-p.x*2.8+t*1.4+m)*.06,caustic=pow(max(0.,sin(p.x*22.+p.y*14.+t*2.+h*4.)),12.);
  c=vec3(.002,.025,.05)+vec3(0.,.22,.45)*fbm(p*vec2(4.,7.)+vec2(t*.12,-t*.09))+vec3(.03,.56,.78)*exp(-abs(p.y-wave-current)*17.)*(.3+b)+vec3(.15,.85,.9)*caustic*(.12+h);
 }else if(uWorld<7.5){ // 7 organic branching
  float branch=0.;
  for(int i=0;i<7;i++){float fi=float(i),yy=-.55+fi*.18,bend=sin(p.y*5.+t*.7+fi)*(.05+m*.1);branch+=exp(-abs(p.x-bend-yy*.18)*95.)*step(abs(p.y),.78);}
  float leaf=pow(max(0.,sin(p.x*23.+sin(p.y*13.+t)*2.)),18.)*pow(max(0.,cos(p.y*19.-t)),6.),pollen=starLayer(p+vec2(0.,t*.06),105.);
  c=vec3(.004,.02,.018)+vec3(.08,.42,.22)*branch*(.4+b)+vec3(.22,.75,.38)*leaf*(.2+m)+vec3(.7,.9,.44)*pollen*(.2+h);
 }else if(uWorld<8.5){ // 8 prismatic skyline
  float skyline=0.;
  for(int i=0;i<12;i++){float fi=float(i),x=-.9+fi*.16,width=.035+hash(vec2(fi,3.))*.045,height=.22+hash(vec2(fi,8.))*.48+b*.13*sin(t+fi),building=step(abs(p.x-x-sin(t*.12+fi)*.018),width)*step(p.y,-.45+height),windows=step(.45,fract((p.y+.5)*38.+fi*3.));skyline+=building*(.25+windows*.55);}
  c=vec3(.006,.008,.025)+vec3(.06,.32,.62)*skyline+vec3(.52,.18,.82)*pow(max(0.,sin(p.x*55.-t*3.)),28.)*h;
 }else if(uWorld<9.5){ // 9 aurora curtains
  float curtain=0.;
  for(int i=0;i<5;i++){float fi=float(i),x=-.65+fi*.32+sin(p.y*3.+t*(.35+fi*.07)+fi)*(.08+m*.12);curtain+=exp(-abs(p.x-x)*12.)*(.25+.75*sin(p.y*4.-t*(.6+fi*.11)+fi));}
  c=vec3(.002,.012,.035)+vec3(.05,.65,.42)*curtain*(.3+b)+vec3(.3,.2,.85)*curtain*curtain*(.2+h);
 }else if(uWorld<10.5){ // 10 quantum bloom
  float petals=sin(a*9.+t*.3+m*2.),radius=.27+.11*petals*(.5+b)+.025*sin(t*2.),flower=exp(-abs(r-radius)*42.)*pow(.5+.5*cos(a*18.-t),2.),lattice=pow(max(0.,sin(a*27.+r*42.-t*2.)),12.);
  c=vec3(.008,.004,.03)+vec3(.52,.16,.78)*flower+vec3(.1,.8,.88)*lattice*(.15+h);
 }else if(uWorld<11.5){ // 11 tidal nebula
  float twist=a+2.4/(r+.18)-t*.65-m*.3,cloud=fbm(vec2(twist*2.,r*7.-t*.28)),curl=pow(max(0.,sin(twist*3.+cloud*3.)),5.);
  c=vec3(.008,.006,.035)+vec3(.22,.08,.5)*cloud+vec3(.12,.42,.9)*curl*(.25+b)+vec3(.65,.18,.72)*starLayer(p,180.)*h;
 }else if(uWorld<12.5){ // 12 stickman party on planet; cigarette and beer mug
  vec2 q=p*1.1;float planetR=.58+.025*sin(t*.7)+b*.055,planet=1.-smoothstep(.0,.018,abs(length(q-vec2(0.,-.18))-planetR));
  float land=fbm(vec2(q.x*4.+t*.08,q.y*4.));c=vec3(.002,.005,.018)+vec3(.02,.12,.28)*step(length(q-vec2(0.,-.18)),planetR)+vec3(.07,.36,.55)*planet*(.2+land*.8)+vec3(.22,.5,.9)*starLayer(uv,300.)*(.2+h);
  float stageY=-.18+planetR*.58;c+=vec3(.1,.42,.9)*exp(-abs(q.y-stageY)*70.)*(.15+b);
  for(int i=0;i<5;i++){float fi=float(i),x=-.62+fi*.31,bounce=abs(sin(t*(3.+fi*.13)+fi*1.4))*(.045+b*.05),sway=sin(t*2.5+fi*1.8)*(.035+m*.04);vec2 base=vec2(x,stageY+bounce);
   float head=discMask(q,base+vec2(0.,.12),.025),torso=segmentMask(q,base+vec2(0.,.09),base+vec2(sway*.2,.035),.009),arms=segmentMask(q,base+vec2(0.,.075),base+vec2(-.055+sway,.13+abs(sway)),.007)+segmentMask(q,base+vec2(0.,.075),base+vec2(.055-sway,.12+sin(t*4.+fi)*.02),.007),legs=segmentMask(q,base+vec2(sway*.2,.035),base+vec2(-.04+sin(t*3.+fi)*.025,-.035),.008)+segmentMask(q,base+vec2(sway*.2,.035),base+vec2(.04+cos(t*3.+fi)*.025,-.035),.008),figure=max(head,max(torso,max(arms,legs)));
   vec3 hue=fi<2.?vec3(.2,.9,1.):(fi<4.?vec3(1.,.38,.75):vec3(.7,.95,.35));c=mix(c,hue,figure);
   if(i==1){float cig=segmentMask(q,base+vec2(-.03,.135),base+vec2(-.095,.14),.004),ember=discMask(q,base+vec2(-.098,.14),.006),smoke=exp(-abs(q.x-(-.11+sin(t*1.8+q.y*25.)*.012))*120.)*smoothstep(base.y+.14,base.y+.34,q.y);c=mix(c,vec3(.86,.9,1.),max(cig,smoke*.38));c+=vec3(1.,.2,.025)*ember;}
   if(i==3){vec2 mug=base+vec2(.075,.115);float cup=segmentMask(q,mug,mug+vec2(0.,.04),.009)+segmentMask(q,mug,mug+vec2(.04,.04),.009)+segmentMask(q,mug+vec2(.04,.04),mug+vec2(.04,0.),.009),handle=segmentMask(q,mug+vec2(.04,.03),mug+vec2(.065,.03),.006)+segmentMask(q,mug+vec2(.065,.03),mug+vec2(.065,.01),.006);c=mix(c,vec3(1.,.58,.1),cup);c=mix(c,vec3(1.,.82,.28),handle);}
  }c+=vec3(.35,.18,.8)*exp(-abs(length(q)-.75)*20.)*(.25+h);
 }else if(uWorld<13.5){ // 13 spectral lightfall
  float beams=0.;
  for(int i=0;i<12;i++){float fi=float(i),x=-.88+fi*.16+sin(t*(.25+fi*.03)+fi)*(.03+m*.05),fall=fract(t*(.08+fi*.012)+fi*.137),y=1.2-fall*2.4;beams+=exp(-abs(p.x-x)*45.)*exp(-abs(p.y-y)*5.);}
  c=vec3(.003,.006,.025)+vec3(.08,.42,.95)*beams*(.25+b)+vec3(.65,.22,.9)*pow(max(0.,sin(p.x*49.+t*2.2)),22.)*h;
 }else{ // 14 audio tunnel
  float tunnel=exp(-abs(fract(r*11.-t*(.8+b*.8))-.5)*80.),spokes=pow(max(0.,cos(a*16.+t*1.4+m)),22.);
  c=vec3(.004,.008,.025)+vec3(.08,.52,.88)*tunnel*(.25+b)+vec3(.62,.18,.88)*spokes*(.2+h)+vec3(.1,.68,.9)*exp(-abs(r-(.18+.05*sin(t)))*45.)*(.15+m);
 }
 vec2 touchUv=vec2(uTouch.x,1.-uTouch.y);float touchDist=length((uv-touchUv)*vec2(uSize.x/uSize.y,1.));
 float ripple=sin(touchDist*58.-t*5.2)*exp(-touchDist*5.)*uTouchStrength,halo=exp(-abs(touchDist-(.025+(1.-uTouchStrength)*.24))*75.)*uTouchStrength;
 c+=vec3(.24,.72,1.)*(max(0.,ripple)*.22+halo*.5);
 fragColor=vec4(c,1.);
}
