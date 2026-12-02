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
out vec4 fragColor;
#define PI 3.14159265359

float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.0),f.x),f.y);}
void main(){
 vec2 uv=FlutterFragCoord().xy/uSize;
 vec2 p=(uv-.5)*vec2(uSize.x/uSize.y,1.0);
 float t=uTime*(.22+uEnergy*.18), b=clamp(uBass,0.,1.), m=clamp(uMid,0.,1.), h=clamp(uTreble,0.,1.);
 p /= max(.72,uZoom);
 float ca=cos(uRotation), sa=sin(uRotation);
 p=mat2(ca,-sa,sa,ca)*p;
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
 }else if(uWorld<9.5){ // NeuroFocus
   float kale=abs(sin(a*8.+t*.15)*cos(r*34.-t*.5));
   float rings=abs(sin(r*42.+kale*5.-t));
   c=mix(vec3(.01,.015,.05),vec3(.18,.55,.8),pow(kale*rings,3.));
   c+=vec3(.8,.3,.9)*pow(max(0.,1.-abs(fract(r*8.)-.5)*8.),8.)*(.3+h);
 }else if(uWorld<10.5){ // Aurora Borealis
   float curtain=sin(p.x*5.+sin(p.x*2.+t)*2.+t*.25);
   float veil=exp(-abs(p.y-.12-curtain*.18)*5.)*(.5+.5*sin(p.x*3.-t));
   c=mix(c,vec3(.04,.65,.48),veil*(.6+b));
   c+=vec3(.25,.3,.95)*exp(-abs(p.y+.1-sin(p.x*3.+t)*.12)*9.)*.45;
 }else if(uWorld<11.5){ // Nebula Drift
   float cloud=noise(p*4.+vec2(t*.08,-t*.13));
   float dust=noise(p*19.-t*.3);
   c=mix(vec3(.015,.008,.055),vec3(.42,.12,.58),smoothstep(.25,.8,cloud));
   c+=vec3(.15,.55,.95)*dust*.28+vec3(.9,.35,.65)*pow(cloud,3.)*(.4+m);
 }else if(uWorld<12.5){ // Quantum Tunnel
   float tunnel=abs(sin(a*9.+1./(r+.04)*.35-t*2.));
   float glow=exp(-r*2.)*(.3+.7*tunnel);
   c+=vec3(.12,.8,1.)*glow*(.5+h);
   c+=vec3(.7,.18,1.)*pow(tunnel,8.)*(.3+b)*smoothstep(1.,.05,r);
 }else if(uWorld<13.5){ // Crystal Cave
   vec2 cell=abs(fract(p*7.)-.5);
   float facet=1.-max(cell.x,cell.y);
   float edge=smoothstep(.42,.49,facet);
   c=mix(vec3(.015,.025,.08),vec3(.18,.52,.72),facet*.7);
   c+=vec3(.65,.8,1.)*edge*(.4+h)+vec3(.5,.22,.9)*n*.22;
 }else if(uWorld<14.5){ // Electric Storm
   float bolt=pow(max(0.,sin(p.x*17.+sin(p.y*13.+t*2.)*4.)),22.);
   float cloud=noise(p*5.+vec2(0.,-t));
   c=mix(vec3(.012,.01,.045),vec3(.12,.12,.35),cloud*.65);
   c+=vec3(.2,.65,1.)*bolt*(.5+h);
   c+=vec3(.5,.2,.9)*pow(max(0.,sin(a*13.-t)),12.)*.35;
 }else if(uWorld<15.5){ // Solar Flare
   float corona=exp(-abs(r-.22-sin(a*7.+t)*.025)*18.);
   float flare=pow(max(0.,cos(a*6.+t*.4)),14.)*exp(-r*1.4);
   c=mix(vec3(.025,.008,.015),vec3(1.,.2,.025),corona*(.7+b));
   c+=vec3(1.,.72,.2)*flare*(.5+h);
 }else if(uWorld<16.5){ // Lunar Eclipse
   float disc=length(p-vec2(.05,.02));
   float rim=exp(-abs(disc-.2)*90.);
   float shadow=1.-smoothstep(.17,.205,disc);
   c+=vec3(.22,.18,.42)*shadow*.65;
   c+=vec3(.8,.22,.12)*rim*(.5+b);
   c+=vec3(.25,.35,.7)*exp(-abs(r-.28)*9.)*.2;
 }else if(uWorld<17.5){ // Deep Sea
   float caustic=pow(max(0.,sin(p.x*11.+sin(p.y*9.+t)*2.)*sin(p.y*14.-t)),5.);
   float depth=smoothstep(-.7,.8,p.y);
   c=mix(vec3(.002,.012,.045),vec3(.005,.16,.28),depth);
   c+=vec3(.08,.55,.85)*caustic*(.45+m);
   c+=vec3(.2,.6,1.)*pow(max(0.,sin(a*5.+t)),18.)*exp(-r*2.)*.3;
 }else if(uWorld<18.5){ // Coral Reef
   float coral=noise(p*8.+vec2(sin(t),cos(t)))*sin(a*5.+t*.2);
   float reef=smoothstep(-.15,.5,coral+p.y*.4);
   c=mix(vec3(.005,.04,.12),vec3(.9,.22,.3),reef*.65);
   c+=vec3(.1,.8,.72)*pow(max(0.,sin(r*22.-t)),7.)*(.35+h);
 }else if(uWorld<19.5){ // Waterfall
   float stream=noise(vec2(p.x*8.+sin(p.y*4.+t),p.y*3.-t*1.8));
   float cascade=pow(max(0.,sin(p.x*13.+stream*5.)),7.);
   c=mix(vec3(.005,.025,.09),vec3(.04,.28,.55),stream*.55);
   c+=vec3(.35,.75,1.)*cascade*(.5+b);
 }else if(uWorld<20.5){ // Desert Dunes
   float dune=sin(p.x*4.+sin(p.x*2.)*.7+t*.05)*.12;
   float ridge=exp(-abs(p.y-dune)*25.);
   c=mix(vec3(.035,.018,.045),vec3(.62,.3,.12),smoothstep(-.25,.2,p.y-dune));
   c+=vec3(1.,.68,.3)*ridge*.6;
   c+=vec3(.45,.22,.1)*noise(p*12.)*.18;
 }else if(uWorld<21.5){ // Volcanic Core
   float magma=noise(vec2(p.x*5.+sin(p.y*4.),p.y*8.-t));
   float crack=pow(max(0.,sin(p.x*17.+magma*5.+t)),12.);
   c=mix(vec3(.012,.006,.018),vec3(.55,.045,.008),smoothstep(.2,.85,magma));
   c+=vec3(1.,.32,.025)*crack*(.55+b);
 }else if(uWorld<22.5){ // Forest Canopy
   float leaf=noise(p*12.+vec2(sin(t*.1),cos(t*.13)));
   float shafts=pow(max(0.,cos(p.x*8.+p.y*3.)),12.);
   c=mix(vec3(.004,.025,.025),vec3(.025,.22,.09),leaf);
   c+=vec3(.65,.9,.28)*shafts*exp(-abs(p.y)*1.2)*(.4+h);
 }else if(uWorld<23.5){ // Sakura Garden
   float petals=pow(max(0.,sin(a*11.+r*22.-t)),12.)*exp(-r*1.1);
   float drift=noise(p*9.+vec2(t*.12,-t*.18));
   c=mix(vec3(.035,.012,.055),vec3(.42,.12,.3),drift*.5);
   c+=vec3(1.,.48,.72)*petals*(.5+m);
   c+=vec3(.8,.65,.85)*pow(max(0.,sin(a*23.+t)),18.)*.2;
 }else if(uWorld<24.5){ // Sacred Geometry
   float petals=abs(sin(a*12.+t*.08)*sin(r*24.-t*.2));
   float lattice=pow(max(0.,1.-abs(petals-.5)*8.),5.);
   c=vec3(.018,.012,.055)+vec3(.85,.58,.22)*lattice*(.35+b);
   c+=vec3(.25,.5,.95)*exp(-abs(sin(a*6.)*r-.12)*45.)*.4;
 }else if(uWorld<25.5){ // Mandala
   float mandala=abs(sin(a*16.)*cos(r*32.-t*.12));
   float petals=pow(max(0.,1.-abs(mandala-.35)*5.),7.);
   float rings=pow(max(0.,cos(r*48.-t*.3)),16.);
   c=vec3(.025,.008,.06)+vec3(.85,.35,.25)*petals*(.4+m);
   c+=vec3(.95,.72,.32)*rings*(.25+h);
 }else if(uWorld<26.5){ // Prism Portal
   float spokes=pow(max(0.,cos(a*7.+t*.3)),12.);
   vec3 prism=vec3(.5+.5*sin(t+a*2.),.5+.5*sin(t+2.1+a*2.),.5+.5*sin(t+4.2+a*2.));
   float portal=exp(-abs(r-.25-sin(a*5.+t)*.025)*35.);
   c+=prism*portal*(.55+b)+prism*spokes*exp(-r*1.5)*.22;
 }else if(uWorld<27.5){ // Holographic City
   vec2 grid=abs(fract(p*vec2(18.,9.))-.5);
   float lines=pow(max(0.,1.-min(grid.x,grid.y)*45.),8.);
   float towers=step(.65,hash(vec2(floor(p.x*18.),0.)))*step(p.y,-.05);
   c=vec3(.006,.018,.055)+vec3(.05,.5,.75)*lines*(.45+h);
   c+=vec3(.75,.15,.8)*towers*exp(-abs(grid.x)*8.)*.5;
 }else if(uWorld<28.5){ // Cyberpunk Streets
   float signs=pow(max(0.,sin(p.x*23.+floor(p.y*8.)*2.+t*.2)),18.);
   float road=exp(-abs(p.y+.22+abs(p.x)*.22)*20.);
   c=vec3(.012,.006,.035)+vec3(.12,.04,.35)*noise(p*6.);
   c+=vec3(.05,.85,1.)*signs*(.4+h)+vec3(1.,.08,.42)*road*(.4+b);
 }else{ // Fractal Bloom
   float petals=abs(sin(a*9.+sin(a*3.+t*.12))*cos(r*25.-t*.3));
   float fractal=pow(max(0.,1.-abs(petals-.45)*5.),7.);
   float core=exp(-r*8.);
   c=mix(vec3(.008,.01,.035),vec3(.38,.12,.72),fractal*(.5+m));
   c+=vec3(.2,.8,1.)*core*(.4+h);
 }
 // Finger-following liquid ripple, shared by all thirty distinct worlds.
 vec2 touchUv=vec2(uTouch.x,1.0-uTouch.y);
 float touchDist=length((uv-touchUv)*vec2(uSize.x/uSize.y,1.0));
 float ripple=sin(touchDist*58.0-t*5.2)*exp(-touchDist*5.0)*uTouchStrength;
 float halo=exp(-abs(touchDist-(.025+(1.0-uTouchStrength)*.24))*75.0)*uTouchStrength;
 c += vec3(.24,.72,1.0)*(max(0.0,ripple)*.28+halo*.72);
 c*=.86+.14*sin(t*2.+b*4.);
 fragColor=vec4(c,1.);
}