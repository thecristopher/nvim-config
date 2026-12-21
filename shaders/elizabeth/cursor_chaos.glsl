// Wanda: a jump of the cursor leaves chaos magic behind, scarlet wisps winding around its path and
// motes that spiral out from it as the hex unravels.

const float DURATION = 0.32; // seconds the hex lasts
const float MIN_JUMP = 3.0; // in cursor heights
const float REACH = 3.0; // cells the wisps spiral away from the path
const int MOTES = 9;
const vec3 SCARLET = vec3(1.0, 0.16, 0.32);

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
  vec2 ba = to - from;
  vec2 across = normalize(vec2(-ba.y, ba.x));
  vec2 hit = segment(fragCoord, from, to);
  float alive = smoothstep(progress - 0.2, progress + 0.3, hit.y);
  vec3 color = mix(tint, SCARLET, 0.55);
  vec3 light = vec3(0.0);
  // two wisps braided around the path, out of phase with each other
  for (int strand = 0; strand < 2; strand++) {
    float phase = float(strand) * 3.14159;
    float wave = sin(hit.y * 18.0 - iTime * 14.0 + phase) * size * 0.45 * (0.4 + progress);
    vec2 on_wisp = mix(from, to, hit.y) + across * wave;
    light += color * exp(-length(fragCoord - on_wisp) / (size * 0.07)) * alive;
  }
  for (int i = 0; i < MOTES; i++) {
    float n = float(i) * 6.17 + iTimeCursorChange * 5.0;
    vec2 center = mix(from, to, hash(n));
    float angle = n + iTime * 8.0 * (hash(n + 1.0) - 0.5) * 2.0;
    float radius = size * (0.3 + 1.6 * progress * hash(n + 2.0));
    vec2 at = center + vec2(cos(angle), sin(angle)) * radius;
    light += color * exp(-length(fragCoord - at) / (size * 0.06)) * 0.9;
  }
  fragColor = vec4(base.rgb + light * fade, base.a);
}
