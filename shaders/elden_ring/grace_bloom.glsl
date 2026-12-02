// Elden Ring: bright glyphs bleed a soft golden glow that breathes like a Site of Grace, and the
// corners of the window sink into shadow. Ghostty stacks the cursor trail on top of this pass.

const float SPREAD = 18.0; // glow radius in pixels
const int TAPS = 24;
const float THRESHOLD = 0.35; // luminance where a glyph starts to glow, dim comments barely do
const float STRENGTH = 0.55;
const vec3 GOLD = vec3(1.0, 0.85, 0.55);
const float BREATH_SPEED = 0.9;
const float VIGNETTE = 0.22;

float luma(vec3 color) {
  return dot(color, vec3(0.2126, 0.7152, 0.0722));
}

// golden angle spiral, so a few taps cover the disc evenly
vec3 glow_around(vec2 uv) {
  vec3 glow = vec3(0.0);
  float total = 0.0;
  for (int i = 0; i < TAPS; i++) {
    float step_index = float(i) + 0.5;
    float radius = sqrt(step_index / float(TAPS)) * SPREAD;
    float angle = step_index * 2.39996;
    vec2 offset = vec2(cos(angle), sin(angle)) * radius / iResolution.xy;
    vec3 tap = texture(iChannel0, uv + offset).rgb;
    float weight = 1.0 - radius / (SPREAD * 1.1);
    glow += tap * smoothstep(THRESHOLD, 1.0, luma(tap)) * weight;
    total += weight;
  }
  return glow / total;
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
  vec2 uv = fragCoord / iResolution.xy;
  vec4 base = texture(iChannel0, uv);
  float breath = 0.85 + 0.15 * sin(iTime * BREATH_SPEED);
  vec3 color = base.rgb + glow_around(uv) * GOLD * STRENGTH * breath;
  float shade = 1.0 - VIGNETTE * smoothstep(0.45, 0.85, length(uv - 0.5) * 1.2);
  fragColor = vec4(color * shade, base.a);
}
