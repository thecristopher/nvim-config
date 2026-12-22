// Ada: a jump of the cursor fires her grappling hook, the line sags for a moment and snaps taut to
// where the cursor lands, a glint racing along it, then the line reels in and is gone.

const float DURATION = 0.45; // seconds the line lasts
const float MIN_JUMP = 1.5; // in cursor heights
const float REACH = 2.0; // cells the line sags below the path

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
  // the sag pulls the line down in the middle and straightens as it goes taut
  float sag = size * 1.2 * sin(3.14159 * hit.y) * (1.0 - smoothstep(0.0, 0.35, progress));
  vec2 on_line = mix(from, to, hit.y) - vec2(0.0, sag);
  float d = length(fragCoord - on_line);
  float reeled = smoothstep(progress - 0.1, progress + 0.15, hit.y);
  float line = (exp(-d / (size * 0.035)) + exp(-d / (size * 0.2)) * 0.25) * reeled;
  // the glint runs ahead of the line until the hook bites
  vec2 glint_at = mix(from, to, smoothstep(0.0, 0.35, progress));
  float glint = exp(-length(fragCoord - glint_at) / (size * 0.18));
  vec3 light = tint * line * 0.9 + vec3(1.0) * glint * 0.8;
  fragColor = vec4(base.rgb + light * fade, base.a);
}
