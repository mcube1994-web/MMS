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
 p /= max(.72,uZoom);
 float ca=cos(uRotation), sa=sin(uRotation);
 p=mat2(ca,-sa,sa,ca)*p;
 float r=length(p), a=atan(p.y,p.x);
 vec3 c=vec3(.008,.012,.035);
 float n=noise(p*8.+t*.2);
 if(uWorld<.5){ // MMS Galaxy Universe — layered deep-zoom starfield + procedural planets
   float zoomDepth=log2(max(1.0,uZoom));
   float arms=4.0+floor(m*3.0);
   float spiral=a*arms+log(r+.035)*(5.5+b*3.5)-t*.34;
   float dustLane=fbm(vec2(a*2.6+log(r+.04)*3.0,t*.025+r*5.0));
   float nebula=fbm(p*3.1+vec2(t*.035,-t*.02));
   float armCloud=pow(max(0.0,.5+.5*sin(spiral+nebula*3.0)),5.0);
   float core=exp(-r*9.0);
   float stars=starLayer(uv+vec2(t*.0007,0.0),410.0);
   float fineStars=starLayer(uv.yx+vec2(0.13,-t*.0004),610.0);
   c=vec3(.003,.006,.025);
   c+=mix(vec3(.08,.015,.23),vec3(.26,.09,.58),nebula)*armCloud*(.55+dustLane*.55);
   c+=vec3(.05,.32,.72)*pow(max(0.0,1.0-abs(dustLane-.52)*2.0),5.0)*armCloud;
   c+=vec3(1.0,.48,.2)*core*(.45+b*.8);
   c+=vec3(.25,.62,1.0)*(stars+fineStars*.65)*(.55+h);
   c+=vec3(.8,.55,1.0)*exp(-abs(r-.31-sin(a*5.0+t*.12)*.018)*55.0)*.12;
   float twinSpiral=a*3.0+log(r+.045)*4.4+t*.17;
   float twinArms=pow(max(0.0,.5+.5*sin(twinSpiral+fbm(p*4.0-t*.025)*2.2)),7.0);
   float twinCore=exp(-length(p-vec2(.34,-.16))*13.0);
   c+=mix(vec3(.02,.34,.5),vec3(.48,.16,.82),nebula)*twinArms*uGalaxyBlend*.62;
   c+=vec3(.4,.72,1.0)*twinCore*uGalaxyBlend*.38;

   // A moving miniature planetary system becomes visible as the viewer dives
   // through successive galaxy layers. The surface uses a lit sphere mask,
   // procedural continents, cloud bands, polar glow and a thin atmospheric rim.
   float reveal=smoothstep(.45,2.25,zoomDepth);
   vec2 planetCenter=vec2(.16*sin(t*.19),.10*cos(t*.16));
   vec2 planetP=(uv-.5)*vec2(uSize.x/uSize.y,1.0)-planetCenter;
   float planetRadius=mix(.015,.46,smoothstep(.25,3.55,zoomDepth));
   float planetDist=length(planetP);
   float sphereMask=1.0-smoothstep(planetRadius-.004,planetRadius+.004,planetDist);
   vec2 sphereXY=planetP/max(planetRadius,.001);
   float sphereZ=sqrt(max(0.0,1.0-dot(sphereXY,sphereXY)));
   vec3 normal=normalize(vec3(sphereXY,sphereZ));
   vec3 lightDir=normalize(vec3(-.48,.42,.78));
   float lighting=max(0.0,dot(normal,lightDir));
   float surfaceNoise=fbm(sphereXY*5.0+vec2(t*.025,-t*.018));
   float continents=smoothstep(.47,.66,fbm(sphereXY*7.0+vec2(surfaceNoise*1.8,t*.012)));
   vec3 ocean=mix(vec3(.008,.075,.035),vec3(.025,.25,.075),surfaceNoise);
   vec3 land=mix(vec3(.045,.24,.065),vec3(.34,.68,.16),surfaceNoise);
   vec3 planetColor=mix(ocean,land,continents);
   float clouds=fbm(sphereXY*13.0+vec2(t*.07,-t*.035));
   planetColor=mix(planetColor,vec3(.72,.84,.96),smoothstep(.62,.79,clouds)*.48);
   planetColor*=.18+lighting*.95;
   float greenWorld=smoothstep(2.8,3.8,zoomDepth);
   planetColor=mix(planetColor,planetColor*vec3(1.12,1.32,.78),greenWorld);
   float atmosphere=exp(-abs(planetDist-planetRadius)*85.0);
   float terminator=exp(-abs(dot(normal,lightDir)) * 18.0);
   c=mix(c,planetColor,sphereMask*reveal);
   c+=vec3(.18,.55,1.0)*atmosphere*reveal*(.22+h*.22);
   c+=vec3(.12,.3,.8)*terminator*sphereMask*reveal*.16;
   // Zoom-to-discover: a lively green inhabited planet appears only at deep zoom.
   float partyReveal=smoothstep(3.15,4.45,zoomDepth)*reveal;
   float partyBeat= t*(2.4+b*5.5+m*1.6);
   float groundGlow=fbm(sphereXY*19.0+vec2(t*.04,-t*.025));
   float cityLights=pow(max(0.0,sin(sphereXY.x*42.0+groundGlow*8.0+t*.4)),14.0)
                   *pow(max(0.0,sin(sphereXY.y*37.0-t*.3)),8.0);
   c+=vec3(.42,.95,.22)*cityLights*sphereMask*partyReveal*(.15+h*.55);
   // Seven tiny dancing stick figures, distributed across the visible planet.
   for(int i=0;i<7;i++){
     float fi=float(i);
     float ang=fi*2.399963;
     vec2 center=(i==0)?vec2(0.0,-.02):vec2(cos(ang)*.48,sin(ang)*.43);
     float phase=partyBeat+fi*1.37;
     vec2 q=(sphereXY-center)/.145;
     float figure=stickmanParty(q,phase);
     vec2 rightHand=vec2(.30+sin(phase+2.2)*.25,.34-sin(phase+2.2)*.075
                         +abs(sin(phase*2.0))*.13);
     float mug=tinyMug(q,rightHand+vec2(.07,-.035));
     vec2 cigEnd=vec2(-.30+sin(phase+1.0)*.25,.34+sin(phase+1.0)*.0875
                      +abs(sin(phase*2.0))*.13);
     float cigarette=segmentMask(q,cigEnd,cigEnd+vec2(-.13,.015),.012);
     float smoke=exp(-abs(q.x-(cigEnd.x-.17+sin(t*3.0+fi)*.035))*34.0)
                *smoothstep(cigEnd.y+.04,cigEnd.y+.34,q.y)
                *step(q.y,cigEnd.y+.38);
     vec3 suit=mix(vec3(.95,.28,.72),vec3(.22,.82,1.0),hash(vec2(fi,3.7)));
     c=mix(c,suit,figure*partyReveal*sphereMask);
     c=mix(c,vec3(.96,.72,.24),mug*partyReveal*sphereMask);
     c=mix(c,vec3(.95,.94,.84),cigarette*partyReveal*sphereMask);
     c+=vec3(.62,.72,.8)*smoke*partyReveal*sphereMask*.32;
     // Disco floor pulses and tiny party lights follow the beat.
     float footPulse=exp(-abs(q.y+.53)*35.0)*exp(-abs(q.x)*2.0);
     c+=vec3(.2,.65,1.0)*footPulse*partyReveal*sphereMask*(.12+b*.32);
   }
   float discoAura=exp(-abs(planetDist-planetRadius*.88)*32.0);
   c+=vec3(.18,.9,.45)*discoAura*partyReveal*(.16+b*.35);


   // A companion moon/planet drifts across the near field at deeper zoom.
   float moonReveal=smoothstep(1.4,3.0,zoomDepth);
   vec2 moonCenter=vec2(.34*cos(t*.12),-.28+.045*sin(t*.23));
   float moonRadius=.045+smoothstep(1.8,3.2,zoomDepth)*.035;
   float moonDist=length((uv-.5)*vec2(uSize.x/uSize.y,1.0)-moonCenter);
   float moonMask=1.0-smoothstep(moonRadius-.003,moonRadius+.003,moonDist);
   float moonShade=.25+.75*max(0.0, dot(normalize(vec3((uv-.5)*vec2(uSize.x/uSize.y,1.0)-moonCenter,moonRadius*.65)),lightDir));
   c=mix(c,vec3(.42,.32,.62)*moonShade,moonMask*moonReveal);
   c+=vec3(.65,.45,1.0)*exp(-abs(moonDist-moonRadius)*100.0)*moonReveal*.28;
 }else if(uWorld<1.5){ // Cosmic Collision
   vec2 c1=vec2(sin(t*.72)*.22,cos(t*.4)*.055);
   vec2 c2=-c1;
   float d1=length(p-c1),d2=length(p-c2);
   float shock1=abs(d1-(.18+.035*sin(t*1.7)));
   float shock2=abs(d2-(.18+.035*sin(t*1.7+1.2)));
   float collision=exp(-abs(length(p)-(.12+.05*sin(t*1.3)))*45.0);
   float wave=sin(d1*46.0-t*3.8)+sin(d2*46.0-t*3.8);
   float lens=pow(max(0.0,1.0-abs(d1-d2)*2.2),5.0)*exp(-r*1.4);
   c=vec3(.004,.006,.025);
   c+=vec3(.1,.45,1.0)*exp(-shock1*28.0)*(.45+b);
   c+=vec3(1.0,.08,.36)*exp(-shock2*28.0)*(.45+m);
   c+=vec3(.4,.72,1.0)*exp(-abs(wave)*2.5)*(.18+h*.55);
   c+=vec3(.95,.32,.68)*collision*(.3+b);
   c+=vec3(.16,.3,.9)*lens*.6;
   c+=vec3(1.0,.68,.35)*exp(-r*18.0)*(.12+b*.3);
 }else if(uWorld<2.5){ // Space Journey
   float horizon=max(.025,abs(p.y)+.12);
   vec2 q=vec2(p.x/horizon,p.y/horizon);
   float tunnelR=length(q);
   float streak=pow(max(0.0,sin(atan(q.y,q.x)*18.0+log(tunnelR+.05)*8.0-t*2.0)),18.0);
   float grid=pow(max(0.0,sin(tunnelR*8.0-t*2.5)),9.0);
   float star=starLayer(fract(q*.12+vec2(-t*.45,t*.13)),28.0);
   float warp=fbm(q*.17+vec2(-t*.1,t*.06));
   c=vec3(.002,.006,.02);
   c+=vec3(.025,.12,.34)*exp(-abs(p.y+.05)*3.0);
   c+=vec3(.1,.52,.95)*grid*(.18+h*.55);
   c+=vec3(.6,.28,1.0)*streak*exp(-tunnelR*.18)*(.2+m*.5);
   c+=vec3(.6,.82,1.0)*star*(.5+h);
   c+=vec3(.12,.3,.62)*warp*.22;
   c+=vec3(.2,.65,1.0)*exp(-abs(p.y)*35.0)*(.12+b*.2);
 }else if(uWorld<3.5){ // Ocean World
   float swell=sin(p.x*5.0+t*.65+sin(p.y*3.0-t*.4))*.12;
   float wave=sin(p.x*10.0+t*1.15+sin(p.y*7.0-t))*.045+
              sin(p.x*19.0-t*1.55)*.018+swell;
   float surface=p.y-wave;
   float crest=smoothstep(-.018,.035,surface);
   float foam=pow(max(0.0,1.0-abs(surface)*22.0),5.0);
   float caustic=pow(max(0.0,sin(p.x*16.0+sin(p.y*11.0+t)*2.0)*sin(p.y*21.0-t*1.3)),7.0);
   float deep=fbm(p*3.5+vec2(t*.025,-t*.04));
   c=mix(vec3(.001,.012,.055),vec3(.006,.16,.32),smoothstep(-.5,.65,p.y+deep*.25));
   c=mix(c,vec3(.015,.34,.48),crest*.62);
   c+=vec3(.18,.72,.95)*foam*(.25+b*.65);
   c+=vec3(.12,.58,.9)*caustic*(.2+m*.5);
   c+=vec3(.02,.18,.34)*fbm(p*13.0+vec2(t*.05))*0.25;
   c+=vec3(.55,.82,1.0)*exp(-abs(surface-.025)*90.0)*.16;
 }else if(uWorld<4.5){ // Storm & Fire
   float turbulence=fbm(vec2(p.x*4.5+t*.05,p.y*6.0-t*1.7));
   float tongues=fbm(vec2(p.x*8.0+sin(p.y*3.0+t),p.y*10.0-t*2.4));
   float fire=smoothstep(.12,.82,tongues-p.y*.55);
   float ember=pow(max(0.0,sin(p.x*32.0+fbm(p*9.0-t)*5.0+t*2.0)),16.0);
   float lightning=pow(max(0.0,sin(p.x*19.0+sin(p.y*8.0+t*2.0)*3.5+
       sin(p.y*21.0-t)*.8)),38.0);
   float cloud=fbm(p*4.0+vec2(0.0,-t*.35));
   c=mix(vec3(.002,.004,.02),vec3(.11,.025,.06),cloud*.75);
   c=mix(c,vec3(.95,.12,.012),fire*(.65+b*.35));
   c+=vec3(1.0,.48,.08)*pow(fire,2.0)*(.4+b*.6);
   c+=vec3(1.0,.78,.36)*ember*(.25+h*.6);
   c+=vec3(.52,.78,1.0)*lightning*(.45+h*.55);
   c+=vec3(.12,.18,.35)*turbulence*.2;
 }else if(uWorld<5.5){ // Swargaloka
   float rays=pow(max(0.,cos(a*12.+t*.2)),12.)*exp(-r*1.3);
   c=mix(vec3(.025,.012,.09),vec3(.85,.55,.18),rays*(.7+b));
   c+=vec3(.4,.25,.9)*exp(-abs(p.x-sin(p.y*5.+t)*.12)*18.)*.35;
   c+=vec3(1.0,.72,.35)*pow(max(0.0,cos(a*24.0+t*.08)),18.0)*exp(-r*1.8)*(.18+b*.35);
   c+=vec3(.42,.24,.95)*exp(-abs(sin(r*34.0-t*.12))*.18)*.12;
 }else if(uWorld<6.5){ // Nature World
   float hills=sin(p.x*5.+t*.15)*.12+sin(p.x*11.)*.04;
   float sun=exp(-length(p-vec2(.2,.22))*8.);
   c=mix(vec3(.005,.035,.04),vec3(.04,.28,.12),smoothstep(-.2,.2,p.y-hills));
   c+=vec3(1.,.65,.22)*sun;
   c+=vec3(.1,.5,.18)*n*.25;
   float canopy=fbm(p*9.0+vec2(t*.025,-t*.018));
   c+=vec3(.04,.22,.09)*canopy*.42;
   c+=vec3(1.0,.82,.48)*pow(max(0.0,cos(p.x*17.0+p.y*4.0)),22.0)*sun*.35;
 }else if(uWorld<7.5){ // Neon Dimension
   float grid=pow(max(0.,sin(p.x*28.)*sin(p.y*28.)),18.);
   float rings=pow(max(0.,sin(r*34.-t*2.)),10.);
   c=vec3(.015,.005,.06)+vec3(.1,.9,1.)*grid*(.4+h)+vec3(1.,.05,.65)*rings*(.4+b);
   float scan=pow(max(0.0,1.0-abs(fract(p.y*48.0-t*.2)-.5)*18.0),7.0);
   c+=vec3(.1,.45,1.0)*scan*.18;
   c+=vec3(.8,.12,.75)*fbm(p*11.0+vec2(t*.08))*grid*.3;
 }else if(uWorld<8.5){ // Liquid Dreams
   float flow=sin(p.x*8.+sin(p.y*7.+t)*2.)+cos(p.y*11.-t*1.3);
   c=mix(vec3(.015,.02,.08),vec3(.35,.12,.8),smoothstep(-1.,1.5,flow));
   c=mix(c,vec3(.08,.8,.9),smoothstep(.7,1.7,flow+h*.4));
   float refraction=fbm(p*7.0+vec2(sin(t*.4),cos(t*.3)));
   c+=vec3(.2,.65,1.0)*pow(max(0.0,1.0-abs(fract(flow*.22+refraction*.12)-.5)*7.0),6.0)*.22;
   c+=vec3(.55,.3,1.0)*exp(-abs(p.y-sin(p.x*3.0+t)*.16)*13.0)*.12;
 }else if(uWorld<9.5){ // NeuroFocus
   float kale=abs(sin(a*8.+t*.15)*cos(r*34.-t*.5));
   float rings=abs(sin(r*42.+kale*5.-t));
   c=mix(vec3(.01,.015,.05),vec3(.18,.55,.8),pow(kale*rings,3.));
   c+=vec3(.8,.3,.9)*pow(max(0.,1.-abs(fract(r*8.)-.5)*8.),8.)*(.3+h);
   float synapse=pow(max(0.0,sin(a*17.0+t*.35+fbm(p*5.0))),14.0)*exp(-r*1.4);
   c+=vec3(.25,.85,1.0)*synapse*(.2+h*.4);
   c+=vec3(.35,.2,.75)*fbm(p*14.0-t*.04)*.16;
 }else if(uWorld<10.5){ // Aurora Borealis
   float curtain=sin(p.x*5.+sin(p.x*2.+t)*2.+t*.25);
   float veil=exp(-abs(p.y-.12-curtain*.18)*5.)*(.5+.5*sin(p.x*3.-t));
   c=mix(c,vec3(.04,.65,.48),veil*(.6+b));
   c+=vec3(.25,.3,.95)*exp(-abs(p.y+.1-sin(p.x*3.+t)*.12)*9.)*.45;
   float auroraFold=fbm(vec2(p.x*3.0+t*.05,p.y*4.0-t*.07));
   c+=vec3(.12,.95,.62)*exp(-abs(p.y-.28-sin(p.x*4.0+t*.2)*.2-auroraFold*.12)*15.0)*(.25+m*.4);
   c+=vec3(.35,.5,1.0)*exp(-abs(p.y+.24-cos(p.x*5.0-t*.18)*.14)*20.0)*.22;
 }else if(uWorld<11.5){ // Nebula Drift
   float cloud=noise(p*4.+vec2(t*.08,-t*.13));
   float dust=noise(p*19.-t*.3);
   c=mix(vec3(.015,.008,.055),vec3(.42,.12,.58),smoothstep(.25,.8,cloud));
   c+=vec3(.15,.55,.95)*dust*.28+vec3(.9,.35,.65)*pow(cloud,3.)*(.4+m);
   float nebulaFilament=fbm(p*15.0+vec2(t*.03,-t*.02));
   c+=vec3(.3,.45,1.0)*pow(max(0.0,nebulaFilament-.56),3.0)*1.1;
   c+=vec3(1.0,.35,.6)*starLayer(uv+vec2(.03,-t*.0003),360.0)*(.25+h*.4);
 }else if(uWorld<12.5){ // Quantum Tunnel
   float tunnel=abs(sin(a*9.+1./(r+.04)*.35-t*2.));
   float glow=exp(-r*2.)*(.3+.7*tunnel);
   c+=vec3(.12,.8,1.)*glow*(.5+h);
   c+=vec3(.7,.18,1.)*pow(tunnel,8.)*(.3+b)*smoothstep(1.,.05,r);
   float tunnelRings=pow(max(0.0,cos(1.0/(r+.04)*1.8-t*3.0)),18.0);
   c+=vec3(.2,.85,1.0)*tunnelRings*exp(-r*1.1)*(.2+h*.45);
   c+=vec3(.55,.2,1.0)*exp(-abs(fract(a/6.28318*12.0)-.5)*55.0)*.12;
 }else if(uWorld<13.5){ // Crystal Cave
   vec2 cell=abs(fract(p*7.)-.5);
   float facet=1.-max(cell.x,cell.y);
   float edge=smoothstep(.42,.49,facet);
   c=mix(vec3(.015,.025,.08),vec3(.18,.52,.72),facet*.7);
   c+=vec3(.65,.8,1.)*edge*(.4+h)+vec3(.5,.22,.9)*n*.22;
   float crystalFacet=fbm(p*18.0+vec2(t*.02));
   c+=vec3(.2,.85,1.0)*pow(max(0.0,crystalFacet-.58),3.0)*1.1;
   c+=vec3(.65,.4,1.0)*exp(-abs(sin(a*6.0)*r-.17)*55.0)*.22;
 }else if(uWorld<14.5){ // Electric Storm
   float bolt=pow(max(0.,sin(p.x*17.+sin(p.y*13.+t*2.)*4.)),22.);
   float cloud=noise(p*5.+vec2(0.,-t));
   c=mix(vec3(.012,.01,.045),vec3(.12,.12,.35),cloud*.65);
   c+=vec3(.2,.65,1.)*bolt*(.5+h);
   c+=vec3(.5,.2,.9)*pow(max(0.,sin(a*13.-t)),12.)*.35;
   float branching=pow(max(0.0,sin(p.x*31.0+fbm(p*12.0-t)*7.0)),30.0);
   c+=vec3(.45,.8,1.0)*branching*(.25+h*.6);
   c+=vec3(.16,.24,.55)*pow(cloud,2.0)*.3;
 }else if(uWorld<15.5){ // Solar Flare
   float corona=exp(-abs(r-.22-sin(a*7.+t)*.025)*18.);
   float flare=pow(max(0.,cos(a*6.+t*.4)),14.)*exp(-r*1.4);
   c=mix(vec3(.025,.008,.015),vec3(1.,.2,.025),corona*(.7+b));
   c+=vec3(1.,.72,.2)*flare*(.5+h);
   float solarProminence=pow(max(0.0,cos(a*11.0+t*.22)),24.0)*exp(-abs(r-.22)*16.0);
   c+=vec3(1.0,.36,.04)*solarProminence*(.3+b*.6);
   c+=vec3(1.0,.8,.42)*exp(-abs(r-.29)*35.0)*.14;
 }else if(uWorld<16.5){ // Lunar Eclipse
   float disc=length(p-vec2(.05,.02));
   float rim=exp(-abs(disc-.2)*90.);
   float shadow=1.-smoothstep(.17,.205,disc);
   c+=vec3(.22,.18,.42)*shadow*.65;
   c+=vec3(.8,.22,.12)*rim*(.5+b);
   c+=vec3(.25,.35,.7)*exp(-abs(r-.28)*9.)*.2;
   float corona=exp(-abs(disc-.225)*38.0);
   float eclipseRay=pow(max(0.0,cos(a*19.0+t*.03)),22.0);
   c+=vec3(.9,.3,.12)*corona*(.25+b*.4);
   c+=vec3(.42,.55,1.0)*eclipseRay*exp(-r*1.3)*.2;
 }else if(uWorld<17.5){ // Deep Sea
   float caustic=pow(max(0.,sin(p.x*11.+sin(p.y*9.+t)*2.)*sin(p.y*14.-t)),5.);
   float depth=smoothstep(-.7,.8,p.y);
   c=mix(vec3(.002,.012,.045),vec3(.005,.16,.28),depth);
   c+=vec3(.08,.55,.85)*caustic*(.45+m);
   c+=vec3(.2,.6,1.)*pow(max(0.,sin(a*5.+t)),18.)*exp(-r*2.)*.3;
   float underwaterCaustic=pow(max(0.0,sin(p.x*24.0+sin(p.y*17.0+t)*2.0)*sin(p.y*27.0-t)),8.0);
   c+=vec3(.12,.62,1.0)*underwaterCaustic*(.18+h*.35);
   c+=vec3(.02,.3,.42)*fbm(p*18.0+vec2(t*.02))*0.2;
 }else if(uWorld<18.5){ // Coral Reef
   float coral=noise(p*8.+vec2(sin(t),cos(t)))*sin(a*5.+t*.2);
   float reef=smoothstep(-.15,.5,coral+p.y*.4);
   c=mix(vec3(.005,.04,.12),vec3(.9,.22,.3),reef*.65);
   c+=vec3(.1,.8,.72)*pow(max(0.,sin(r*22.-t)),7.)*(.35+h);
   float branchPattern=abs(sin(a*8.0+sin(a*3.0+t*.1))*sin(r*17.0-t*.2));
   c+=vec3(1.0,.42,.3)*pow(max(0.0,1.0-abs(branchPattern-.4)*6.0),8.0)*.28;
   c+=vec3(.18,.85,.7)*fbm(p*13.0+t*.025)*.18;
 }else if(uWorld<19.5){ // Waterfall
   float stream=noise(vec2(p.x*8.+sin(p.y*4.+t),p.y*3.-t*1.8));
   float cascade=pow(max(0.,sin(p.x*13.+stream*5.)),7.);
   c=mix(vec3(.005,.025,.09),vec3(.04,.28,.55),stream*.55);
   c+=vec3(.35,.75,1.)*cascade*(.5+b);
   float mist=fbm(vec2(p.x*12.0+t*.03,p.y*5.0-t*.25));
   c+=vec3(.5,.8,1.0)*mist*exp(-abs(p.y)*2.5)*.18;
   c+=vec3(.8,.95,1.0)*pow(max(0.0,sin(p.x*34.0+stream*8.0)),15.0)*.12;
 }else if(uWorld<20.5){ // Desert Dunes
   float dune=sin(p.x*4.+sin(p.x*2.)*.7+t*.05)*.12;
   float ridge=exp(-abs(p.y-dune)*25.);
   c=mix(vec3(.035,.018,.045),vec3(.62,.3,.12),smoothstep(-.25,.2,p.y-dune));
   c+=vec3(1.,.68,.3)*ridge*.6;
   c+=vec3(.45,.22,.1)*noise(p*12.)*.18;
   float duneRidge=sin(p.x*7.0+sin(p.x*3.0+t*.04)*1.5);
   c+=vec3(1.0,.78,.42)*exp(-abs(p.y-dune*.7-duneRidge*.025)*42.0)*.28;
   c+=vec3(.95,.38,.12)*exp(-length(p-vec2(-.24,.28))*7.0)*.2;
 }else if(uWorld<21.5){ // Volcanic Core
   float magma=noise(vec2(p.x*5.+sin(p.y*4.),p.y*8.-t));
   float crack=pow(max(0.,sin(p.x*17.+magma*5.+t)),12.);
   c=mix(vec3(.012,.006,.018),vec3(.55,.045,.008),smoothstep(.2,.85,magma));
   c+=vec3(1.,.32,.025)*crack*(.55+b);
   float lavaVein=pow(max(0.0,sin(p.x*28.0+fbm(p*11.0-t)*6.0)),22.0);
   c+=vec3(1.0,.12,.008)*lavaVein*(.3+b*.5);
   c+=vec3(.65,.055,.006)*fbm(p*17.0+vec2(t*.03))*.3;
 }else if(uWorld<22.5){ // Forest Canopy
   float leaf=noise(p*12.+vec2(sin(t*.1),cos(t*.13)));
   float shafts=pow(max(0.,cos(p.x*8.+p.y*3.)),12.);
   c=mix(vec3(.004,.025,.025),vec3(.025,.22,.09),leaf);
   c+=vec3(.65,.9,.28)*shafts*exp(-abs(p.y)*1.2)*(.4+h);
   float leafClusters=fbm(p*15.0+vec2(sin(t*.14),cos(t*.11)));
   c+=vec3(.04,.32,.12)*pow(leafClusters,2.0)*.55;
   c+=vec3(.72,.88,.35)*exp(-abs(p.x-sin(p.y*4.0+t*.1)*.18)*22.0)*.16;
 }else if(uWorld<23.5){ // Sakura Garden
   float petals=pow(max(0.,sin(a*11.+r*22.-t)),12.)*exp(-r*1.1);
   float drift=noise(p*9.+vec2(t*.12,-t*.18));
   c=mix(vec3(.035,.012,.055),vec3(.42,.12,.3),drift*.5);
   c+=vec3(1.,.48,.72)*petals*(.5+m);
   c+=vec3(.8,.65,.85)*pow(max(0.,sin(a*23.+t)),18.)*.2;
   float petalDust=fbm(p*12.0+vec2(t*.12,-t*.17));
   c+=vec3(1.0,.62,.8)*pow(max(0.0,petalDust-.58),3.0)*1.2;
   c+=vec3(.65,.3,.55)*exp(-abs(p.y-sin(p.x*5.0+t*.1)*.22)*20.0)*.18;
 }else if(uWorld<24.5){ // Sacred Geometry
   float petals=abs(sin(a*12.+t*.08)*sin(r*24.-t*.2));
   float lattice=pow(max(0.,1.-abs(petals-.5)*8.),5.);
   c=vec3(.018,.012,.055)+vec3(.85,.58,.22)*lattice*(.35+b);
   c+=vec3(.25,.5,.95)*exp(-abs(sin(a*6.)*r-.12)*45.)*.4;
   float geometryLattice=pow(max(0.0,cos(a*24.0)*cos(r*38.0-t*.12)),14.0);
   c+=vec3(.95,.76,.38)*geometryLattice*(.18+b*.35);
   c+=vec3(.22,.45,.9)*exp(-abs(cos(a*3.0)*r-.24)*52.0)*.2;
 }else if(uWorld<25.5){ // Mandala
   float mandala=abs(sin(a*16.)*cos(r*32.-t*.12));
   float petals=pow(max(0.,1.-abs(mandala-.35)*5.),7.);
   float rings=pow(max(0.,cos(r*48.-t*.3)),16.);
   c=vec3(.025,.008,.06)+vec3(.85,.35,.25)*petals*(.4+m);
   c+=vec3(.95,.72,.32)*rings*(.25+h);
   float lotus=pow(max(0.0,cos(a*24.0+sin(r*12.0)*.3)),18.0)*exp(-r*1.1);
   c+=vec3(1.0,.52,.32)*lotus*(.25+b*.4);
   c+=vec3(.55,.25,1.0)*exp(-abs(fract(r*13.0)-.5)*48.0)*.15;
 }else if(uWorld<26.5){ // Prism Portal
   float spokes=pow(max(0.,cos(a*7.+t*.3)),12.);
   vec3 prism=vec3(.5+.5*sin(t+a*2.),.5+.5*sin(t+2.1+a*2.),.5+.5*sin(t+4.2+a*2.));
   float portal=exp(-abs(r-.25-sin(a*5.+t)*.025)*35.);
   c+=prism*portal*(.55+b)+prism*spokes*exp(-r*1.5)*.22;
   float spectralEdge=exp(-abs(r-.33-sin(a*9.0+t)*.018)*65.0);
   c+=vec3(1.0,.18,.38)*spectralEdge*.4;
   c+=vec3(.12,.85,1.0)*pow(max(0.0,sin(a*15.0-r*32.0+t)),14.0)*.16;
 }else if(uWorld<27.5){ // Holographic City
   vec2 grid=abs(fract(p*vec2(18.,9.))-.5);
   float lines=pow(max(0.,1.-min(grid.x,grid.y)*45.),8.);
   float towers=step(.65,hash(vec2(floor(p.x*18.),0.)))*step(p.y,-.05);
   c=vec3(.006,.018,.055)+vec3(.05,.5,.75)*lines*(.45+h);
   c+=vec3(.75,.15,.8)*towers*exp(-abs(grid.x)*8.)*.5;
   float windows=step(.78,hash(floor(p*vec2(42.0,25.0))))*step(.0,p.y+.1);
   c+=vec3(.12,.7,1.0)*windows*exp(-abs(grid.x)*7.0)*.35;
   c+=vec3(.55,.18,.85)*fbm(p*7.0+vec2(t*.02))*towers*.22;
 }else if(uWorld<28.5){ // Cyberpunk Streets
   float signs=pow(max(0.,sin(p.x*23.+floor(p.y*8.)*2.+t*.2)),18.);
   float road=exp(-abs(p.y+.22+abs(p.x)*.22)*20.);
   c=vec3(.012,.006,.035)+vec3(.12,.04,.35)*noise(p*6.);
   c+=vec3(.05,.85,1.)*signs*(.4+h)+vec3(1.,.08,.42)*road*(.4+b);
   float rain=pow(max(0.0,sin(p.x*95.0+p.y*31.0-t*8.0)),28.0);
   c+=vec3(.22,.52,.9)*rain*.18;
   c+=vec3(.95,.18,.48)*fbm(p*15.0+vec2(t*.08))*road*.24;
 }else if(uWorld<29.5){ // Fractal Bloom
   float petals=abs(sin(a*9.+sin(a*3.+t*.12))*cos(r*25.-t*.3));
   float fractal=pow(max(0.,1.-abs(petals-.45)*5.),7.);
   float core=exp(-r*8.);
   c=mix(vec3(.008,.01,.035),vec3(.38,.12,.72),fractal*(.5+m));
   c+=vec3(.2,.8,1.)*core*(.4+h);
   float bloomRing=pow(max(0.0,cos(a*18.0+sin(a*5.0+t*.1)*.4)),16.0)*exp(-r*1.4);
   c+=vec3(.92,.34,.78)*bloomRing*(.25+m*.45);
   c+=vec3(.18,.75,1.0)*fbm(p*12.0+vec2(t*.025))*fractal*.3;
 }else if(uWorld<30.5){ // MMS Aurora Reactor — braided magnetic plasma curtains
   float field=fbm(vec2(p.x*3.0+t*.08,p.y*5.0-t*.12));
   float curtain=sin(p.x*5.0+field*5.0+t*.22+sin(p.x*2.0-t*.12));
   float sheet=exp(-abs(p.y-curtain*.19)*7.0)*(0.45+0.55*sin(p.x*2.0-t*.18));
   float filament=pow(max(0.0,sin(p.x*31.0+field*9.0-t*1.8)),16.0);
   c=vec3(.003,.008,.03)+vec3(.02,.35,.5)*sheet*(.55+b);
   c+=vec3(.16,.95,.66)*sheet*sheet*(.3+m);
   c+=vec3(.52,.24,1.0)*exp(-abs(p.y+.18+curtain*.12)*13.0)*(.25+h);
   c+=vec3(.48,.9,1.0)*filament*(.2+h*.65);
 }else if(uWorld<31.5){ // MMS Aurora Reactor — polar magnetic crown
   float magnetic=pow(max(0.0,cos(a*8.0+t*.18+fbm(p*5.0)*2.0)),12.0);
   float arc=exp(-abs(r-(.2+.06*sin(a*4.0-t*.15)))*36.0);
   float rays=pow(max(0.0,cos(a*24.0-t*.3)),18.0)*exp(-r*1.1);
   c=vec3(.004,.009,.035)+vec3(.04,.72,.5)*magnetic*exp(-r*1.3);
   c+=vec3(.18,.95,.78)*arc*(.35+b);
   c+=vec3(.55,.28,1.0)*rays*(.18+h*.5);
 }else if(uWorld<32.5){ // MMS Quantum Garden — living probability petals
   float waveA=sin(a*7.0+t*.16+r*9.0), waveB=cos(a*11.0-t*.11-r*13.0);
   float probability=pow(max(0.0,1.0-abs(waveA*waveB)),5.0)*exp(-r*.8);
   float orbit=exp(-abs(r-(.12+.09*sin(a*5.0+t*.1)))*42.0);
   float pollen=pow(max(0.0,sin(a*19.0+r*45.0-t*.7)),18.0);
   c=vec3(.012,.006,.04)+vec3(.22,.18,.75)*probability;
   c+=vec3(.2,.9,.75)*orbit*(.3+b);
   c+=vec3(.95,.42,.78)*pollen*(.2+h*.6);
   c+=vec3(.25,.55,1.0)*fbm(p*13.0+vec2(t*.04,-t*.03))*.22;
 }else if(uWorld<33.5){ // MMS Quantum Garden — entangled lotus lattice
   float petals=pow(max(0.0,cos(a*12.0+sin(r*8.0+t*.12)*1.4)),16.0);
   float lattice=pow(max(0.0,cos(r*34.0-t*.35+a*3.0)),12.0);
   float nodes=pow(max(0.0,sin(a*24.0+r*22.0-t*.5)),22.0)*exp(-r*1.5);
   c=vec3(.014,.008,.045)+vec3(.5,.16,.78)*petals*exp(-r*.8);
   c+=vec3(.18,.8,1.0)*lattice*(.18+m*.55);
   c+=vec3(1.0,.55,.82)*nodes*(.25+h*.65);
 }else if(uWorld<34.5){ // MMS Tidal Nebula — interstellar fluid dynamics
   float current=fbm(vec2(p.x*4.0+sin(p.y*3.0+t*.12),p.y*5.0-t*.18));
   float tide=sin(p.x*7.0+p.y*3.0+current*5.0-t*.28);
   float foam=pow(max(0.0,1.0-abs(tide)),9.0);
   float plume=pow(max(0.0,current-.48),2.0);
   c=mix(vec3(.002,.012,.05),vec3(.02,.24,.42),smoothstep(.18,.82,current));
   c+=vec3(.08,.72,.9)*foam*(.3+b);
   c+=vec3(.46,.18,.78)*plume*(.3+m);
   c+=vec3(.28,.62,1.0)*fbm(p*16.0+vec2(-t*.05,t*.04))*.2;
 }else if(uWorld<36.5){ // MMS Galactic Disco — star system and dancing inhabited world
   vec2 q=p;
   c=vec3(.002,.004,.022);
   float stars=starLayer(uv+vec2(t*.0008,-t*.0004),520.0)+starLayer(uv.yx+vec2(-t*.0005,t*.0003),740.0);
   c+=vec3(.38,.62,1.0)*stars*(.55+h*.85);
   float galaxyDust=fbm(q*2.8+vec2(t*.025,-t*.018));
   c+=mix(vec3(.018,.035,.16),vec3(.22,.06,.36),galaxyDust)*exp(-abs(q.y+.05*sin(q.x*2.0+t*.05))*.75)*.42;
   // A bright sun and three orbiting planets.
   float sun=discMask(q,vec2(-.12,-.04),.075);
   c+=vec3(1.0,.55,.16)*sun*(.8+b);
   c+=vec3(1.0,.3,.08)*exp(-abs(length(q-vec2(-.12,-.04))-.09)*65.0)*.5;
   for(int j=0;j<3;j++){
     float jf=float(j);
     float orbitR=.22+jf*.12;
     float phase=t*(.55-jf*.09)+jf*2.1;
     vec2 pc=vec2(-.12,-.04)+vec2(cos(phase),sin(phase)) * orbitR;
     float orbit=exp(-abs(length(q-vec2(-.12,-.04))-orbitR)*70.0);
     float planet=discMask(q,pc,.025+jf*.006);
     vec3 pcColor=j==0?vec3(.12,.55,1.0):(j==1?vec3(.72,.28,.82):vec3(.16,.82,.55));
     c+=vec3(.12,.22,.5)*orbit*.55;
     c=mix(c,pcColor*(.45+.55*max(0.0,dot(normalize(vec3(q-pc,.04)),normalize(vec3(-.4,.5,.8))))),planet);
     c+=pcColor*exp(-abs(length(q-pc)-(.027+jf*.006))*90.0)*.35;
   }
   // A small curved planet horizon becomes a neon dancefloor.
   float ground=.31+.025*sin(q.x*3.0+t*.25);
   float floorMask=1.0-smoothstep(ground-.006,ground+.006,q.y);
   c=mix(c,vec3(.012,.018,.065)+vec3(.04,.08,.22)*fbm(q*12.0+vec2(t*.04,0.0)),floorMask);
   float laser=pow(max(0.0,sin(q.x*22.0+q.y*7.0+t*2.2)),18.0);
   c+=vec3(.18,.55,1.0)*laser*floorMask*(.2+h*.8);
   // Five tiny stick-figure dancers. Limbs swing and bounce to the audio beat.
   for(int i=0;i<5;i++){
     float fi=float(i);
     float x=-.72+fi*.36;
     float beat=sin(t*(3.0+fi*.17)+fi*1.7)*(0.045+b*.055);
     float bounce=abs(sin(t*3.0+fi*1.8))*(.018+b*.025);
     vec2 base=vec2(x,ground-.015-bounce);
     float head=discMask(q,base+vec2(0.0,.105),.022);
     float body=segmentMask(q,base+vec2(0.0,.08),base+vec2(0.0,.035),.008);
     float armL=segmentMask(q,base+vec2(0.0,.07),base+vec2(-.045+beat,.115+abs(beat)),.006);
     float armR=segmentMask(q,base+vec2(0.0,.07),base+vec2(.045-beat,.12+sin(t*4.0+fi)*.018),.006);
     float legL=segmentMask(q,base+vec2(0.0,.035),base+vec2(-.03+beat*.4,0.0),.007);
     float legR=segmentMask(q,base+vec2(0.0,.035),base+vec2(.035-beat*.4,0.0),.007);
     float dancer=max(head,max(body,max(max(armL,armR),max(legL,legR))));
     vec3 glow=fi<2.0?vec3(.2,.85,1.0):(fi<4.0?vec3(1.0,.32,.72):vec3(.7,.95,.35));
     c=mix(c,glow,dancer);
     // Cartoon beer glass prop for alternating dancers.
     if(i==0||i==3){
       vec2 mug=base+vec2(.06+beat,.105);
       float glass=segmentMask(q,mug,mug+vec2(.018,.036),.006)+segmentMask(q,mug+vec2(.018,.036),mug+vec2(.038,.036),.006)+segmentMask(q,mug+vec2(.038,.036),mug+vec2(.038,0.0),.006)+segmentMask(q,mug,mug+vec2(.038,0.0),.006);
       float foam=discMask(q,mug+vec2(.02,.039),.009);
       c=mix(c,vec3(1.0,.68,.12),clamp(glass+foam,0.0,1.0));
     }
     // Tiny cartoon cigarette and drifting smoke curls on another dancer.
     if(i==2){
       float cig=segmentMask(q,base+vec2(-.055,.11),base+vec2(-.025,.11),.004);
       float ember=discMask(q,base+vec2(-.056,.11),.004);
       float smoke=exp(-abs(q.x-(x-.06+sin(t*2.0+q.y*35.0)*.009)) * 150.0)*smoothstep(base.y+.14,base.y+.29,q.y);
       c=mix(c,vec3(.88,.9,1.0),max(cig,smoke*.5));
       c+=vec3(1.0,.22,.04)*ember;
     }
   }
   c+=vec3(.95,.22,.7)*exp(-abs(q.y-ground)*65.0)*(.25+b*.7);
 }else{ // MMS Galactic Disco — close-up planetary dance party
   vec2 q=p*1.35;
   c=vec3(.002,.004,.018);
   float stars=starLayer(uv+vec2(t*.0006,-t*.0003),560.0);
   c+=vec3(.25,.48,.9)*stars*(.4+h);
   float horizon=.22+.025*sin(q.x*2.0+t*.18);
   float floorMask=1.0-smoothstep(horizon-.006,horizon+.006,q.y);
   c=mix(c,vec3(.012,.012,.045)+vec3(.04,.025,.12)*fbm(q*9.0+vec2(t*.03,0.0)),floorMask);
   // Rotating disco spotlights and pulsing floor rings.
   for(int k=0;k<4;k++){
     float fk=float(k);
     float angle=t*(.4+fk*.08)+fk*1.5708;
     vec2 beam=vec2(cos(angle),sin(angle));
     float spot=exp(-length(q-vec2(beam.x*.48,horizon+.16+beam.y*.12))*12.0);
     c+=vec3(.16,.45,.95)*spot*(.16+m*.45);
   }
   float ring=exp(-abs(length(q*vec2(1.0,.55))-(.34+.035*sin(t*2.0)))*48.0);
   c+=vec3(.72,.18,.85)*ring*(.25+b*.6);
   for(int i=0;i<7;i++){
     float fi=float(i);
     float x=-.84+fi*.28;
     float bounce=abs(sin(t*(3.2+fi*.13)+fi*1.1))*(.025+b*.04);
     float swing=sin(t*4.0+fi*1.8)*(.035+m*.035);
     vec2 base=vec2(x,horizon-.02-bounce);
     float head=discMask(q,base+vec2(0.0,.115),.027);
     float torso=segmentMask(q,base+vec2(0.0,.085),base+vec2(0.0,.035),.009);
     float leftArm=segmentMask(q,base+vec2(0.0,.075),base+vec2(-.055+swing,.14+abs(swing)),.007);
     float rightArm=segmentMask(q,base+vec2(0.0,.075),base+vec2(.055-swing,.13+sin(t*3.0+fi)*.025),.007);
     float leftLeg=segmentMask(q,base+vec2(0.0,.035),base+vec2(-.04+swing*.4,0.0),.008);
     float rightLeg=segmentMask(q,base+vec2(0.0,.035),base+vec2(.04-swing*.4,0.0),.008);
     float figure=max(head,max(torso,max(max(leftArm,rightArm),max(leftLeg,rightLeg))));
     vec3 hue=vec3(.35+.55*sin(fi*1.7),.4+.45*sin(fi*1.7+2.1),.65+.3*sin(fi*1.7+4.2));
     c=mix(c,hue,figure);
     if(i==1||i==4){
       vec2 mug=base+vec2(.065,.12);
       float cup=segmentMask(q,mug,mug+vec2(.025,.04),.006)+segmentMask(q,mug+vec2(.025,.04),mug+vec2(.045,.04),.006)+segmentMask(q,mug+vec2(.045,.04),mug+vec2(.045,0.0),.006)+segmentMask(q,mug,mug+vec2(.045,0.0),.006);
       c=mix(c,vec3(1.0,.62,.08),clamp(cup,0.0,1.0));
     }
     if(i==5){
       float cigarette=segmentMask(q,base+vec2(-.06,.12),base+vec2(-.025,.12),.004);
       float smoke=exp(-abs(q.x-(x-.065+sin(t*2.4+q.y*28.0)*.012))*130.0)*smoothstep(base.y+.14,base.y+.32,q.y);
       c=mix(c,vec3(.88,.92,1.0),max(cigarette,smoke*.45));
       c+=vec3(1.0,.2,.035)*discMask(q,base+vec2(-.061,.12),.004);
     }
   }
   c+=vec3(.22,.7,1.0)*exp(-abs(q.y-horizon)*75.0)*(.2+b*.8);
   c+=vec3(.8,.22,.65)*pow(max(0.0,sin(q.x*18.0+t*2.0)),18.0)*floorMask*(.2+h*.6);
 }
 // Finger-following liquid ripple, shared by all thirty-eight scenes.
.+t*.12))*cos(r*25.-t*.3));
   float fractal=pow(max(0.,1.-abs(petals-.45)*5.),7.);
   float core=exp(-r*8.);
   c=mix(vec3(.008,.01,.035),vec3(.38,.12,.72),fractal*(.5+m));
   c+=vec3(.2,.8,1.)*core*(.4+h);
   float bloomRing=pow(max(0.0,cos(a*18.0+sin(a*5.0+t*.1)*.4)),16.0)*exp(-r*1.4);
   c+=vec3(.92,.34,.78)*bloomRing*(.25+m*.45);
   c+=vec3(.18,.75,1.0)*fbm(p*12.0+vec2(t*.025))*fractal*.3;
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