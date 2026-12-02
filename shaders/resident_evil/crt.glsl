// Resident Evil: the security monitor look. Scanlines, color fringing toward the edges, a hum bar
// rolling down, grain that never sits still and a dark vignette, kept light enough to read code.

const float SCANLINE_DEPTH = 0.07;
const float SCANLINE_PERIOD = 3.0; // pixels
const float FRINGE = 1.2; // pixels of red and blue split at the edges
const float GRAIN = 0.035;
const float FLICKER = 0.012;
const float HUM = 0.03;
const float HUM_SPEED = 0.07; // screens per second
const float VIGNETTE = 0.38;

float hash(vec2 p) {
  return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

vec3 fringed(vec2 uv, vec3 color) {
  vec2 from_center = uv - 0.5;
  vec2 split = from_center * length(from_center) * 2.0 * FRINGE / iResolution.xy;
  float red = texture(iChannel0, uv + split).r;
  float blue = texture(iChannel0, uv - split).b;
  return vec3(red, color.g, blue);
}

float hum_bar(vec2 uv) {
  float band = fract(uv.y + iTime * HUM_SPEED);
  return 1.0 + HUM * exp(-pow((band - 0.5) * 12.0, 2.0));
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
  vec2 uv = fragCoord / iResolution.xy;
  vec4 base = texture(iChannel0, uv);
  vec3 color = fringed(uv, base.rgb);
  float scan = 1.0 - SCANLINE_DEPTH * (0.5 + 0.5 * sin(fragCoord.y * 6.2831853 / SCANLINE_PERIOD));
  float grain = (hash(floor(fragCoord) + fract(iTime) * 97.0) - 0.5) * GRAIN;
  float flicker = 1.0 + FLICKER * sin(iTime * 7.0) * sin(iTime * 23.0);
  float shade = 1.0 - VIGNETTE * smoothstep(0.35, 0.9, length(uv - 0.5) * 1.3);
  color = (color * scan * hum_bar(uv) + grain) * flicker * shade;
  fragColor = vec4(color, base.a);
}
