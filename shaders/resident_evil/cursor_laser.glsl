// Resident Evil: a jump of the cursor sweeps a laser sight from where it was to where it lands, and
// the red dot sits on the target while the beam fades. Typing and single line moves leave nothing.

const float DURATION = 0.32; // seconds the sight lasts
const float MIN_JUMP = 1.5; // in cursor heights
const vec3 LASER = vec3(1.0, 0.1, 0.06);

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

// a thin hot core inside a soft halo, retracting toward the target
float beam(vec2 p, vec2 from, vec2 to, float progress) {
  vec2 hit = segment(p, from, to);
  float alive = smoothstep(progress, progress + 0.2, hit.y);
  float core = 1.0 - smoothstep(0.6, 1.6, hit.x);
  float halo = exp(-hit.x / 5.0) * 0.45;
  return (core + halo) * alive;
}

float red_dot(vec2 p, vec2 at, float size) {
  float d = length(p - at);
  return (1.0 - smoothstep(size * 0.08, size * 0.16, d)) + exp(-d / (size * 0.35)) * 0.5;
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
  float light = beam(fragCoord, from, to, progress) + red_dot(fragCoord, to, size);
  fragColor = vec4(base.rgb + LASER * light * fade, base.a);
}
