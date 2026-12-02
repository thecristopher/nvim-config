// Maliketh: a jump of the cursor sets its path alight with black flame, tongues of darkness that
// eat the light around them and rise, ringed by a thin glowing edge in the cursor's color.

const float DURATION = 0.6; // seconds the flame burns
const float MIN_JUMP = 1.5; // in cursor heights
const float REACH = 4.5; // cells the flames climb above the path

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
  // sampling the path from lower down makes the flame reach upward, noise gives it its tongues
  float flicker = noise(vec2(fragCoord.x / size * 1.4, fragCoord.y / size * 0.9 - iTime * 7.0));
  float climb = size * (0.4 + 1.8 * flicker) * fade;
  vec2 hit = segment(fragCoord - vec2(0.0, climb), from, to);
  float alive = smoothstep(progress - 0.2, progress + 0.3, hit.y);
  float d = hit.x / size;
  float dark = (1.0 - smoothstep(0.15, 0.7, d)) * alive;
  float rim = (smoothstep(0.45, 0.65, d) - smoothstep(0.65, 1.0, d)) * alive;
  vec3 shaded = base.rgb * (1.0 - dark * 0.9 * fade);
  fragColor = vec4(shaded + tint * rim * fade * 0.9, base.a);
}
