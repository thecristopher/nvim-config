// Elizabeth: a jump of the cursor leaves a rose trail in the cursor's own color, and little hearts
// float up from it while it fades. Typing and single line moves leave nothing behind.

const float DURATION = 0.6; // seconds the trail lasts
const float MIN_JUMP = 1.5; // in cursor heights
const int HEARTS = 7;
const vec3 ROSE = vec3(1.0, 0.45, 0.65);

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

float dot2(vec2 v) {
  return dot(v, v);
}

// signed distance to a heart one unit tall with its tip at the origin (Inigo Quilez)
float heart_distance(vec2 p) {
  p.x = abs(p.x);
  if (p.y + p.x > 1.0) {
    return sqrt(dot2(p - vec2(0.25, 0.75))) - sqrt(2.0) / 4.0;
  }
  return sqrt(min(dot2(p - vec2(0.0, 1.0)), dot2(p - 0.5 * max(p.x + p.y, 0.0)))) * sign(p.x - p.y);
}

float trail(vec2 p, vec2 from, vec2 to, float size, float progress) {
  vec2 hit = segment(p, from, to);
  float alive = smoothstep(progress - 0.15, progress + 0.25, hit.y);
  float thickness = size * mix(0.06, 0.25, hit.y);
  return exp(-hit.x / thickness) * alive;
}

float hearts(vec2 p, vec2 from, vec2 to, float size, float progress, float seed) {
  float light = 0.0;
  for (int i = 0; i < HEARTS; i++) {
    float n = float(i) * 5.31 + seed;
    vec2 start = mix(from, to, hash(n));
    float sway = sin(progress * 6.0 + n) * size * 0.25;
    vec2 at = start + vec2(sway, size * (0.5 + 2.0 * hash(n + 1.0)) * progress);
    float scale = size * mix(0.3, 0.5, hash(n + 2.0));
    vec2 local = (p - at) / scale + vec2(0.0, 0.5);
    float d = heart_distance(local);
    light += (1.0 - smoothstep(0.0, 0.08, d)) + 0.25 * exp(-max(d, 0.0) * 6.0);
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
  float fade = 1.0 - progress;
  vec3 tint = mix(iCurrentCursorColor.rgb, ROSE, 0.5);
  vec3 light = tint * trail(fragCoord, from, to, size, progress) * 0.7;
  light += ROSE * hearts(fragCoord, from, to, size, progress, iTimeCursorChange * 11.0) * 0.6;
  fragColor = vec4(base.rgb + light * fade, base.a);
}
