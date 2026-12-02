// Raven: a jump of the cursor sheds dark feathers from her soul self, they drift down along the
// path, black against the page with a faint violet edge, and the shadow of the raven fades.

const float DURATION = 0.8; // seconds the feathers drift
const float MIN_JUMP = 1.5; // in cursor heights
const float REACH = 3.5; // cells the feathers drift from the path
const int FEATHERS = 12;
const vec3 SOUL = vec3(0.62, 0.42, 1.0);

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

// a long feather with a lighter shaft down its middle, dark inside and lit at the edge
vec2 feather(vec2 p, vec2 at, float size, float angle) {
  vec2 q = turn(angle) * (p - at);
  float d = length(q / vec2(size * 0.45, size * 0.12));
  float body = 1.0 - smoothstep(0.8, 1.0, d);
  float edge = exp(-abs(d - 0.95) * 7.0) * 1.1 + (1.0 - smoothstep(0.0, 0.15, abs(q.y) / size)) * body * 0.5;
  return vec2(body, edge);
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
  float shadow = exp(-hit.x / (size * 0.35)) * smoothstep(progress - 0.2, progress + 0.4, hit.y);
  float dark = shadow * 0.5;
  float edge = 0.0;
  for (int i = 0; i < FEATHERS; i++) {
    float n = float(i) * 8.33 + iTimeCursorChange * 2.0;
    vec2 start = mix(from, to, hash(n));
    float drop = progress * size * (0.8 + 1.8 * hash(n + 1.0));
    float sway = sin(progress * 6.0 + n) * size * 0.6;
    float angle = 0.6 + sin(progress * 5.0 + n) * 0.5;
    vec2 f = feather(fragCoord, start + vec2(sway, -drop), size, angle);
    dark = max(dark, f.x * 0.85);
    edge += f.y;
  }
  vec3 shaded = base.rgb * (1.0 - dark * fade);
  fragColor = vec4(shaded + mix(tint, SOUL, 0.5) * edge * fade * 0.8, base.a);
}
