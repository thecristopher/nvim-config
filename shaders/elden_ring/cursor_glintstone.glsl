// Ranni: a jump of the cursor leaves glintstone dust along its path, small four pointed stars that
// twinkle in place in the cold blue of the night sky and go out one by one.

const float DURATION = 0.8; // seconds the stars last
const float MIN_JUMP = 1.5; // in cursor heights
const float REACH = 2.0; // cells the stars sit away from the path
const int STARS = 18;
const vec3 GLINT = vec3(0.55, 0.72, 1.0);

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

// a cross of light around a bright core, the shape of a star seen through cold air
float star(vec2 p, vec2 at, float size) {
  vec2 q = abs(p - at) / size;
  float rays = exp(-q.x * 40.0) * exp(-q.y * 4.0) + exp(-q.y * 40.0) * exp(-q.x * 4.0);
  float core = exp(-length(q) * 18.0);
  return rays * 0.8 + core;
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
  float streak = exp(-hit.x / (size * 0.08)) * smoothstep(progress - 0.1, progress + 0.2, hit.y);
  vec3 color = mix(tint, GLINT, 0.65);
  vec3 light = color * streak * 0.5;
  for (int i = 0; i < STARS; i++) {
    float n = float(i) * 5.37 + iTimeCursorChange * 7.0;
    vec2 at = mix(from, to, hash(n)) + (vec2(hash(n + 1.1), hash(n + 2.2)) - 0.5) * size * 2.0;
    // each star goes out at its own moment and twinkles until then
    float life = smoothstep(0.0, 0.15, hash(n + 3.3) - progress * 1.1 + 0.1);
    float twinkle = 0.55 + 0.45 * sin(iTime * 25.0 + n * 3.0);
    float scale = size * (0.6 + 0.8 * hash(n + 4.4));
    light += color * star(fragCoord, at, scale) * life * twinkle;
  }
  fragColor = vec4(base.rgb + light * fade, base.a);
}
