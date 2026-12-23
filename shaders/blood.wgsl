// @shader name("Ink") tags(animated, ink)
// @about("Wet ink on Type O's paper: a pen touching down, a marker's stroke, a resting nib.")
//
// The edge, the halo and the pooling are the same sums as `Sheet.soak` in ink.blood, so this ink
// and the printed words look like one pen. Distances are in points.
struct Params {
  // @hidden default(0)
  kind: u32,
  // @bool default(true)
  dark: u32,
  // @range(0, 2) default(0.2)
  age: f32,
  // @range(0.1, 2) default(0.7)
  life: f32,
  // @vec default(42, 42)
  at: vec2f,
  // @vec default(84, 84)
  size: vec2f,
  // @range(0, 900) default(1)
  power: f32,
  // @range(0, 100) default(1)
  seed: f32,
}

// The paper at p, in points: fiber, mottle and relief, each about -0.6 to 0.6 as in `Grain`.
// This body stands in for the app's own tile, which the window samples instead.
fn paper(p: vec2f) -> vec3f {
  let bent = p + 6.0 * vec2f(gnoise(p * 0.031), gnoise(p * 0.031 + 40.0));
  let along = gnoise(bent * vec2f(0.156, 0.50));
  let across = gnoise(bent * vec2f(0.50, 0.187) + 90.0);
  let strand = select(across, along, abs(along) > abs(across));
  let speck = gnoise(p * 0.82 + 17.0);
  return vec3f(strand * 0.95 + speck * 0.45, fbm(p * 0.086, 3) * 0.8, gnoise(p * 0.35 + 60.0) * 0.9 + strand * 0.22);
}

fn ease_out(x: f32) -> f32 {
  let k = 1.0 - clamp(x, 0.0, 1.0);
  return 1.0 - k * k * k;
}

// Ink whose edge is d away (negative inside). `reach` is how far it has soaked, `left` how much
// has not dried yet, and `rim` how much pigment has been carried out to the edge.
fn ink(d: f32, reach: f32, g: vec3f, left: f32, rim: f32) -> vec4f {
  let x = clamp(0.5 - d / (2.6 * reach), 0.0, 1.0);
  let near = x * x * (3.0 - 2.0 * x);
  // The edge moves out, and fibers pull it further here than there.
  var body = smoothstep(0.05, 0.45, near + g.x * 0.26 + g.y * 0.10);
  body *= min(near * 50.0, 1.0);
  // Water runs ahead of the pigment.
  let far = clamp(0.5 - d / (6.5 * reach), 0.0, 1.0);
  let halo = clamp(far * far * (1.25 + 0.50 * g.x + 0.70 * g.y) * 0.5, 0.0, 1.0);
  let core = smoothstep(0.72, 1.0, near);
  let inland = smoothstep(0.0, 6.0 * reach + 1.5, -d);
  let shore = body * (1.0 - inland) * (1.0 - inland);
  let pool = clamp(0.93 - 0.10 * core - 0.10 * rim * inland + g.y * 0.34, 0.0, 1.0);
  let laid = body * pool + halo * (1.0 - body);

  // It dries where the paper is thin first, and last where the pigment lies.
  let hold = clamp(left * 1.75 - 0.75 * clamp(0.55 - g.y * 0.8 - g.x * 0.35 - shore * 0.3 * rim, 0.0, 1.0), 0.0, 1.0);
  let a = laid * hold * min(left * 5.0, 1.0);

  let pen = select(vec3f(0.769, 0.078, 0.184), vec3f(0.863, 0.122, 0.227), params.dark != 0u);
  let deep = (1.0 - 0.20 * clamp(g.y * 1.6 + 0.2, 0.0, 1.0)) * (1.0 - 0.22 * rim * shore);
  // Still wet, it is a little deeper, with a dull shine on the high fibers.
  let shine = 0.05 * smoothstep(0.05, 0.50, g.z) - 0.07;
  return vec4f(pen * (deep + shine * left * left), a);
}

fn some(i: f32) -> vec3f {
  return hash32(vec2f(i + 11.0, floor(params.seed) * 7.0));
}

