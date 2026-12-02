// Psylocke: a jump of the cursor is a cut of her psychic katana, a razor thin line of light that
// tapers at both ends, and the psychic butterfly flares where the blade lands.

const float DURATION = 0.4; // seconds the cut lasts
const float MIN_JUMP = 1.5; // in cursor heights
const float REACH = 2.5; // cells the butterfly opens around the cursor
const vec3 PSYCHIC = vec3(0.85, 0.35, 1.0);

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

// one wing as an ellipse turned out from the body, its outline brighter than its inside
float wing(vec2 p, vec2 offset, vec2 radii, float angle) {
  vec2 q = turn(angle) * (p - offset);
  float d = length(q / radii);
  return (1.0 - smoothstep(0.9, 1.0, d)) * 0.25 + exp(-abs(d - 1.0) * 12.0) * 0.8;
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
  float fade = 1.0 - progress;
  vec3 tint = iCurrentCursorColor.rgb;
  vec2 hit = segment(fragCoord, from, to);
  float taper = sin(3.14159 * hit.y);
  float core = exp(-hit.x / (size * 0.025 * max(taper, 0.05))) * taper;
  float glow = exp(-hit.x / (size * 0.3)) * taper * 0.35;
  vec3 color = mix(tint, PSYCHIC, 0.5);
  vec3 light = (vec3(1.0) * core + color * glow) * (1.0 - smoothstep(0.0, 0.6, progress));
  // the butterfly opens fast and folds away as the cut fades
  float open = smoothstep(0.0, 0.25, progress) * size;
  vec2 p = fragCoord - to;
  float wings = 0.0;
  for (int side = 0; side < 2; side++) {
    float s = float(side) * 2.0 - 1.0;
    vec2 q = vec2(p.x * s, p.y);
    wings += wing(q, vec2(0.75, 0.45) * open, vec2(0.75, 0.55) * open + 0.001, 0.5);
    wings += wing(q, vec2(0.55, -0.45) * open, vec2(0.5, 0.38) * open + 0.001, -0.6);
  }
  light += color * wings;
  fragColor = vec4(base.rgb + light * fade, base.a);
}
