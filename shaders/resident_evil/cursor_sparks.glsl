// Claire: a jump of the cursor throws sparks off its path like a bike laid down on the asphalt, hot
// streaks that fly out, arc down under their own weight and cool as they go.

const float DURATION = 0.5; // seconds the sparks fly
const float MIN_JUMP = 1.5; // in cursor heights
const float REACH = 4.0; // cells the sparks fly from the path
const int SPARKS = 22;
const vec3 HOT = vec3(1.0, 0.78, 0.42);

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
  float fade = 1.0 - progress;
  vec3 tint = iCurrentCursorColor.rgb;
  vec2 hit = segment(fragCoord, from, to);
  float scrape = exp(-hit.x / (size * 0.07)) * smoothstep(progress, progress + 0.25, hit.y);
  vec3 light = mix(tint, HOT, 0.5) * scrape * 0.7;
  float t = progress * DURATION;
  for (int i = 0; i < SPARKS; i++) {
    float n = float(i) * 3.91 + iTimeCursorChange * 11.0;
    vec2 start = mix(from, to, 0.5 + 0.5 * hash(n));
    vec2 velocity = vec2(hash(n + 1.0) - 0.5, 0.4 + hash(n + 2.0)) * size * 14.0;
    vec2 gravity = vec2(0.0, -size * 40.0);
    vec2 at = start + velocity * t + 0.5 * gravity * t * t;
    // each spark is a short streak along where it is heading
    vec2 heading = velocity + gravity * t;
    vec2 tail = at - heading * 0.025;
    float d = segment(fragCoord, tail, at).x;
    float glow = exp(-d / (size * 0.05));
    vec3 color = mix(HOT, tint, progress);
    light += color * glow * (0.6 + 0.4 * hash(n + 3.0));
  }
  fragColor = vec4(base.rgb + light * fade, base.a);
}