// A pen touching down: one blot, and a few specks that land and soak in.
fn tick(p: vec2f, g: vec3f) -> vec4f {
  let q = p - params.at;
  let t = params.age;
  let touch = ease_out(t / 0.12);
  let creep = ease_out(t / 0.55);
  let lop = some(9.0) - 0.5;
  let out = length(q * vec2f(1.0 + 0.16 * lop.x, 1.0 - 0.16 * lop.x) + lop.yz * 2.0);
  var d = out - 9.5 * touch - g.y * 5.0 * (0.4 + 0.6 * creep) - 0.8 * creep;
  var reach = 0.5 + 1.5 * creep;
  var left = 1.0 - smoothstep(0.18, 0.70, t);
  var rim = 0.7;
  let count = 3 + i32(floor(some(8.0).x * 2.99));
  for (var i = 0; i < count; i++) {
    let k = some(f32(i));
    let turn = (f32(i) + 0.15 + 0.7 * k.x) * TAU / f32(count) + lop.x;
    let lands = 0.07 + 0.07 * k.y;
    let fly = ease_out(t / lands);
    let away = vec2f(cos(turn), sin(turn)) * (15.0 + 15.0 * k.y);
    let soak = ease_out((t - lands) / 0.35);
    let r = (0.7 + 1.5 * k.z * k.z) * min(t * 40.0, 1.0) + 0.5 * soak;
    let s = length(q - away * fly) - r - g.y * 1.5 * soak;
    if (s < d) {
      d = s;
      reach = 0.35 + 0.75 * soak;
      rim = 0.1;
      left = 1.0 - smoothstep(lands + 0.10, 0.50 + 0.17 * k.x, t);
    }
  }
  return ink(d, reach, g, left * min(t * 60.0, 1.0), rim);
}

// Seconds the marker takes to reach the end of the words.
const SWEEP: f32 = 0.27;

fn mark_tip() -> f32 {
  return (params.power + 3.5) * ease_out(params.age / SWEEP);
}

// A felt marker. Its ends and sides are torn the way `tear` tears a label.
fn mark(p: vec2f, g: vec3f, corner: vec2f) -> vec4f {
  let q = p - params.at;
  let long = params.power + 3.5;
  let tip = mark_tip();
  let side = paper(vec2f(corner.x + floor(p.x / 2.5) * 2.5, corner.y * 3.0 + params.seed * 7.0));
  let end = paper(vec2f(corner.x + params.seed * 5.0, corner.y + floor(p.y / 1.5) * 1.5));
  let up = (side.y * 1.1 + side.x * 0.8) * 1.5;
  let down = (side.z * 1.1 - side.x * 0.8) * 1.5;
  let torn = (end.y * 1.5 + end.x * 0.7) * 1.8;
  let d = max(max(-11.0 - up - q.y, q.y - 11.0 - down), max(-3.5 - torn - q.x, q.x - tip - torn - 0.10 * q.y));
  // How long ago the tip was here.
  let x = clamp(q.x / long, 0.0, 0.97);
  let since = max(params.age - SWEEP * (1.0 - pow(1.0 - x, 1.0 / 3.0)), 0.0);
  // Wettest just behind the tip, then thin enough to read through, then gone.
  let film = 0.40 + 0.60 * exp(since * -34.0);
  let left = 1.0 - smoothstep(0.03, 0.225, since);
  let c = ink(d, 0.7, g, 1.0, 0.35);
  return vec4f(c.rgb, c.a * film * left * min(params.age * 40.0, 1.0));
}

// A resting pen. The ink creeps out along the fibers and carries its pigment to the rim.
fn blot(p: vec2f, g: vec3f, corner: vec2f) -> vec4f {
  let q = p - params.at;
  let grown = clamp(params.power, 0.0, 1.0);
  let big = 29.0 * grown;
  let l = length(q);
  if (big < 0.05) { return vec4f(0.0); }
  let dry = clamp(params.age - params.life + 1.0, 0.0, 1.0);
  // The same paper, looked at from further away, bends the whole outline.
  let wide = paper((corner + p) * 0.36 + params.seed * 9.0);
  let pull = wide.y * 0.42 + wide.x * 0.16 + g.y * 0.14 + g.x * 0.07;
  let d = l - big * (1.0 + clamp(pull, -0.45, 0.45)) - 1.5 * ease_out(dry * 2.0) * grown;
  let c = ink(d, 0.5 + 1.7 * grown, g, 1.0 - dry, min(grown * 2.0, 1.0));
  // It is deepest under the nib.
  let nib = 0.10 * exp(l * l * -0.012) * (1.0 - dry);
  return vec4f(c.rgb * (1.0 - nib), c.a * min(big, 1.0));
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let u = params.age / max(params.life, 1e-3);
  if (u < 0.0 || u >= 1.0) { return vec4f(0.0); }
  // Points from the top left of the area. `frame.pointer` is where that corner lies on the paper.
  let p = px / max(frame.dpr, 0.1);
  // Leave the empty paper alone before reading it.
  let q = p - params.at;
  if (params.kind == 1u) {
    if (abs(q.y) > 16.0 || q.x > mark_tip() + 8.0) { return vec4f(0.0); }
  } else if (dot(q, q) > select(54.0 * 54.0, 41.0 * 41.0, params.kind == 0u)) {
    return vec4f(0.0);
  }
  let g = paper(frame.pointer + p);
  if (params.kind == 0u) { return tick(p, g); }
  if (params.kind == 1u) { return mark(p, g, frame.pointer); }
  if (params.kind == 2u) { return blot(p, g, frame.pointer); }
  return vec4f(0.0);
}
