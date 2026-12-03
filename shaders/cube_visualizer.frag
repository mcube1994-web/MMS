#include <flutter/runtime_effect.glsl>
uniform vec2 uSize;
uniform float uTime;
uniform float uBass;
uniform float uMid;
uniform float uTreble;
uniform float uEnergy;
uniform float uWorld;
uniform float uPreset;
uniform float uLowMid;
uniform float uHighMid;
uniform float uBeat;
out vec4 fragColor;
#define PI 3.14159265359

float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.0),f.x),f.y);}
float segmentDistance(vec2 p, vec2 a, vec2 b) {
 vec2 pa=p-a, ba=b-a;
 float h=clamp(dot(pa,ba)/max(dot(ba,ba),.0001),0.,1.);
 return length(pa-ba*h);
}
float dancer(vec2 p, float phase, float fall) {
 float sway=sin(phase)*.13;
 float arm=sin(phase*1.7)*.22;
 float leg=sin(phase*1.3+1.2)*.18;
 vec2 head=vec2(sway,.34);
 float d=abs(length(p-head)-.075);
 d=min(d,segmentDistance(p,vec2(sway,.25),vec2(sway+fall*.14,-.02)));
 d=min(d,segmentDistance(p,vec2(sway,.20),vec2(sway-.18+arm,.06)));
 d=min(d,segmentDistance(p,vec2(sway,.20),vec2(sway+.18-arm,.04)));
 d=min(d,segmentDistance(p,vec2(sway+fall*.14,-.02),vec2(sway-.13+leg,-.27)));
 d=min(d,segmentDistance(p,vec2(sway+fall*.14,-.02),vec2(sway+.14-leg,-.27)));
 return d;
}
void main(){
 vec2 uv=FlutterFragCoord().xy/uSize;
 vec2 p=(uv-.5)*vec2(uSize.x/uSize.y,1.0);
 float b=clamp(uBass,0.,1.);
 float m=clamp(uMid,0.,1.);
 float h=clamp(uTreble,0.,1.);
 float e=clamp(uEnergy,0.,1.);
 float lm=clamp(uLowMid,0.,1.);
 float hm=clamp(uHighMid,0.,1.);
 float beat=clamp(uBeat,0.,1.);
 float preset=mod(floor(uPreset),5.);
 float t=uTime*(.22+e*.18)*(1.0+preset*.13);
 float r=length(p)*(1.0+preset*.055);
 float a=atan(p.y,p.x)+preset*.19;
 vec3 c=vec3(.008,.012,.035);
 float n=noise(p*(7.0+preset*1.7)+t*.2);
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
 }else if(uWorld<10.5){ // Aurora Cathedral
   float columns=pow(max(0.,cos(p.x*18.+sin(p.y*5.+t)*.8)),18.);
   float arches=pow(max(0.,cos(a*5.+r*9.-t*.25)),9.);
   float aurora=noise(vec2(p.x*3.+t*.12,p.y*5.-t*.18));
   c=vec3(.012,.025,.07)+vec3(.18,.9,.72)*columns*(.25+aurora*.7);
   c+=vec3(.55,.35,1.)*arches*(.25+b)+vec3(.2,.8,1.)*smoothstep(.45,.9,aurora)*.25;
 }else if(uWorld<11.5){ // Fractal Garden
   vec2 q=p; float f=0.;
   for(int i=0;i<5;i++){ q=abs(q)/max(dot(q,q),.08)-vec2(.72,.58); f+=exp(-length(q)*.7); }
   c=vec3(.008,.025,.018)+vec3(.12,.8,.32)*f*.12;
   c+=vec3(.95,.45,.16)*pow(max(0.,sin(f*2.4-t)),8.)*(.25+m);
 }else if(uWorld<12.5){ // Solar Pulse
   float coronaPulse = sin(a * 9.0 + t);
   float coronaRadius = 0.18 + 0.035 * coronaPulse;
   float coronaDistance = abs(r - coronaRadius);
   float corona = exp(-coronaDistance * 28.0);
   float flare=pow(max(0.,cos(a*7.+t*.3)),22.)*exp(-r*1.5);
   c=vec3(.025,.006,.018)+vec3(1.,.24,.025)*corona*(.7+b);
   c+=vec3(1.,.78,.24)*flare*(.35+h)+vec3(.8,.08,.02)*exp(-abs(r-.34)*8.)*.22;
 }else if(uWorld<13.5){ // Crystal Cavern
   float facets=abs(sin(p.x*13.+sin(p.y*8.)*2.)*cos(p.y*16.-t*.12));
   float edge=pow(max(0.,1.-abs(facets-.5)*7.),7.);
   c=vec3(.006,.018,.045)+vec3(.08,.55,.85)*edge*(.35+h);
   c+=vec3(.5,.22,1.)*pow(max(0.,sin(a*11.+r*25.)),12.)*(.25+m);
 }else if(uWorld<14.5){ // Particle Orchestra
   float orbit=abs(sin(a*13.+r*22.-t*(.6+b)));
   float particles=pow(max(0.,1.-abs(orbit-.5)*12.),9.);
   float beat=pow(max(0.,sin(a*5.-t*1.8)),16.)*exp(-r*1.3);
   c=vec3(.008,.012,.035)+vec3(.08,.75,1.)*particles*(.25+h);
   c+=vec3(1.,.12,.55)*beat*(.3+e);
 }else if(uWorld<15.5){ // Morning Wood — twelve dancers orbit a green planet
   float planet=length(p-vec2(0.,-.30));
   c=vec3(.004,.018,.009)+vec3(.025,.22,.055)*(1.0-smoothstep(.15,.92,planet));
   c+=vec3(.08,.48,.16)*exp(-abs(planet-.72)*65.)*(.35+b);
   for(int i=0;i<12;i++){
     float fi=float(i);
     float angle=fi*6.2831853/12.;
     vec2 center=vec2(cos(angle)*.57,sin(angle)*.24-.27);
     float phase=t*2.2+fi*1.71+b*2.;
     float fall=(i==2||i==8)?max(0.,sin(t*.65+fi))*.85:0.;
     vec2 q=p-center;
     float rot=sin(phase)*.16+fall*.75;
     q=mat2(cos(rot),-sin(rot),sin(rot),cos(rot))*q;
     float d=dancer(q,phase,fall);
     float glow=exp(-d*95.);
     c+=vec3(.18,.95,.36)*glow*(.65+h*.5);
   }
   float stars=pow(hash(floor(uv*vec2(180.,320.))),28.);
   c+=vec3(.35,.9,.45)*stars*(.25+h);
 }else if(uWorld<16.5){ // Prismatic Equalizer Rings
   float rings=abs(sin(r*34.-t*1.2+b*2.));
   float facets=pow(max(0.,cos(a*18.+t*.4+ m)),18.);
   c=vec3(.008,.012,.035)+vec3(.12,.55,1.)*exp(-abs(rings-.5)*12.)*(.3+b);
   c+=vec3(.85,.28,1.)*facets*(.25+hm)+vec3(.2,.9,.8)*exp(-abs(r-(.28+lm*.12))*70.)*.35;
 }else if(uWorld<17.5){ // Quantum Audio Tunnel
   float tunnel=abs(sin(a*9.+t*.7+lm*2.));
   float depth=fract(r*5.-t*.8-beat*.3);
   float walls=pow(max(0.,1.-abs(tunnel-.5)*8.),5.);
   c=vec3(.005,.012,.04)+vec3(.12,.7,1.)*walls*pow(1.-depth,2.)*(.3+m);
   c+=vec3(1.,.18,.65)*exp(-abs(depth-.08)*35.)*(.2+b);
 }else if(uWorld<18.5){ // Liquid Mercury Sphere
   float sphere=length(p*vec2(1.,1.15));
   float ripple=sin(a*7.+r*24.-t-lm*3.);
   float edge=exp(-abs(sphere-(.30+ripple*.025*b))*55.);
   c=vec3(.015,.025,.05)+vec3(.25,.65,.82)*edge;
   c+=vec3(.75,.9,1.)*pow(max(0.,ripple),8.)*(.2+hm);
 }else if(uWorld<19.5){ // Electric Plasma Veil
   float filament=sin(p.x*15.+sin(p.y*8.+t)*2.+lm*4.);
   float veil=exp(-abs(p.y-filament*.09)*18.);
   c=vec3(.015,.004,.04)+vec3(.5,.12,1.)*veil*(.3+hm);
   c+=vec3(.05,.8,1.)*exp(-abs(p.y+sin(p.x*9.-t)*.18)*32.)*(.2+b);
 }else if(uWorld<20.5){ // Wavelength Silk Ribbons
   float ribbon=sin(p.x*5.+t+ b*2.)*.22+sin(p.x*11.-t*.7+lm)*.08;
   float line=exp(-abs(p.y-ribbon)*85.);
   float fine=exp(-abs(p.y-(ribbon+sin(p.x*17.+t)*.035))*150.);
   c=vec3(.008,.012,.04)+vec3(.15,.65,1.)*line*(.3+b);
   c+=vec3(1.,.25,.75)*fine*(.2+hm);
 }else if(uWorld<21.5){ // Frequency Lightfall
   vec2 cell=fract(vec2(p.x*18.,p.y*13.+t*(.7+hm)))-.5;
   float columns=pow(max(0.,1.-abs(cell.x)*2.),8.)*step(.0,cell.y);
   c=vec3(.006,.012,.04)+vec3(.18,.55,1.)*columns*(.25+lm);
   c+=vec3(.8,.25,1.)*pow(max(0.,sin(p.x*25.+t)),16.)*(.2+hm);
 }else if(uWorld<22.5){ // Polar Rose Observatory
   float petals=abs(sin(a*(7.+floor(m*5.))+t*.35));
   float rose=exp(-abs(r-(.16+.22*petals))*85.);
   c=vec3(.012,.006,.035)+vec3(.95,.25,.72)*rose*(.25+b);
   c+=vec3(.2,.75,1.)*exp(-abs(r-(.34+sin(a*3.+t)*.05*lm))*45.)*(.2+hm);
 }else if(uWorld<23.5){ // Digital Rain Cathedral
   float stream=pow(max(0.,sin(p.x*31.+noise(vec2(floor(p.x*31.),t)) * 3.)),12.);
   float fall=fract(p.y*8.-t*(.8+hm));
   float glyph=stream*step(.35,fall);
   float arch=pow(max(0.,cos(a*4.)),18.)*(1.0-smoothstep(.1,.8,r));
   c=vec3(.003,.018,.025)+vec3(.1,.9,.55)*glyph*(.25+hm);
   c+=vec3(.25,.5,1.)*arch*(.2+lm);
 }else if(uWorld<24.5){ // Fractal Coral Reef
   float branch=abs(sin(a*6.+sin(r*22.-t)*2.));
   float reef=exp(-abs(branch-r*.8)*22.)*(1.0-smoothstep(.12,.8,r));
   c=vec3(.003,.025,.04)+vec3(.04,.8,.62)*reef*(.25+b);
   c+=vec3(.1,.5,1.)*pow(max(0.,sin(r*38.-t+hm)),12.)*(.2+hm);
 }else if(uWorld<25.5){ // Mirrored Liquid Twin Worlds
   float left=sin(p.x*9.+sin(p.y*7.+t)*2.+lm);
   float right=sin(-p.x*9.+sin(p.y*7.-t)*2.+hm);
   float seam=exp(-abs(left-right)*5.);
   c=vec3(.006,.014,.04)+vec3(.1,.65,.9)*seam*(.25+e);
   c+=vec3(.7,.22,1.)*exp(-abs(left+right)*8.)*(.2+b);
 }else if(uWorld<26.5){ // Butterfly Nebula Garden
   float wing=abs(sin(a*2.+t*.8+lm));
   float butterfly=exp(-abs(r-(.18+.12*wing))*42.)*pow(max(0.,cos(a*2.)),3.);
   c=vec3(.012,.008,.035)+vec3(.8,.28,.7)*butterfly*(.25+hm);
   c+=vec3(.18,.8,.5)*pow(max(0.,sin(a*17.+t*2.)),18.)*exp(-r*2.)*(.2+beat);
 }else if(uWorld<27.5){ // Firefly Meadow at Night
   float horizon=smoothstep(-.25,.15,p.y+sin(p.x*5.+t*.2)*.05);
   float fireflies=pow(max(0.,hash(floor((uv+vec2(t*.025,0.))*vec2(45.,80.)))-.78),3.)*5.;
   c=mix(vec3(.003,.012,.02),vec3(.015,.12,.08),horizon);
   c+=vec3(.7,1.,.28)*fireflies*(.25+hm);
   c+=vec3(.08,.5,.2)*exp(-abs(p.y+.28+sin(p.x*8.-t)*.025)*75.)*(.2+b);
 }else if(uWorld<28.5){ // Geometric Sound Sculpture
   float poly=abs(sin(a*6.+t*.3))*r;
   float facet=pow(max(0.,cos(poly*48.-t*1.4+lm)),12.);
   float shell=exp(-abs(r-(.18+.05*sin(a*5.+t+hm)))*60.);
   c=vec3(.008,.012,.04)+vec3(.2,.5,1.)*shell*(.25+b);
   c+=vec3(1.,.3,.62)*facet*(.2+hm);
 }else if(uWorld<29.5){ // Holographic Wave Ocean
   float wave1=sin(p.x*7.+t+lm*2.)*.12;
   float wave2=sin(p.x*13.-t*1.3+hm*2.)*.055;
   float surface=exp(-abs(p.y-wave1-wave2)*38.);
   float caustic=pow(max(0.,sin(p.x*21.+p.y*18.-t*2.)),12.);
   c=vec3(.003,.02,.06)+vec3(.02,.55,.82)*surface*(.3+b);
   c+=vec3(.2,.85,1.)*caustic*(.2+hm);
 }else{
   c=vec3(.008,.012,.035);
 }
 // Three-band audio-reactive halo: bass, mids and treble each drive
 // a different arc. These are the bridge's real three band envelopes,
 // not invented per-bin FFT data.
 float ringAngle=fract((a+PI)/(2.0*PI));
 float bandLevel=h;
 if(ringAngle<.2) bandLevel=b;
 else if(ringAngle<.4) bandLevel=lm;
 else if(ringAngle<.6) bandLevel=m;
 else if(ringAngle<.8) bandLevel=hm;
 float segmentPhase=fract(ringAngle*72.0);
 float segmentMask=1.0-smoothstep(.70,.82,segmentPhase);
 float ringRadius=.42+bandLevel*.075;
 float ringWidth=.009+e*.004;
 float ring=1.0-smoothstep(ringWidth,ringWidth+.012,abs(r-ringRadius));
 vec3 ringColor=vec3(1.0,.28,.68);
 if(ringAngle<.333) ringColor=vec3(.20,.78,1.0);
 else if(ringAngle<.666) ringColor=vec3(.58,.38,1.0);
 float halo=ring*segmentMask;
 c+=ringColor*halo*(.22+.78*bandLevel);
 c+=ringColor*exp(-abs(r-ringRadius)*34.0)*segmentMask*(.025+bandLevel*.12);
 float centerPulse=exp(-abs(length(p)-(.12+b*.035))*42.0);
 c+=vec3(.32,.48,1.0)*centerPulse*(.08+e*.14+beat*.18);
 // Soft cinematic edge falloff preserves legibility of the central scene.
 float vignette=1.0-smoothstep(.48,1.18,length(p));
 c*=mix(.68,1.0,vignette);
 c*=.86+.14*sin(t*2.+b*4.);
 fragColor=vec4(c,1.);
}