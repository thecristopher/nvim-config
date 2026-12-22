-- The opening's lettering: every letter it can carve on a grid 100 tall, with its width, the strokes
-- that carve it as an SVG path and its diamond if it has one.
return {
  Y = { width = 68, strokes = "M2,4 H18 M50,4 H66 M9,4 L34,48 L59,4 M34,46 V96 M24,97 H44" },
  G = {
    width = 68,
    strokes = "M62,24 L37,4 L8,28 V72 L37,96 L62,78 V56 H46",
    diamond = { 35, 50 },
  },
  D = { width = 70, strokes = "M0,4 H42 L66,30 V70 L42,96 H0 M12,4 V96" },
  R = {
    width = 72,
    strokes = "M0,4 H46 L62,18 V34 L46,48 H12 M12,4 V96 M2,97 H22 M34,48 L66,92 Q84,112 116,108",
  },
  A = {
    width = 76,
    strokes = "M10,96 L38,4 L66,96 M2,97 H18 M58,97 H74",
    diamond = { 38, 64 },
  },
  S = { width = 60, strokes = "M54,22 L32,4 L9,22 L14,42 L48,58 L53,78 L30,96 L5,78" },
  I = { width = 26, strokes = "M13,4 V96 M2,4 H24 M2,97 H24" },
  L = { width = 58, strokes = "M12,4 V96 M2,4 H22 M2,96 H52 L56,80" },
  N = { width = 72, strokes = "M12,96 V4 L60,96 V4 M2,4 H12 M2,97 H22 M50,4 H70" },
  T = { width = 66, strokes = "M2,18 V4 H64 V18 M33,4 V96 M23,97 H43" },
  E = { width = 58, strokes = "M12,4 V96 M2,4 H52 V18 M2,96 H54 V80 M12,48 H40" },
  M = { width = 84, strokes = "M12,96 V4 L42,62 L72,4 V96 M2,97 H22 M62,97 H82" },
  V = { width = 70, strokes = "M10,4 L35,96 L60,4 M2,4 H18 M52,4 H68" },
  H = {
    width = 72,
    strokes = "M12,4 V96 M60,4 V96 M12,48 H60 M2,4 H22 M50,4 H70 M2,97 H22 M50,97 H70",
  },
  W = { width = 96, strokes = "M8,4 L28,96 L48,30 L68,96 L88,4 M0,4 H16 M80,4 H96" },
  F = { width = 56, strokes = "M12,4 V96 M2,4 H52 V18 M12,48 H40 M2,97 H22" },
  B = {
    width = 66,
    strokes = "M0,4 H42 L58,16 V36 L44,48 H12 M44,48 L62,62 V82 L46,96 H0 M12,4 V96",
  },
  O = { width = 68, strokes = "M34,4 L62,28 V72 L34,96 L6,72 V28 L34,4", diamond = { 34, 50 } },
}
