-- The opening's lettering: every letter of the name on a grid 100 tall, with its width, the strokes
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
}
