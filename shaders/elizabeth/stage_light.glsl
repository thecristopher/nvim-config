// Elizabeth: the stage. A follow spot pours down from the top of the window and sways slowly, dust
// floats in its beam, the text glows a warm rose and everything outside the light settles darker.

const float SPREAD = 16.0; // glow radius in pixels
const int TAPS = 20;
const float THRESHOLD = 0.4;
const float STRENGTH = 0.45;
const vec3 ROSE = vec3(1.0, 0.72, 0.82);
const float BEAM_LIGHT = 0.05;
const float BEAM_SHADOW = 0.07;
const int DUST = 18;

float luma(vec3 color) {
  return dot(color, vec3(0.2126, 0.7152, 0.0722));
}

float hash(float n) {
  return fract(sin(n) * 43758.5453);
}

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

// 1 inside the cone of the follow spot, widening as it falls from the top
float spot(vec2 uv) {
  float center = 0.5 + 0.06 * sin(iTime * 0.21);
  float width = 0.16 + 0.24 * (1.0 - uv.y);
  return 1.0 - smoothstep(width, width * 1.7, abs(uv.x - center));
}

float dust(vec2 fragCoord) {
  float light = 0.0;
  for (int i = 0; i < DUST; i++) {
    float n = float(i) * 3.7;
    float speed = 0.006 + 0.01 * hash(n + 2.0);
    vec2 uv = vec2(hash(n) + 0.02 * sin(iTime * 0.5 + n), fract(hash(n + 1.0) - iTime * speed));
    float d = length(fragCoord - uv * iResolution.xy);
    float radius = 1.2 + 1.6 * hash(n + 3.0);
    light += (1.0 - smoothstep(0.0, radius, d)) * spot(uv);
  }
  return light * 0.25;
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
  vec2 uv = fragCoord / iResolution.xy;
  vec4 base = texture(iChannel0, uv);
  float lit = spot(uv);
  vec3 color = base.rgb + glow_around(uv) * ROSE * STRENGTH;
  color *= mix(1.0 - BEAM_SHADOW, 1.0 + BEAM_LIGHT, lit);
  color += ROSE * dust(fragCoord);
  fragColor = vec4(color, base.a);
}
