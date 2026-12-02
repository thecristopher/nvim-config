// Malenia: a jump of the cursor scatters scarlet rot petals from the path it cut, they flutter down
// turning as they fall while a thin crimson wisp fades behind them.

const float DURATION = 0.7; // seconds the petals last
const float MIN_JUMP = 1.5; // in cursor heights
const float REACH = 4.0; // cells the petals can fall away from the path
const int PETALS = 16;
const vec3 ROT = vec3(0.95, 0.22, 0.28);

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

float petal(vec2 p, vec2 at, float size, float angle) {
  vec2 q = turn(angle) * (p - at);
  // pointed at both tips: an ellipse pinched by its own length
  float d = length(q / vec2(size * 0.32, size * 0.13));
  return 1.0 - smoothstep(0.75, 1.0, d);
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
  float wisp = exp(-hit.x / (size * 0.12)) * smoothstep(progress - 0.2, progress + 0.3, hit.y);
  vec3 light = mix(tint, ROT, 0.6) * wisp * 0.55;
  for (int i = 0; i < PETALS; i++) {
    float n = float(i) * 9.71 + iTimeCursorChange * 3.0;
    vec2 start = mix(from, to, hash(n));
    float drop = progress * size * (1.2 + 2.0 * hash(n + 1.3));
    float sway = sin(progress * 9.0 + n) * size * 0.5;
    vec2 at = start + vec2(sway, -drop);
    float angle = n + progress * (4.0 + 6.0 * hash(n + 2.1));
    float shade = 0.65 + 0.35 * hash(n + 4.4);
    light += ROT * shade * petal(fragCoord, at, size, angle);
  }
  fragColor = vec4(base.rgb + light * fade, base.a);
}
