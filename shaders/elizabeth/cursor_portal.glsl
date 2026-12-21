// Magik: a jump of the cursor goes through her stepping discs, a ring of runes closing where it
// left and another one opening where it lands, the light of Limbo burning at their edges.

const float DURATION = 0.29; // seconds the discs last
const float MIN_JUMP = 3.0; // in cursor heights
const float REACH = 2.5; // cells a disc reaches around the cursor
const vec3 LIMBO = vec3(1.0, 0.78, 0.35);

float hash(float n) {
  return fract(sin(n) * 43758.5453);
}

float hash2(vec2 v) {
  return fract(sin(dot(v, vec2(127.1, 311.7))) * 43758.5453);
}

// smooth value noise, enough to make flames and mist move without a texture
float noise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  float a = hash2(i);
  float b = hash2(i + vec2(1.0, 0.0));
  float c = hash2(i + vec2(0.0, 1.0));
  float d = hash2(i + vec2(1.0, 1.0));
  return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

mat2 turn(float angle) {
  float c = cos(angle);
  float s = sin(angle);
  return mat2(c, -s, s, c);
}

// Ghostty gives the cursor as its top left corner and size, with y growing upward
vec2 center_of(vec4 cursor) {
  return cursor.xy + vec2(0.5, -0.5) * cursor.zw;
}

// distance to the segment and how far along it the point falls, 0 at a and 1 at b
vec2 segment(vec2 p, vec2 a, vec2 b) {
  vec2 pa = p - a;
  vec2 ba = b - a;
  float along = clamp(dot(pa, ba) / max(dot(ba, ba), 0.0001), 0.0, 1.0);
  return vec2(length(pa - ba * along), along);
}

// a ring with runes ticked around it, turning as it shows
float disc(vec2 p, vec2 at, float radius, float size, float spin) {
  vec2 q = p - at;
  float d = length(q);
  float ring = exp(-abs(d - radius) / (size * 0.06));
  float angle = atan(q.y, q.x) + spin;
  float runes = step(0.55, fract(angle * 12.0 / 6.28318)) * exp(-abs(d - radius * 0.82) / (size * 0.05));
  float floor_glow = (1.0 - smoothstep(0.0, radius, d)) * 0.18;
  return ring + runes * 0.7 + floor_glow;
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
  vec4 base = texture(iChannel0, fragCoord / iResolution.xy);
  fragColor = base;
  float progress = (iTime - iTimeCursorChange) / DURATION;
  if (progress >= 1.0 || progress < 0.0) {
    return;
  }
  vec2 to = center_of(iCurrentCursor);
  vec2 from = center_of(iPreviousCursor);
  float size = max(iCurrentCursor.w, 1.0);
  if (distance(from, to) < MIN_JUMP * size) {
    return;
  }
  // pixels far from the jump skip the work, the effects never reach past a few cells
  vec2 low = min(from, to) - vec2(REACH * size);
  vec2 high = max(from, to) + vec2(REACH * size);
  if (any(lessThan(fragCoord, low)) || any(greaterThan(fragCoord, high))) {
    return;
  }
  float strength = smoothstep(MIN_JUMP, 16.0, distance(from, to) / max(size, 0.001));
  progress /= mix(0.55, 1.0, strength);
  if (progress >= 1.0) {
    fragColor = base;
    return;
  }
  float fade = (1.0 - progress) * mix(0.28, 0.82, strength);
  vec3 tint = iCurrentCursorColor.rgb;
  vec3 color = mix(tint, LIMBO, 0.5);
  float closing = size * 1.4 * (1.0 - smoothstep(0.0, 0.5, progress));
  float opening = size * 1.4 * sin(3.14159 * min(progress * 1.6, 1.0));
  vec3 light = vec3(0.0);
  if (closing > 0.5) {
    light += color * disc(fragCoord, from, closing, size, -iTime * 4.0);
  }
  if (opening > 0.5) {
    light += color * disc(fragCoord, to, opening, size, iTime * 4.0);
  }
  fragColor = vec4(base.rgb + light * fade, base.a);
}
