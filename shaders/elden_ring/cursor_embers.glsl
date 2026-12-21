// Elden Ring: a jump of the cursor leaves a trail of grace light in the cursor's own color, and
// embers drift up from it while it fades. Typing and single line moves leave nothing behind.

const float DURATION = 0.26; // seconds the trail lasts
const float MIN_JUMP = 3.0; // in cursor heights
const int EMBERS = 9;
const vec3 EMBER = vec3(1.0, 0.62, 0.22);

float hash(float n) {
  return fract(sin(n) * 43758.5453);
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

// the tail retracts toward the cursor and thins out as the trail fades
float trail(vec2 p, vec2 from, vec2 to, float size, float progress) {
  vec2 hit = segment(p, from, to);
  float alive = smoothstep(progress - 0.15, progress + 0.25, hit.y);
  float thickness = size * mix(0.08, 0.3, hit.y);
  return exp(-hit.x / thickness) * alive;
}

float embers(vec2 p, vec2 from, vec2 to, float size, float progress, float seed) {
  float light = 0.0;
  for (int i = 0; i < EMBERS; i++) {
    float n = float(i) * 7.13 + seed;
    vec2 start = mix(from, to, hash(n));
    vec2 rise = vec2(hash(n + 1.7) - 0.5, 0.6 + hash(n + 3.1)) * size * 2.5 * progress;
    float radius = size * mix(0.05, 0.12, hash(n + 5.3));
    float d = length(p - start - rise);
    float flicker = 0.6 + 0.4 * sin(iTime * 30.0 + n);
    light += ((1.0 - smoothstep(0.0, radius, d)) + 0.3 * exp(-d / (radius * 2.0))) * flicker;
  }
  return light;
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
  float strength = smoothstep(MIN_JUMP, 16.0, distance(from, to) / max(size, 0.001));
  progress /= mix(0.55, 1.0, strength);
  if (progress >= 1.0) {
    fragColor = base;
    return;
  }
  float fade = (1.0 - progress) * mix(0.28, 0.82, strength);
  vec3 light = iCurrentCursorColor.rgb * trail(fragCoord, from, to, size, progress) * 0.8;
  light += EMBER * embers(fragCoord, from, to, size, progress, iTimeCursorChange * 13.0);
  fragColor = vec4(base.rgb + light * fade, base.a);
}
