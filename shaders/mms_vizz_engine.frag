#include <flutter/runtime_effect.glsl>
uniform vec2 uSize;
uniform float uTime;
uniform float uBass;
uniform float uMid;
uniform float uTreble;
uniform float uEnergy;
uniform float uScene;
uniform float uPreset;
uniform float uLowMid;
uniform float uHighMid;
uniform float uBeat;
uniform float uSpeed;
uniform float uGlow;
uniform float uKaleidoscope;
uniform float uSpectrum[48];
out vec4 fragColor;

#define PI 3.14159265359
#define TAU 6.28318530718

float hash21(vec2 p) {
  p = fract(p * vec2(123.34, 456.21));
  p += dot(p, p + 45.32);
  return fract(p.x * p.y);
}
float noise21(vec2 p) {
  vec2 i = floor(p), f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
             mix(hash21(i + vec2(0.0, 1.0)), hash21(i + 1.0), f.x), f.y);
}
float lineGlow(float d, float width) {
  return exp(-abs(d) / max(width, 0.0005));
}
float gridCell(float v) {
  float d = min(fract(v), 1.0 - fract(v));
  return 1.0 - smoothstep(0.012, 0.045, d);
}
vec3 palette(float id, float k) {
  vec3 a = vec3(0.05, 0.82, 1.0);
  vec3 b = vec3(0.40, 0.16, 1.0);
  vec3 c = vec3(0.95, 0.34, 0.78);
  if (id < 0.5) {
    a = vec3(0.08, 0.90, 0.78); b = vec3(0.22, 0.34, 1.0); c = vec3(0.74, 0.42, 1.0);
  } else if (id < 1.5) {
    a = vec3(1.0, 0.20, 0.045); b = vec3(1.0, 0.62, 0.12); c = vec3(1.0, 0.90, 0.48);
  } else if (id < 2.5) {
    a = vec3(0.06, 0.95, 0.35); b = vec3(0.02, 0.68, 0.90); c = vec3(0.75, 1.0, 0.18);
  } else if (id < 3.5) {
    a = vec3(1.0, 0.18, 0.62); b = vec3(0.10, 0.76, 1.0); c = vec3(0.82, 0.48, 1.0);
  } else if (id < 4.5) {
    a = vec3(0.48, 0.65, 0.82); b = vec3(0.82, 0.90, 1.0); c = vec3(1.0, 1.0, 1.0);
  } else if (id < 5.5) {
    a = vec3(0.72, 0.12, 1.0); b = vec3(0.08, 1.0, 0.58); c = vec3(0.10, 0.68, 1.0);
  } else if (id < 6.5) {
    a = vec3(0.02, 0.78, 0.82); b = vec3(0.12, 0.36, 0.72); c = vec3(1.0, 0.68, 0.20);
  } else {
    a = vec3(0.98, 0.20, 0.45); b = vec3(0.18, 0.48, 1.0); c = vec3(0.35, 1.0, 0.72);
  }
  if (id > 3.5 && id < 4.5) {
    return mix(a, c, clamp(k, 0.0, 1.0));
  }
  return mix(mix(a, b, smoothstep(0.0, 1.0, k)), c, 0.22 + 0.28 * sin(k * PI));
}
void main() {
  vec2 uv = FlutterFragCoord().xy / uSize;
  vec2 p = (uv - 0.5) * vec2(uSize.x / uSize.y, 1.0);
  float bass = clamp(uBass, 0.0, 1.0);
  float lowMid = clamp(uLowMid, 0.0, 1.0);
  float mid = clamp(uMid, 0.0, 1.0);
  float highMid = clamp(uHighMid, 0.0, 1.0);
  float treble = clamp(uTreble, 0.0, 1.0);
  float energy = clamp(uEnergy, 0.0, 1.0);
  float beat = clamp(uBeat, 0.0, 1.0);
  float speed = clamp(uSpeed, 0.25, 2.5);
  float glow = clamp(uGlow, 0.0, 1.5);
  float t = uTime * speed * (0.65 + energy * 0.24);
  float scene = floor(uScene + 0.5);
  float preset = floor(uPreset + 0.5);
  vec2 q = p;
  float radius = length(q);
  float angle = atan(q.y, q.x);

  // Optional six-fold kaleidoscope transform, applied before scene geometry.
  if (uKaleidoscope > 0.5) {
    float sector = TAU / 6.0;
    angle = abs(mod(angle + sector * 0.5, sector) - sector * 0.5);
    q = vec2(cos(angle), sin(angle)) * radius;
  }

  vec3 c = vec3(0.002, 0.004, 0.014);
  vec3 ink = palette(preset, 0.18);
  vec3 midColor = palette(preset, 0.56);
  vec3 hot = palette(preset, 0.94);
  float pulse = 0.55 + 0.45 * sin(t * 1.3);

  if (scene < 0.5) {
    // MESH GRID — a perspective terrain with bass-driven elevation and mid-driven ripples.
    float depth = max(0.12, q.y + 1.10);
    vec2 g = vec2(q.x / depth * 5.2, 1.0 / depth * 7.5 - t * 0.34);
    float terrain = sin(g.x * 0.80 + t * 0.7) * 0.18
                  + cos(g.y * 0.62 - t) * 0.11
                  + sin(g.x * 0.36 + g.y * 0.5) * (0.07 + bass * 0.22)
                  + sin(g.x * 1.5 - t * 1.8) * (0.025 + mid * 0.07);
    float gx = gridCell(g.x + terrain * 1.1);
    float gy = gridCell(g.y + terrain * 2.8);
    float mesh = max(gx, gy) * smoothstep(-0.72, -0.18, q.y);
    float crest = exp(-abs(terrain - q.y * 0.45) * 4.0);
    c += ink * mesh * (0.22 + 0.45 * mid + beat * 0.35);
    c += midColor * crest * (0.15 + bass * 0.5);
    c += hot * pow(max(0.0, crest), 4.0) * (0.2 + highMid * 0.65);
    float horizon = lineGlow(q.y - 0.18, 0.012);
    c += hot * horizon * 0.35;
  } else if (scene < 1.5) {
    // EQUALIZER RINGS — five independent frequency arcs orbit a reactive core.
    float band = bass;
    if (angle > -PI * 0.60 && angle < -PI * 0.20) band = lowMid;
    else if (angle >= -PI * 0.20 && angle < PI * 0.20) band = mid;
    else if (angle >= PI * 0.20 && angle < PI * 0.60) band = highMid;
    else if (angle >= PI * 0.60 || angle < -PI * 0.60) band = treble;
    float ringIndex = floor(radius * 19.0);
    float ringRadius = 0.16 + ringIndex * 0.039 + band * 0.13;
    float arc = abs(sin(angle * (7.0 + ringIndex * 0.35) + t * (0.5 + band)));
    float ringActive = lineGlow(radius - ringRadius, 0.008 + energy * 0.007);
    float gaps = smoothstep(0.20, 0.72, arc);
    c += ink * ringActive * gaps * (0.22 + band * 0.95);
    c += midColor * lineGlow(radius - (0.13 + bass * 0.06), 0.018) * (0.22 + bass);
    c += hot * exp(-radius * 5.5) * (0.25 + beat * 1.2);
  } else if (scene < 2.5) {
    // WAVY FORM — a layered oscilloscope ribbon; each band shapes a different harmonic.
    float y0 = sin(q.x * 7.0 + t * 1.2) * (0.12 + bass * 0.24);
    float y1 = sin(q.x * 13.0 - t * 0.86 + lowMid * 2.0) * (0.045 + mid * 0.13);
    float y2 = sin(q.x * 23.0 + t * 0.58 + highMid * 3.0) * (0.018 + treble * 0.075);
    float d0 = lineGlow(q.y - y0, 0.010 + bass * 0.012);
    float d1 = lineGlow(q.y - y0 - y1 - 0.16, 0.006 + mid * 0.009);
    float d2 = lineGlow(q.y - y0 - y1 - y2 + 0.16, 0.004 + treble * 0.008);
    c += ink * d0 * (0.35 + bass * 0.9);
    c += midColor * d1 * (0.32 + mid * 0.95);
    c += hot * d2 * (0.25 + treble * 0.9);
    c += midColor * exp(-abs(q.y - y0) * 2.5) * 0.08;
  } else if (scene < 3.5) {
    // TEXTURED SPHERE — spherical shell with animated latitude/longitude detail.
    float r = length(q * vec2(1.0, 1.08));
    float sphere = 1.0 - smoothstep(0.36, 0.39, r);
    float z = sqrt(max(0.0, 0.39 * 0.39 - r * r));
    float longitude = atan(q.y, q.x);
    float lat = atan(z, max(r, 0.001));
    float marble = noise21(vec2(longitude * 3.0 + t * 0.28, lat * 8.0 - t * 0.2));
    float bands = sin(longitude * 13.0 + lat * 18.0 + marble * 5.0 + t * 0.35);
    float rim = lineGlow(r - (0.34 + bass * 0.035), 0.014);
    c += ink * sphere * (0.16 + marble * 0.32 + bands * 0.12 + mid * 0.28);
    c += midColor * sphere * pow(max(0.0, bands), 5.0) * (0.35 + highMid);
    c += hot * rim * (0.38 + bass * 0.78 + beat * 0.35);
    c += vec3(0.55, 0.78, 1.0) * pow(max(0.0, 1.0 - length(q - vec2(-0.12, 0.14)) * 4.2), 7.0) * sphere;
  } else if (scene < 4.5) {
    // DOT GRID — a perspective point field with expanding bass ripples.
    float perspective = 1.0 / max(0.24, q.y + 1.38);
    vec2 cell = q * vec2(17.0, 11.0) * perspective;
    vec2 local = abs(fract(cell) - 0.5);
    float dotShape = 1.0 - smoothstep(0.055, 0.105, length(local));
    float wave = sin(length(q) * 23.0 - t * 2.2) * (0.018 + bass * 0.095);
    float reactive = 0.22 + mid * 0.5 + beat * 0.5 + wave;
    float horizon = smoothstep(-0.75, 0.25, q.y);
    c += ink * dotShape * horizon * (0.18 + max(0.0, reactive));
    c += midColor * lineGlow(length(q) - (0.18 + mod(t * 0.1, 0.55)), 0.008) * (0.18 + bass * 0.45);
    c += hot * dotShape * highMid * 0.55;
  } else if (scene < 5.5) {
    // PARTICLE DANCE — deterministic orbiting particles, driven by separate bands.
    for (int i = 0; i < 24; i++) {
      float fi = float(i);
      vec2 seed = vec2(fi * 1.731 + 2.1, fi * 2.417 + 7.8);
      float h = hash21(seed);
      int bin = int(mod(fi * 2.0, 48.0));
      float spectral = uSpectrum[bin];
      float a = h * TAU + t * (0.11 + h * 0.28) * (i % 2 == 0 ? 1.0 : -1.0);
      float orbit = 0.10 + fract(h * 13.7) * 0.58 + (bass * 0.07 + spectral * 0.09) * sin(t + fi);
      vec2 pos = vec2(cos(a), sin(a)) * orbit;
      pos.y += sin(t * (0.45 + h) + fi) * (0.04 + mid * 0.10);
      float size = 0.0035 + fract(h * 91.0) * 0.008 + (treble + spectral) * 0.003;
      float d = lineGlow(length(q - pos), size);
      vec3 pc = palette(preset, fract(h + highMid * 0.18));
      c += pc * d * (0.18 + energy * 0.8 + beat * h);
    }
    c += hot * exp(-radius * 3.0) * (0.12 + bass * 0.38);
  } else if (scene < 6.5) {
    // AUDIO TUNNEL — a deep, spiraling particle tunnel with beat-synchronized depth.
    float a = atan(q.y, q.x);
    float d = max(radius, 0.025);
    float depth = fract(1.0 / d * 0.19 - t * (0.34 + bass * 0.28));
    float twist = sin(a * 7.0 + t * 0.42 + depth * 9.0);
    float ribs = pow(max(0.0, 1.0 - abs(twist)), 10.0);
    float rings = lineGlow(depth - 0.5, 0.025 + beat * 0.035);
    float spokes = pow(max(0.0, cos(a * 15.0 + t * 0.2)), 14.0);
    c += ink * ribs * (0.2 + mid * 0.65) * (0.3 + depth);
    c += midColor * rings * (0.35 + bass * 0.75);
    c += hot * spokes * exp(-radius * 1.5) * (0.2 + treble * 0.7);
  } else if (scene < 7.5) {
    // FREQUENCY HALLWAY — five frequency zones light up a receding corridor.
    float x = abs(q.x);
    float lane = floor((x + 0.08) * 8.0);
    float localX = fract((x + 0.08) * 8.0);
    float band = bass;
    if (lane < 2.0) band = lowMid;
    else if (lane < 4.0) band = mid;
    else if (lane < 6.0) band = highMid;
    else band = treble;
    float depth = fract((q.y + 0.9) * 8.0 - t * (0.18 + band * 0.16));
    float pillar = lineGlow(localX - 0.5, 0.13) * smoothstep(0.02, 0.35, depth);
    float floorLine = gridCell((q.y + 0.9) * 13.0 - t * 0.7);
    c += ink * pillar * (0.15 + band * 0.9);
    c += midColor * floorLine * (0.10 + mid * 0.35);
    c += hot * exp(-abs(q.x) * 6.0) * (0.12 + beat * 0.95);
  } else if (scene < 8.5) {
    // POLAR CURVES — spirograph/rose curves that breathe with melody and treble.
    float petals = 6.0 + floor(mid * 7.0);
    float rose = abs(sin(angle * petals + t * 0.22 + lowMid * 2.0));
    float r0 = 0.18 + 0.22 * rose + 0.035 * sin(angle * 3.0 + t + bass);
    float curve = lineGlow(radius - r0, 0.006 + highMid * 0.009);
    float inner = lineGlow(radius - (0.12 + 0.025 * sin(angle * 11.0 - t)), 0.009);
    c += ink * curve * (0.26 + mid * 0.75);
    c += hot * inner * (0.25 + treble * 0.82);
    c += midColor * exp(-abs(rose - 0.5) * 12.0) * exp(-radius * 1.8) * 0.12;
  } else if (scene < 9.5) {
    // LIGHT FALL — falling filaments and sparks with treble-driven flicker.
    float column = floor((q.x + 1.0) * 27.0);
    float x = fract((q.x + 1.0) * 27.0) - 0.5;
    float fall = fract(q.y * 5.5 - t * (0.45 + highMid * 0.7) + hash21(vec2(column, 3.0)));
    float streak = lineGlow(x, 0.035 + treble * 0.025) * (1.0 - smoothstep(0.1, 0.95, fall));
    float spark = pow(max(0.0, 1.0 - abs(fall - 0.10) * 9.0), 3.0);
    c += ink * streak * (0.16 + mid * 0.6);
    c += hot * spark * streak * (0.3 + treble * 0.9);
  } else if (scene < 10.5) {
    // CLASSIC SPECTRUM — visible five-band grouped bars, not fabricated FFT bins.
    float bar = floor((uv.x) * 48.0);
    int bin = int(clamp(bar, 0.0, 47.0));
    float band = uSpectrum[bin];
    float variation = 0.82 + hash21(vec2(bar, 1.0)) * 0.18;
    float height = (0.035 + band * 0.82 + beat * 0.10) * variation;
    float cellY = fract(uv.y * 26.0);
    float activeBlocks = step(1.0 - height, uv.y);
    float block = step(0.10, cellY) * step(cellY, 0.84);
    vec3 spectrumColor = mix(ink, hot, smoothstep(0.0, 1.0, uv.y));
    c += spectrumColor * activeBlocks * block * (0.2 + band * 0.95);
    c += hot * lineGlow(uv.y - height, 0.008) * (0.2 + band);
  } else {
    // BUG EYED — twin reactive spheres with a bass pulse and treble-driven irises.
    vec2 left = q - vec2(-0.25, 0.05);
    vec2 right = q - vec2(0.25, 0.05);
    float eyeL = length(left * vec2(1.0, 1.08));
    float eyeR = length(right * vec2(1.0, 1.08));
    float shellL = 1.0 - smoothstep(0.19, 0.205, eyeL);
    float shellR = 1.0 - smoothstep(0.19, 0.205, eyeR);
    vec2 irisShift = vec2(sin(t * 0.7), cos(t * 0.54)) * (0.018 + highMid * 0.04);
    float irisL = length(left - irisShift - vec2(0.0, -0.015));
    float irisR = length(right + irisShift - vec2(0.0, -0.015));
    c += ink * (shellL + shellR) * (0.2 + mid * 0.5);
    c += midColor * lineGlow(irisL - (0.07 + bass * 0.018), 0.018) * 0.9;
    c += hot * lineGlow(irisR - (0.07 + bass * 0.018), 0.018) * 0.9;
    c += vec3(0.82, 0.92, 1.0) * (1.0 - smoothstep(0.018, 0.03, irisL)) * shellL;
    c += vec3(0.82, 0.92, 1.0) * (1.0 - smoothstep(0.018, 0.03, irisR)) * shellR;
    c += hot * exp(-radius * 4.0) * beat * 0.35;
  }

  // A restrained central audio halo gives the composition a shared heartbeat.
  float core = lineGlow(radius - (0.055 + bass * 0.028 + beat * 0.018), 0.007 + energy * 0.007);
  c += hot * core * (0.08 + glow * 0.22 + beat * 0.3);

  // Bloom-style highlight lift. This is a single-pass glow treatment, not a costly blur pass.
  float luminance = dot(c, vec3(0.2126, 0.7152, 0.0722));
  c += c * smoothstep(0.20, 1.2, luminance) * glow * 0.55;
  c += hot * exp(-radius * 2.1) * (0.02 + glow * 0.04) * pulse;

  // Contrast and cinematic vignette keep the black level intentional.
  float vignette = 1.0 - smoothstep(0.55, 1.28, length(p));
  c *= mix(0.48, 1.0, vignette);
  c = max(c, vec3(0.0));
  fragColor = vec4(c, 1.0);
}
