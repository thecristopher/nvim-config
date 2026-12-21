// Shadowheart: a jump of the cursor leaves a trail of Shar's dark, and where it lands a dark moon
// opens for a breath, black at the heart and ringed by a thin silver light.

const float DURATION = 0.31; // seconds the moon lasts
const float MIN_JUMP = 3.0; // in cursor heights
const float REACH = 2.0; // cells the moon reaches around the cursor
const vec3 SILVER = vec3(0.82, 0.84, 0.98);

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
  vec2 hit = segment(fragCoord, from, to);
  float shadow = exp(-hit.x / (size * 0.25)) * smoothstep(progress - 0.2, progress + 0.3, hit.y);
  // the moon swells as it opens and shrinks back as it fades
  float radius = size * (0.4 + 0.9 * sin(3.14159 * min(progress * 1.4, 1.0)));
  float d = length(fragCoord - to);
  float disc = 1.0 - smoothstep(radius * 0.85, radius, d);
  float ring = exp(-abs(d - radius) / (size * 0.05));
  float corona = exp(-max(d - radius, 0.0) / (size * 0.35)) * step(radius, d) * 0.35;
  vec3 silver = mix(tint, SILVER, 0.6);
  vec3 shaded = base.rgb * (1.0 - (disc * 0.92 + shadow * 0.5) * fade);
  vec3 light = silver * (ring + corona) + silver * shadow * 0.12;
  fragColor = vec4(shaded + light * fade, base.a);
}
