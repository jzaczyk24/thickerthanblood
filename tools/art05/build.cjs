const fs = require("fs"),
  { createCanvas, loadImage } = require("@napi-rs/canvas");
const U = "assets/ui/field/",
  D = "docs/art05/",
  S = "tools/art05/source/",
  M = {
    base: "1d57513",
    files: {},
    rooms: {},
    actors: {},
    portraits: [],
    ui: {},
  };
function save(c, f) {
  fs.mkdirSync(f.slice(0, f.lastIndexOf("/")), { recursive: true });
  fs.writeFileSync(f + ".png", c.canvas.toBuffer("image/png"));
  M.files[f + ".png"] = [c.canvas.width, c.canvas.height];
}
function C(w, h) {
  let g = createCanvas(w, h).getContext("2d");
  g.imageSmoothingEnabled = false;
  return g;
}
function R(g, x, y, w, h, c) {
  g.fillStyle = c;
  g.fillRect(Math.round(x), Math.round(y), Math.round(w), Math.round(h));
}
function put(g, a, ...p) {
  g.drawImage(a.canvas || a, ...p);
}
function proof(g, f) {
  save(g, D + f);
  let b = C(g.canvas.width * 3, g.canvas.height * 3);
  put(b, g, 0, 0, b.canvas.width, b.canvas.height);
  save(b, D + f + "@3x");
}
const ink = "#100e26",
  white = "#fff6dd",
  gold = "#ffd379",
  cyan = "#78e9ff",
  red = "#ff907a",
  mute = "#97a6ce";
function T(g, t, x, y, s = 14, c = white, a = "left", max = 500) {
  g.font = "bold " + s + "px Menlo";
  g.textAlign = a;
  g.textBaseline = "middle";
  g.fillStyle = ink;
  g.fillText(t, x + 1, y + 2, max);
  g.fillStyle = c;
  g.fillText(t, x, y, max);
}
function panel(g, x, y, w, h, k = 0) {
  let p = g.createLinearGradient(0, y, 0, y + h);
  p.addColorStop(0, k ? "#263f9d" : "#213b98");
  p.addColorStop(0.48, "#152677");
  p.addColorStop(1, "#0c1146");
  for (let [i, c] of [
    ink,
    "#7989bc",
    "#fff7e6",
    "#8394c3",
    "#070e39",
    p,
  ].entries()) {
    R(g, x + i + 2, y + i, w - 2 * i - 4, h - 2 * i, c);
    R(g, x + i, y + i + 2, w - 2 * i, h - 2 * i - 4, c);
  }
  R(g, x + 4, y + 3, w - 8, 1, "#cde4ff");
  R(g, x + 4, y + h - 3, w - 8, 1, "#7585ac");
}
const colors = {
  hp: "#61d6b5",
  sp: "#70b9ff",
  xp: gold,
  critical: red,
  previous: "#92a0df",
};
function bar(g, x, y, w, v, k) {
  R(g, x, y, w, 8, "#7e90b9");
  R(g, x, y, w, 7, "#050a29");
  R(g, x + 2, y + 2, w - 4, 4, "#2d3760");
  let b = Math.round((w - 4) * v);
  R(g, x + 2, y + 2, b, 4, colors[k]);
  R(g, x + 2, y + 2, b, 1, "#ffffff99");
}
const hand = [
  "   oooooooooo",
  "  oiiiiiiiiio",
  "ooooiioooooo ",
  "oboiiiiiio   ",
  "oboiiiioo    ",
  "oboiiiiio    ",
  "oooossoo     ",
  "    oo       ",
];
function cursor(g, x, y) {
  hand.forEach((r, j) =>
    [...r].forEach((q, i) => {
      if (q != " ")
        R(
          g,
          x + i * 2,
          y + j * 2,
          2,
          2,
          { o: ink, b: gold, i: white, s: "#d4aa94" }[q],
        );
    }),
  );
}
function asset(n, w, h, fn) {
  let g = C(w, h);
  fn(g);
  save(g, U + n);
  return g;
}
function ui() {
  for (let [i, n] of ["party", "raised", "plaque"].entries())
    asset(n, 32, 64, (g) => panel(g, 0, 0, 32, 64, i));
  asset("cursor", 26, 16, (g) => cursor(g, 0, 0));
  asset("track", 16, 8, (g) => bar(g, 0, 0, 16, 0, "hp"));
  for (let k in colors)
    asset(k, 8, 4, (g) => {
      R(g, 0, 0, 8, 4, colors[k]);
      R(g, 0, 0, 8, 1, "#ffffff99");
    });
  for (let [k, v] of Object.entries({
    focus: "#ffcf712c",
    disabled: "#080f3c88",
  }))
    asset(k, 32, 20, (g) => {
      R(g, 0, 0, 32, 20, v);
      if (k == "focus") R(g, 0, 0, 2, 20, gold);
    });
  for (let [k, p] of Object.entries({
    low: ["00100", "01110", "01110", "11111", "11011"],
    down: ["10001", "01010", "00100", "01010", "10001"],
    up: ["00100", "01110", "11111", "00100", "00100"],
  }))
    asset(k, 10, 10, (g) =>
      p.forEach((r, j) =>
        [...r].forEach((a, i) => {
          if (+a) R(g, 2 * i, 2 * j, 2, 2, k == "up" ? gold : red);
        }),
      ),
    );
  let d = C(640, 84);
  panel(d, 0, 0, 640, 84);
  [
    "Menu   Start   ☰   Esc",
    "Map   Y   △   M",
    "OK   A   ×",
    "Back   B   ○",
  ].forEach((s, i) => T(d, s, 18 + (i % 2) * 320, 22 + 40 * (i >> 1), 16));
  proof(d, "devices");
  M.ui = {
    slice: 6,
    trackSlice: [2, 2, 2, 2],
    cursorTip: [25, 3],
    party: [8, 24, 470, 304],
    commands: [470, 12, 162, 228],
    ledger: [470, 246, 162, 66],
    place: [310, 316, 322, 38],
    rows: [1, 2, 3, 4].map((n) =>
      [...Array(n)].map((_, i) => [
        21,
        Math.floor(170 + (i - (n - 1) / 2) * [0, 0, 135, 94, 71][n]),
        [0, 128, 112, 80, 64][n],
      ]),
    ),
  };
}
let faces = [],
  bros = [],
  bg;
function base() {
  let g = C(640, 360);
  put(g, bg, 0, 0, 640, 360);
  R(g, 0, 0, 640, 360, "#020516dd");
  panel(g, 8, 24, 470, 304);
  return g;
}
function side(g, sel, disabled) {
  panel(g, 470, 12, 162, 228, 1);
  [
    "Items",
    "Equipment",
    "Status",
    "Key Items",
    "Side stories",
    "Challenges",
    "Relationships",
    "Save",
    "Pause",
  ].forEach((s, i) => {
    let y = 33 + i * 23;
    if (i == sel) {
      R(g, 481, y - 10, 142, 21, "#ffce6726");
      cursor(g, 475, y - 6);
    }
    T(
      g,
      s,
      504,
      y,
      15,
      disabled && i == 7 ? mute : i == sel ? gold : white,
      "left",
      116,
    );
  });
  panel(g, 470, 246, 162, 66);
  T(g, "Time", 485, 266, 14, cyan);
  T(g, "Cash", 485, 290, 14, cyan);
  T(g, "04:44:37", 617, 266, 15, white, "right");
  T(g, "$1,287.50", 617, 290, 15, white, "right");
  panel(g, 310, 316, 322, 38);
  T(g, "Whitestone · 150th St", 614, 335, 17, white, "right");
}
const names = ["Sergio", "Alex", "Tina", "Darius"],
  hp = [114, 106, 17, 116],
  mx = [136, 131, 120, 125],
  sp = [34, 38, 49, 23],
  lv = [9, 9, 8, 8],
  xp = [475, 186, 510, 142];
function row(g, n, i, win) {
  let [x, y, z] = M.ui.rows[n - 1][i],
    a = x + z + 13,
    b = 306,
    low = i == 2,
    up = xp[i] + 160 >= 600;
  if (i) R(g, 23, y - [0, 0, 67, 47, 35][n], 432, 1, "#788fd377");
  R(g, x, y - z / 2, z, z, "#090e42");
  put(g, faces[i][+(z == 64)], x, y - z / 2, z, z);
  T(
    g,
    names[i],
    a,
    y - 21,
    16,
    white,
    "left",
    b - a - 10,
  );
  if (win) {
    T(g, "LV " + lv[i] + " → " + (lv[i] + +up), a, y + 1, 15, cyan);
    T(
      g,
      up ? "HP+6  SP+2  ATK+1" : "XP +160",
      a,
      y + 21,
      13,
      up ? gold : white,
    );
    T(g, up ? "↑ LEVEL UP" : "Next LV", b, y - 21, 14, up ? gold : cyan);
    for (let j = 0; j < 2; j++) {
      let v = (xp[i] + j * 160) % 600;
      T(g, j ? "After" : "Before", b, y + j * 19, 12);
      T(g, v, b + 80, y + j * 19, 12, white, "right");
      bar(g, b + 85, y - 4 + j * 19, 63, v / 600, j ? "xp" : "previous");
    }
    return;
  }
  T(g, "LV", b, y - 21, 14, cyan);
  T(g, lv[i], b + 43, y - 21);
  if (low) T(g, "▲ LOW HP", 454, y - 21, 13, red, "right");
  for (let j = 0; j < 2; j++) {
    let yy = y + 1 + j * 21,
      v = j ? sp[i] : hp[i],
      m = j ? 54 : mx[i];
    T(g, j ? "SP" : "HP", a, yy, 14, cyan);
    T(g, v + "/" + m, a + 100, yy, 14, !j && low ? red : white, "right");
    bar(
      g,
      a + 107,
      yy - 4,
      b - a - 119,
      v / m,
      j ? "sp" : low ? "critical" : "hp",
    );
  }
  T(g, "Next LV", b, y + 1, 13, cyan);
  T(g, 600 - xp[i] + " XP", 454, y + 1, 13, white, "right");
  bar(g, b, y + 17, 148, xp[i] / 600, "xp");
}
function menus() {
  ui();
  for (let n of [2, 4, 1, 3])
    for (let win of [false, true]) {
      if (win && n % 2) continue;
      let g = base();
      for (let i = 0; i < n; i++) row(g, n, i, win);
      if (win) {
        T(g, "VICTORY    +160 XP EACH", 17, 12, 14, gold);
        panel(g, 470, 12, 162, 316, 1);
        [
          "Rewards",
          "$42.50",
          "Drops",
          "Candy Bar ×2",
          "Skills",
          "Sergio",
          "One-Two",
        ].forEach((s, i) =>
          T(
            g,
            s,
            485,
            [35, 62, 110, 137, 186, 214, 238][i],
            15,
            [0, 2, 4].includes(i) ? cyan : i == 6 ? gold : white,
          ),
        );
        panel(g, 310, 316, 322, 38);
        T(g, "Confirm   ›   Continue", 610, 335, 16, white, "right");
      } else {
        side(g, 0, n == 4);
        if (n == 2) T(g, "Start   Menu      Y / △   Map", 16, 12, 14);
      }
      proof(g, (win ? "victory" : "party") + n);
    }
  for (let eq of [0, 1]) {
    let g = base();
    side(g, eq ? 1 : 2);
    put(g, faces[0][0], 24, 44, 112, 112);
    T(g, "Sergio", 156, 62, 21);
    T(g, "LV  9", 156, 91, 16, cyan);
    T(g, "HP   114/136", 156, 117);
    T(g, "SP    34/54", 156, 140);
    T(g, "Next LV", 315, 90, 15, cyan);
    bar(g, 315, 111, 133, 475 / 600, "xp");
    T(g, "125 XP", 448, 139, 14, white, "right");
    let labels = eq
        ? [
            "Headgear",
            "Top",
            "Bottom",
            "Footwear",
            "Accessory 1",
            "Accessory 2",
            "Weapon",
            "Holster",
          ]
        : ["Attack", "Defense", "Speed", "Technique", "Luck", "Condition"],
      vals = eq
        ? [
            "Black Fitted",
            "Heavyweight Hoodie",
            "Baggy Denim",
            "Basketball Sneakers",
            "Lucky Chain",
            "Empty",
            "Bare hands",
            "Empty",
          ]
        : ["24", "18", "16", "14", "12", "Healthy"];
    labels.forEach((s, i) => {
      let x = 26 + (i % 2) * 218,
        y = 180 + (i >> 1) * 38;
      T(g, s, x, y, 13, cyan);
      T(g, vals[i], x, y + 16, 14, i == 0 && eq ? gold : white);
    });
    proof(g, eq ? "equipment" : "status");
  }
}
async function main() {
  bg = await loadImage("assets/combat/backgrounds/whitestone_150th.png");
  for (let id of ["player", "alex", "tina", "darius"]) {
    let path = fs
      .readFileSync("data/characters/" + id + ".tres", "utf8")
      .match(/assets\/portraits\/[^"]+/)[0];
    M.portraits.push(path);
    faces.push(
      await Promise.all(
        [path.replace("/64/", "/128/"), path].map((p) => loadImage(p)),
      ),
    );
  }
  for (let id of ["sergio", "alex"])
    bros.push(
      await loadImage("assets/characters/" + id + "/" + id + "_sheet.png"),
    );
  menus();
  await extras();
  fs.writeFileSync(D + "manifest.json", JSON.stringify(M, null, 2));
}
setImmediate(main);
async function extras() {
  await signs();
  await cast();
  await shops();
  await calls();
}
function crop(g, x, y, w, h) {
  let a = C(w, h);
  put(a, g, x, y, w, h, 0, 0, w, h);
  return a;
}
function bounds(g) {
  let { width: w, height: h } = g.canvas,
    d = g.getImageData(0, 0, w, h).data,
    l = w,
    t = h,
    r = 0,
    b = 0;
  for (let y = 0; y < h; y++)
    for (let x = 0; x < w; x++)
      if (d[4 * (x + y * w) + 3] > 127) {
        l = Math.min(l, x);
        t = Math.min(t, y);
        r = Math.max(r, x);
        b = Math.max(b, y);
      }
  return [l, t, r - l + 1, b - t + 1];
}
async function atlas(file, n, rows = n) {
  let a = await loadImage(S + file + ".png"),
    g = C(a.width, a.height);
  put(g, a, 0, 0);
  let im = g.getImageData(0, 0, a.width, a.height),
    d = im.data;
  for (let i = 0; i < d.length; i += 4) {
    let m = Math.max(d[i], d[i + 2]);
    if (d[i + 1] > m * 1.15 + 14) d[i + 3] = 0;
    else if (d[i + 1] > m) d[i + 1] = m;
  }
  g.putImageData(im, 0, 0);
  return Array.from({ length: n * rows }, (_, i) => {
    let x = Math.round(((i % n) * a.width) / n),
      y = Math.round((Math.floor(i / n) * a.height) / rows),
      cell = crop(
        g,
        x,
        y,
        Math.floor(a.width / n),
        Math.floor(a.height / rows),
      );
    return crop(cell, ...bounds(cell));
  });
}
function fit(g, a, x, y, w, h) {
  let k = Math.min(w / a.canvas.width, h / a.canvas.height),
    u = Math.round(a.canvas.width * k),
    v = Math.round(a.canvas.height * k);
  put(g, a, Math.round(x - u / 2), y - v, u, v);
}
const letters = {
  J: [31, 2, 2, 2, 2, 18, 12],
  I: [7, 2, 2, 2, 2, 2, 7],
  M: [17, 27, 21, 21, 17, 17, 17],
  Y: [17, 17, 10, 4, 4, 4, 4],
  "'": [3, 3, 2, 0, 0, 0, 0],
  S: [15, 16, 16, 14, 1, 1, 30],
  P: [30, 17, 17, 30, 16, 16, 16],
  Z: [31, 1, 2, 4, 8, 16, 31],
  A: [14, 17, 17, 31, 17, 17, 17],
};
function logo(g, s, x, y, w, h, sl = 0) {
  let cols = [];
  for (let q of s) {
    let b = q == "I" ? 3 : q == "'" ? 2 : q == " " ? 3 : 5;
    for (let i = b - 1; i >= 0; i--)
      cols.push((letters[q] || []).map((a) => (a >> i) & 1));
    cols.push([]);
  }
  for (let i = 0; i < w; i++)
    for (let j = 0; j < h; j++)
      if (cols[Math.floor((i * cols.length) / w)][Math.floor((j * 7) / h)])
        R(g, x + i, y + j + sl * i, 1, 1, "#fff3c5");
}
async function signs() {
  let p = C(640, 352),
    dir = "assets/environment/whitestone/shops/";
  for (let [i, s] of ["", "_corner", "_east"].entries()) {
    let a = await loadImage(S + "freddys" + s + ".png"),
      g = C(a.width, a.height),
      l = C(a.width, a.height);
    put(g, a, 0, 0);
    let [x, y, w] = [
      [74, 112, 110],
      [44, 240, 67],
      [9, 240, 65],
    ][i];
    function wipe(x, y, w, sl) {
      for (let j = 0; j < 19; j++)
        for (let u = 0; u < w; u++)
          R(
            g,
            x + u,
            y + j + sl * u,
            1,
            1,
            "rgb(" + (169 + j * 3 + Math.floor(4 * Math.sin(u / 3))) + ",8,6)",
          );
    }
    wipe(x, y, w, 0);
    logo(l, "JIMMY'S", x + 3, y + 3, w - 6, 13);
    if (i == 2) {
      wipe(96, 224, 82, -1);
      logo(l, "JIMMY'S PIZZA", 98, 226, 79, 14, -1);
    }
    let f = dir + "jimmys" + s;
    save(g, f + "_blank");
    save(l, f + "_letters");
    put(g, l, 0, 0);
    save(g, dir + "freddys" + s);
    put(p, g, [0, 256, 448][i], 352 - a.height);
  }
  let a = await loadImage(S + "awning.png"),
    g = C(a.width, a.height),
    l = C(a.width, a.height),
    base = "assets/environment/whitestone/modules/red_awning";
  put(g, a, 0, 0);
  for (let j = 0; j < 18; j++)
    R(g, 55, 2 + j, 84, 1, "rgb(" + (169 + j * 3) + ",8,6)");
  logo(l, "JIMMY'S", 57, 4, 80, 13);
  save(g, base + "_blank");
  save(l, base + "_letters");
  put(g, l, 0, 0);
  save(g, base);
  put(p, g, 25, 56);
  proof(p, "jimmys");
}
async function cast() {
  await residents();
}
async function shops() {
  await rooms();
  await street();
  resources();
}
async function calls() {
  await animate();
}
const ids =
    "mrs_russo slice_man driveway_man_1 driveway_man_2 driveway_old_man bodega_clerk clothing_clerk pizza_counter_guy deli_counter_guy barber mechanic sanitation_crew communion_kid communion_mother porch_neighbor lost_driver q14_woman summit_guy_1 summit_guy_2 summit_guy_3 electronics_clerk deli_regular_1 deli_regular_2 neighbor_a neighbor_b".split(
      " ",
    ),
  dirs = "e se s sw w nw n ne".split(" "),
  npc = [],
  por = [],
  start = [
    2, 4, 4, 0, 3, 2, 2, 2, 2, 2, 2, 6, 2, 2, 2, 6, 2, 2, 2, 2, 2, 0, 4, 0, 4,
  ];
function actor(g, i, x, y, d = start[i]) {
  put(g, npc[i], 0, d * 64, 48, 64, x - 30, y - 80, 60, 80);
}
function brother(g, i, x, y, d = 2) {
  put(g, bros[i], 0, d * 64, 48, 64, x - 30, y - 80, 60, 80);
}
function frames(id, m) {
  let subs = "",
    anims = [],
    i = 0;
  for (let [key, coords] of Object.entries(m)) {
    let f = coords.map(([x, y]) => {
      i++;
      subs +=
        '\n[sub_resource type="AtlasTexture" id="a' +
        i +
        '"]\natlas = ExtResource("1")\nregion = Rect2(' +
        [x * 48, y * 64, 48, 64].join(", ") +
        ")\n";
      return '{"duration":1.0,"texture":SubResource("a' + i + '")}';
    });
    anims.push(
      '{"frames":[' + f + '],"loop":true,"name":&"' + key + '","speed":8.0}',
    );
  }
  fs.writeFileSync(
    "assets/characters/townsfolk/" + id + "_frames.tres",
    '[gd_resource type="SpriteFrames" format=3]\n\n[ext_resource type="Texture2D" path="res://assets/characters/townsfolk/' +
      id +
      '_sheet.png" id="1"]\n' +
      subs +
      "\n[resource]\nanimations = [" +
      anims.join(",\n") +
      "]\n",
  );
}
async function residents() {
  let f = await atlas("faces", 5),
    e = await atlas("moods", 3),
    a = await atlas("locals", 5),
    b = await atlas("poses", 4),
    walk = await atlas("walk", 4, 5);
  function portrait(img, id, mood = "neutral") {
    let g = C(128, 128);
    fit(g, img, 64, 128, 124, 124);
    save(
      g,
      "assets/portraits/" +
        (id == "kid_1990" ? "prologue/128/" : "npc/") +
        id +
        "_" +
        mood,
    );
    return g;
  }
  for (let i = 0; i < 21; i++) por.push(portrait(f[i], ids[i]));
  portrait(f[21], "kid_1990");
  portrait(f[22], "bodega_cat");
  portrait(f[23], "bodega_cat", "annoyed");
  let expressions = [
      "worried",
      "delighted",
      "angry",
      "angry",
      "laugh",
      "worried",
      "worried",
    ],
    moods = C(896, 128);
  expressions.forEach((v, j) =>
    put(moods, portrait(e[j], ids[[0, 0, 2, 3, 4, 12, 13][j]], v), 128 * j, 0),
  );
  save(moods, D + "reactions");
  let all = C(960, 650);
  R(all, 0, 0, 960, 650, "#30283e");
  for (let [i, id] of ids.entries()) {
    let g = C(240, i == 4 ? 576 : 512),
      m = {},
      h = i == 12 ? 48 : i >= 17 && i <= 19 ? 48 : i == 0 || i == 16 ? 57 : 61;
    function pose(d, img, flip = false, k = 0, name = "") {
      let t = C(48, 64);
      if (flip) {
        t.translate(48, 0);
        t.scale(-1, 1);
      }
      if (i >= 17 && i <= 19) put(t, img, 9, 16, 30, 48);
      else fit(t, img, 24, 64, 44, h);
      put(g, t, k * 48, d * 64);
      m[name || "idle_" + dirs[d]] = [[k, d]];
      return t;
    }
    if (i != 4) pose(start[i], i == 21 ? b[7] : a[i]);
    if (i == 10) pose(2, b[13], false, 1, "pose_work");
    if (i == 0) {
      pose(1, b[5]);
      pose(3, b[5], true);
    }
    if (i == 1) {
      pose(2, b[8]);
      pose(6, b[9]);
      pose(6, b[10], false, 1, "pose_point");
    }
    if (i == 2 || i == 3) {
      pose(2, b[i + 9]);
      let angry = pose(2, b[i + 9], false, 1, "pose_angry");
      for (let z of [-1, 1])
        for (let j = 0; j < 5; j++)
          R(g, 72 + z * (2 + j), 128 + 15 - (j >> 1), 2, 2, ink);
      R(g, 69, 150, 7, i == 2 ? 4 : 2, ink);
      R(g, 70, 150, 5, 1, white);
    }
    if (i == 16) pose(0, b[6]);
    if (i == 11 || i == 15) pose(2, b[i == 11 ? 14 : 15]);
    if (i == 4) {
      for (let d = 0; d < 8; d++) {
        let t = pose(
          d,
          [b[0], b[1], a[4], b[1], b[0], b[2], b[3], b[2]][d],
          [3, 4, 5].includes(d),
        );
        m["walk_" + dirs[d]] = [];
        for (let k = 1; k < 5; k++) {
          let v = C(48, 64),
            idx = [0, 1, 2, 1, 0, 3, 4, 3][d] * 4 + k - 1;
          if ([3, 4, 5].includes(d)) {
            v.translate(48, 0);
            v.scale(-1, 1);
          }
          fit(v, walk[idx], 24, 64, 44, k % 2 ? 60 : 61);
          put(g, v, k * 48, d * 64);
          m["walk_" + dirs[d]].push([k, d]);
        }
      }
      pose(8, b[4], false, 0, "pose_laugh");
    }
    npc.push(g);
    M.actors[id] = { start: dirs[start[i]], pivot: [24, 64], frames: m };
    save(g, "assets/characters/townsfolk/" + id + "_sheet");
    frames(id, m);
    let x = (i % 5) * 192,
      y = Math.floor(i / 5) * 130;
    if (por[i]) put(all, por[i], x + 6, y + 3, 94, 94);
    actor(all, i, x + 144, y + 97);
    T(all, id, x + 8, y + 113, 13);
  }
  proof(all, "locals");
  let contact = C(640, 360);
  put(contact, bg, 0, 0, 640, 360);
  R(contact, 0, 0, 640, 360, "#12092355");
  for (let i = 0; i < 6; i++) {
    let x = (i % 3) * 208 + 10,
      y = ((i / 3) | 0) * 120 + 6;
    panel(contact, x, y, 200, 113);
    put(contact, por[i], x + 5, y + 4, 84, 84);
    actor(contact, i, x + 143, y + 86);
    T(contact, ids[i], x + 10, y + 98, 13);
  }
  brother(contact, 0, 260, 350);
  brother(contact, 1, 315, 350);
  actor(contact, 0, 172, 348);
  actor(contact, 1, 412, 351);
  actor(contact, 5, 554, 327);
  counter(contact, 554, 354, 130);
  proof(contact, "pinche-gato");
}
// `lift` raises the ledge without touching its top: 12 gives the 47 px service
// ledge of the Playtest 06 scale standard (docs/production/scale.md).
function counter(g, x, y, w, lift = 0) {
  x -= w / 2;
  R(g, x, y - 47 - lift, w, 47 + lift, "#251825");
  R(g, x + 2, y - 43 - lift, w - 4, 39 + lift, "#82412f");
  for (let i = 4; i < w - 8; i += 10) {
    R(g, x + i, y - 31 - lift, 2, 26 + lift, "#ac6340");
    R(g, x + i + 3, y - 29 - lift, 1, 21 + lift, "#5b3733");
  }
  y -= lift;
  R(g, x + 1, y - 46, w - 2, 12, "#cc9566");
  R(g, x + 1, y - 35, w - 2, 2, "#ffda96");
  R(g, x + 2, y - 32, w - 4, 3, "#472838");
  for (let i = 6; i < w - 10; i += 17)
    R(g, x + i, y - 42 + (i % 6), 6, 1, "#aa714c");
}
// The bentwood chair (props cell 14), 29 x 46: seat 20 px up, back 46. From
// behind there is only the seat's rear edge between the back and the legs.
function chair(g, x, y, behind) {
  let c = props[14],
    w = c.canvas.width,
    at = (a, b, top, h) => put(g, c, 0, a, w, b - a, x - 15, y - top, 29, h);
  if (behind) {
    at(126, 172, 27, 9);
    at(172, 270, 20, 20);
    at(0, 126, 46, 23);
  } else {
    at(0, 164, 46, 26);
    at(164, 270, 20, 20);
  }
}
let kit, props, cat;
const roomDir = "assets/environment/whitestone/interiors/";
function stock(g, i, x, y, w, h) {
  put(g, props[i], x - w / 2, y - h, w, h);
}
async function rooms() {
  props = await atlas("props", 4);
  kit = await atlas("kit", 4);
  let pets = C(256, 24),
    test = C(320, 120);
  M.pippo = {
    cell: [32, 24],
    pivot: [16, 24],
    states: [
      "crouch",
      "hiss",
      "approach1",
      "approach2",
      "idle",
      "tail",
      "purr",
      "pet",
    ],
    ms: [500, 280, 125, 125, 500, 300, 600, 500],
  };
  for (let i = 0; i < 8; i++)
    fit(pets, kit[i], 16 + i * 32, 24, 26, i < 4 ? 18 : i == 7 ? 23 : 20);
  save(pets, "assets/characters/townsfolk/pippo");
  cat = pets;
  for (let j = 0; j < 3; j++) {
    R(test, 0, j * 40, 320, 40, ["#454150", "#221628", "#a17150"][j]);
    for (let i = 0; i < 8; i++)
      put(test, pets, i * 32, 0, 32, 24, 40 * i, 4 + j * 40, 40, 30);
  }
  proof(test, "pippo");
  let lineup = C(768, 150);
  R(lineup, 0, 0, 768, 150, "#41394a");
  R(lineup, 0, 119, 768, 1, gold);
  brother(lineup, 0, 32, 119);
  brother(lineup, 1, 92, 119);
  actor(lineup, 6, 151, 119);
  actor(lineup, 12, 206, 119);
  put(lineup, pets, 128, 0, 32, 24, 230, 89, 40, 30);
  R(lineup, 283, 24, 64, 95, "#201928");
  R(lineup, 287, 28, 56, 91, "#965338");
  R(lineup, 331, 75, 6, 5, gold);
  stock(lineup, 13, 393, 119, 52, 40);
  stock(lineup, 14, 454, 119, 34, 53);
  counter(lineup, 537, 119, 94);
  stock(lineup, 2, 632, 119, 72, 81);
  stock(lineup, 15, 715, 119, 68, 98);
  let marks = [
    "Sergio",
    "Alex",
    "Clerk",
    "Child",
    "Pippo",
    "Door",
    "Table",
    "Chair",
    "Counter",
    "Shelf",
    "Bed",
  ];
  marks.forEach((s, i) =>
    T(
      lineup,
      s,
      [32, 92, 151, 206, 250, 315, 393, 454, 537, 632, 715][i],
      135,
      12,
      white,
      "center",
    ),
  );
  M.ruler = bros.map((a) => bounds(crop(a, 0, 128, 48, 64)));
  proof(lineup, "lineup");
  let configs = [
    [
      "clothing_shop",
      512,
      384,
      6,
      112,
      186,
      160,
      [
        [3, 416, 120, 64, 24, 86],
        [0, 368, 192, 128, 16, 58],
        [1, 368, 272, 128, 16, 56],
      ],
    ],
    [
      "pizzeria",
      640,
      384,
      7,
      320,
      122,
      384,
      [
        ...[128, 512].flatMap((x) => [
          [13, x, 280, 72, 30, 67],
          [-3, x, 254, 30, 10, 46],
          [-4, x, 302, 30, 10, 46],
        ]),
      ],
    ],
    [
      "bodega",
      512,
      384,
      5,
      112,
      186,
      160,
      [
        [8, 352, 120, 256, 24, 88],
        ...[304, 368, 432].map((x) => [9, x, 256, 24, 96, 137]),
      ],
    ],
    [
      "deli",
      448,
      320,
      8,
      128,
      154,
      192,
      [
        [12, 336, 120, 160, 24, 62],
        [-2, 58, 160, 20, 30, 30],
      ],
    ],
    [
      "barber_shop",
      384,
      320,
      9,
      128,
      168,
      0,
      [
        [3, 192, 104, 288, 8, 83],
        ...[96, 192, 288].map((x) => [10, x, 160, 28, 20, 51]),
      ],
    ],
    [
      "electronics_shop",
      384,
      320,
      20,
      128,
      154,
      192,
      [[11, 304, 120, 128, 24, 78]],
    ],
  ];
  for (let [j, [id, w, h, cl, x, y, cw, items]] of configs.entries()) {
    let root = roomDir + id + "/",
      g = C(w, h),
      front = C(w, h),
      guide = C(w, h),
      list = [],
      paint = [
        "#905536",
        "#812733",
        "#335f63",
        "#9c593a",
        "#3e4859",
        "#333756",
      ][j],
      floor = [
        "#af7952",
        "#d3b190",
        "#b7b9a7",
        "#baa78c",
        "#a88670",
        "#788098",
      ][j];
    R(g, 0, 0, w, h, "#211c2c");
    R(g, 32, 0, w - 64, 96, paint);
    R(g, 32, 96, w - 64, h - 128, floor);
    for (let yy = 96; yy < h - 32; yy += j ? 16 : 12)
      for (let xx = 32; xx < w - 32; xx += j ? 16 : 64) {
        R(g, xx, yy, j ? 16 : 64, 1, "#31213132");
        R(g, xx, yy, 1, j ? 16 : 12, "#31213132");
        if ((xx + yy) % 32 == 0)
          R(g, xx + 1, yy + 1, j ? 15 : 63, j ? 15 : 11, "#fff7d514");
      }
    for (let xx = 32; xx < w - 32; xx += 12) {
      R(g, xx, 0, 1, 94, "#120c2a35");
      R(g, xx + 2, 0, 1, 94, "#fffcdc11");
    }
    for (let yy of [6, 86, 92]) {
      R(g, 32, yy, w - 64, 4, "#362538");
      R(g, 32, yy, w - 64, 1, "#ffe7a395");
    }
    for (let xx of [0, w - 32]) {
      R(g, xx, 0, 32, h, "#342c39");
      R(g, xx + 4, 0, 23, h, "#45374a");
    }
    R(g, 32, h - 32, w - 64, 4, paint);
    R(g, w / 2 - 32, h - 32, 64, 32, floor);
    R(g, w / 2 - 32, h - 38, 64, 25, "#452939");
    R(g, w / 2 - 30, h - 36, 60, 21, "#853939");
    for (let i = 0; i < 6; i++)
      R(g, w / 2 - 11 + 2 * i, h - 31 + i, 22 - 4 * i, 1, white);
    for (let u of [-36, 32]) R(g, w / 2 + u, h - 39, 4, 39, "#d3a374");
    let title = [
      "150TH   •   SPORTS",
      "JIMMY'S PIZZA",
      "CORPODEGA",
      "DELI",
      "BARBER",
      "HI-FI",
    ][j];
    function sign(x, y, w, t) {
      R(g, x, y, w, 30, ink);
      R(g, x + 2, y + 2, w - 4, 26, "#ffefc6");
      R(g, x + 4, y + 4, w - 8, 22, paint);
      T(g, t, x + w / 2, y + 15, 14, white, "center", w - 14);
    }
    if (j == 0) {
      sign(48, 23, 150, title);
      for (let u of [244, 319]) stock(g, 2, u, 95, 74, 78);
    }
    if (j == 1) {
      sign(246, 5, 148, title);
      for (let u of [90, 180]) stock(g, 6, u, 94, 90, 74);
      stock(g, 7, 565, 95, 62, 56);
      R(g, 425, 15, 100, 66, ink);
      ["SLICE    1.50", "PIE     12.00", "SODA     1.00"].forEach((s, i) =>
        T(g, s, 475, 29 + 18 * i, 10, white, "center"),
      );
    }
    if (j > 1 && j != 4) sign(47, 13, 145, title);
    if (j == 4)
      for (let u of [56, 324])
        for (let t = 0; t < 10; t++)
          R(g, u, 16 + t * 7, 7, 7, [red, white, cyan, white][t % 4]);
    // Jimmy's counter stands 12 px taller, its foot that much nearer.
    let lift = j == 1 ? 12 : 0;
    if (cw)
      items.unshift([-1, x, y + 26 + lift, cw, j == 1 ? 44 : 24, 84 + lift]);
    let meta = (M.rooms[id] = {
      size: [w, h],
      exit: [w / 2, h - 6],
      clerk: [x, y],
      service: [x, y + (cw ? 49 + lift : 55)],
      props: [],
    });
    for (let [i, px, py, pw, depth, ph] of items) {
      let artW = i == 10 ? 42 : pw,
        a = C(artW, ph);
      if (i == -1) {
        counter(a, pw / 2, ph, pw, lift);
        stock(a, 4, pw - 24, ph - 40 - lift, 30, 29);
        if (j == 1) {
          stock(a, 5, 73, ph - 38 - lift, 130, 46);
          stock(a, 7, pw - 91, ph - 39 - lift, 44, 30);
        }
      } else if (i == -3 || i == -4) {
        chair(a, 15, ph, i == -4);
      } else if (i == -2) {
        R(a, 2, 1, 16, 29, ink);
        R(a, 4, 3, 12, 20, "#a5a7be");
        R(a, 6, 5, 3, 16, white);
        R(a, 7, 19, 6, 6, ink);
      } else if (i == 3 && j == 4) {
        for (let k = 0; k < 3; k++) stock(a, i, 48 + 96 * k, ph, 72, ph);
      } else if (i == 8) {
        for (let k = 0; k < 4; k++) stock(a, i, 32 + 64 * k, ph, 64, ph);
      } else if (i == 9) {
        for (let k = 0; k < 3; k++) stock(a, i, 12, ph - 42 * k, 24, 53);
      } else if (i == 0 || i == 1) {
        stock(a, i, 32, ph, 64, ph);
        stock(a, i, 96, ph, 64, ph);
      } else stock(a, i, artW / 2, ph, artW, ph);
      let f = "prop_" + meta.props.length;
      save(a, root + f);
      meta.props.push({
        id: f,
        base: [px, py],
        pivot: [artW / 2, ph],
        footprint: [px - pw / 2, py - depth, pw, depth],
        sortY: py,
      });
      list.push([py, a, px - artW / 2, py - ph]);
      R(guide, px - pw / 2, py - depth, pw, depth, "#ff547055");
      R(guide, px - pw / 2, py - 1, pw, 2, cyan);
      if (i == -1) R(guide, px - pw / 2, py - 40 - lift, pw, 2, gold);
    }
    list.sort((a, b) => a[0] - b[0]);
    for (let [, a, l, t] of list) put(front, a, l, t);
    save(g, root + "back");
    save(front, root + "foreground");
    let test = C(w * 3, h),
      [_, ox, oy, ow, od] = items.at(-1);
    for (let [idx, [sx, sy, d]] of [
      [w / 2 - 52, h - 34, 2],
      [ox, Math.max(106, oy - od - 11), 2],
      [...meta.service, 6],
    ].entries()) {
      let v = C(w, h);
      put(v, g, 0, 0);
      for (let [z, a, l, t] of [...list, [y, "npc"], [sy, "player"]].sort(
        (a, b) => a[0] - b[0],
      )) {
        if (a == "npc") actor(v, cl, x, y);
        else if (a == "player") brother(v, 0, sx, sy, d);
        else put(v, a, l, t);
      }
      put(test, v, idx * w, 0);
      if (idx == 2) {
        save(v, D + id);
        put(v, guide, 0, 0);
        for (let [u, r] of [meta.clerk, meta.service, meta.exit])
          R(v, u - 3, r - 3, 7, 7, "#52ff98");
        save(v, D + id + "-marks");
      }
    }
    save(test, D + id + "-checks");
  }
  for (let [id, key, sy] of [
    ["alex_room", "bedrooms", 0],
    ["sergio_room", "bedrooms", 665],
    ["morales_house", "kitchens", 0],
    ["malba_house", "kitchens", 665],
    ["bakery", "whitestone", 0],
  ]) {
    let g = C(640, 360);
    put(
      g,
      await loadImage("assets/environment/prologue/" + key + ".png"),
      0,
      sy,
      1182,
      665,
      0,
      0,
      640,
      360,
    );
    let [door, fixture, service] = {
      alex_room: [
        [299, 311],
        [461, 305],
        [105, 283],
      ],
      sergio_room: [
        [395, 336],
        [248, 310],
        [320, 297],
      ],
      morales_house: [
        [290, 315],
        [437, 298],
        [323, 255],
      ],
      malba_house: [
        [200, 309],
        [111, 302],
        [276, 273],
      ],
      bakery: [
        [166, 266],
        [300, 302],
        [430, 282],
      ],
    }[id];
    let strip = C(1920, 360);
    for (let [i, at] of [door, fixture, service].entries()) {
      put(strip, g, i * 640, 0);
      brother(strip, 0, at[0] + 640 * i, at[1], i == 2 ? 6 : 2);
    }
    save(strip, D + "audit-" + id);
  }
}
async function animate() {
  const { GIFEncoder, quantize, applyPalette } = require("gifenc"),
    gif = GIFEncoder(),
    root = "assets/combat/backup/",
    team = await Promise.all(
      ["sergio", "alex", "tina", "darius"].map((n) =>
        loadImage("assets/combat/party/" + n + "_battle.png"),
      ),
    );
  let spots = [
      [470, 150],
      [530, 182],
      [458, 214],
      [518, 246],
    ],
    targets = [
      [210, 196],
      [120, 196],
    ],
    layers = {},
    seq = {};
  function layer(id, g, p = [g.canvas.width / 2, g.canvas.height]) {
    save(g, root + id);
    layers[id] = { g, p };
  }
  for (let [j, n] of [
    "drill",
    "hammer",
    "tow",
    "sedan",
    "hook",
    "coffee",
    "server",
    "debris",
  ].entries()) {
    let [w, h] = [
        [56, 62],
        [64, 62],
        [118, 68],
        [108, 46],
        [14, 30],
        [32, 26],
        [48, 64],
        [60, 42],
      ][j],
      g = C(w, h);
    fit(g, kit[j + 8], w / 2, h, w, h);
    if (j == 2 || j == 3) {
      let mirror = C(w, h);
      mirror.translate(w, 0);
      mirror.scale(-1, 1);
      put(mirror, g, 0, 0);
      g = mirror;
    }
    layer(n, g);
  }
  for (let k = 0; k < 3; k++) {
    let g = C(48, 64);
    put(g, team[1], 0, 0, 48, 64, 0, 0, 48, 64);
    let x = 5 + k * 2,
      y = 28 - k * 8;
    R(g, 10, y + 8, 8, 26 - y + 7, ink);
    R(g, 12, y + 9, 4, 22 - y + 8, "#483752");
    R(g, x, y, 7, 13, ink);
    R(g, x + 1, y + 1, 5, 5, cyan);
    R(g, x + 2, y + 8, 6, 5, "#e59862");
    R(g, x + 1, y - 3, 1, 4, ink);
    layer("phone" + k, g);
  }
  for (let k = 0; k < 3; k++) {
    let g = C(48, 32);
    for (let j = 0; j <= k; j++)
      for (let i = -6; i <= 6; i++)
        R(
          g,
          38 - j * 6 + Math.floor((i * i) / 13),
          15 + i,
          2,
          2,
          k == 2 ? gold : cyan,
        );
    layer("ring" + k, g, [48, 16]);
    g = C(72, 32);
    for (let i = 0; i < 80; i++) {
      let a = (i * Math.PI) / 40;
      R(
        g,
        34 + Math.cos(a) * (15 + 8 * k),
        21 + Math.sin(a) * (4 + 2 * k),
        3,
        2,
        gold,
      );
    }
    for (let i = 0; i < 3; i++) {
      let x = 12 + i * 21,
        y = 15 - k * 5 + i * 2;
      R(g, x, y, 7, 2, white);
      R(g, x + 3, y - 3, 2, 8, white);
    }
    layer("heal" + k, g);
  }
  for (let id of ["site_clearance", "on_the_house", "alternate_side_parking"]) {
    let times = [
        90, 80, 100, 100, 100, 100, 90, 80, 90, 100, 110, 90, 90, 80, 80, 110,
      ],
      frames = [],
      impact = id == "site_clearance" ? 9 : 10;
    for (let [i, ms] of times.entries()) {
      let g = C(640, 360);
      put(g, bg, 0, 0, 640, 260);
      R(g, 0, 255, 640, 105, ink);
      T(g, id.replaceAll("_", " ").toUpperCase(), 24, 281, 16, gold);
      T(g, "ALEX   /   CALL FOR BACKUP", 24, 310, 13, cyan);
      let ops = [],
        draw = (key, x, y, anchor) => {
          let { g: b, p } = layers[key];
          put(g, b, x - p[0], y - p[1]);
          ops.push({
            key,
            anchor,
            offset: [x - anchorMap[anchor][0], y - anchorMap[anchor][1]],
          });
        },
        anchorMap = {
          alex: spots[1],
          target: targets[0],
          line: [165, 196],
          ...Object.fromEntries(spots.map((p, j) => ["ally" + j, p])),
        };
      for (let [j, [x, y]] of spots.entries()) {
        if (j == 1 && i < 15) {
          draw("phone" + Math.min(i, 2, 14 - i), x, y, "alex");
          if (i >= 2 && i <= 4) draw("ring" + (i - 2), x - 15, y - 55, "alex");
        } else put(g, team[j], 0, 0, 48, 64, x - 24, y - 64, 48, 64);
      }
      let tow = id == "alternate_side_parking",
        delta = tow && i > 10 ? -(i - 10) * 100 : 0;
      for (let [j, [x, y]] of targets.entries())
        if (j || !tow || i < 14)
          put(
            g,
            npc[j ? 21 : 3],
            0,
            0,
            48,
            64,
            x - 24 + (j ? 0 : delta),
            y - 64,
            48,
            64,
          );
      if (i >= 5 && i <= 13) {
        let t = i - 5,
          shift = [-360, -215, -112, -48, 0, 0, 0, -150, -340][t];
        if (id == "site_clearance") {
          draw("drill", 267 + shift, 207, "line");
          draw("hammer", 175 + shift, 200, "line");
          if (i >= 9 && i < 13) draw("debris", 240 - (i - 9) * 48, 207, "line");
        } else if (tow) {
          let x = 210 + [-215, -153, -95, -42, 0, 0, 0, 0, 0][t] + delta;
          if (i >= 8) draw("sedan", x, 206, "target");
          draw("tow", x - 115, 206, "target");
          draw("hook", x - 55, 192, "target");
        } else {
          draw("server", 365 + Math.round(shift * 0.36), 188, "alex");
          if (i > 7 && i < 11) draw("coffee", 388 + (i - 8) * 12, 156, "alex");
          if (i >= 10 && i < 13)
            spots.forEach(([x, y], j) =>
              draw("heal" + (i - 10), x, y, "ally" + j),
            );
        }
      }
      frames.push({
        ms,
        ops,
        event:
          i == impact
            ? "impact"
            : i == 4
              ? "connected"
              : i == 15
                ? "clear"
                : null,
        ...(tow && i >= 10 ? { previewTargetOffset: [delta, 0] } : {}),
      });
      if (i == impact) save(g, D + id);
      let rgba = g.getImageData(0, 0, 640, 360).data,
        pal = quantize(rgba, 256);
      gif.writeFrame(applyPalette(rgba, pal), 640, 360, {
        palette: pal,
        delay: ms,
      });
    }
    seq[id] = {
      frames,
      short: [1, 4, 9, impact, 12, 15].filter((v, i, a) => a.indexOf(v) == i),
      skip: { event: "clear", resolveOnceInCode: true },
    };
  }
  gif.finish();
  fs.writeFileSync(D + "backup.gif", gif.bytes());
  M.backup = {
    party: spots,
    targets,
    line: [165, 196],
    pivots: Object.fromEntries(
      Object.entries(layers).map(([k, v]) => [k, v.p]),
    ),
    seq,
  };
}
async function street() {
  let car = await loadImage("assets/environment/whitestone/props/sedan.png"),
    g = C(640, 360);
  put(g, bg, 0, 0, 640, 360);
  R(g, 0, 153, 640, 207, "#504656bf");
  R(g, 0, 230, 640, 3, "#a38e80");
  R(g, 0, 231, 640, 3, "#242236");
  g.save();
  g.translate(150, 220);
  g.rotate(-Math.PI / 2);
  put(
    g,
    car,
    -car.width * 0.8,
    -car.height * 0.8,
    car.width * 1.6,
    car.height * 1.6,
  );
  g.restore();
  R(g, 65, 263, 178, 9, "#1b1027ad");
  put(g, cat, 0, 0, 32, 24, 100, 250, 40, 30);
  actor(g, 4, 295, 223);
  actor(g, 2, 218, 329);
  actor(g, 3, 53, 331);
  brother(g, 0, 309, 342, 5);
  brother(g, 1, 364, 344, 5);
  actor(g, 1, 442, 323);
  actor(g, 0, 490, 305);
  actor(g, 5, 573, 294);
  counter(g, 573, 320, 128);
  for (let i = 0; i < 6; i++) {
    panel(g, i * 106 + 3, 2, 103, 101);
    put(g, por[i], i * 106 + 9, 7, 90, 90);
  }
  proof(g, "driveway");
  let m = C(600, 96);
  R(m, 0, 0, 600, 96, "#4a414e");
  for (let i = 0; i < 3; i++) actor(m, 17 + i, 94 + 40 * i, 84);
  actor(m, 1, 304, 84, 4);
  put(m, npc[1], 48, 384, 48, 64, 355, 4, 60, 80);
  actor(m, 16, 466, 84);
  actor(m, 16, 545, 84, 0);
  proof(m, "poses");
}
function resources() {
  for (let id of ["party", "raised", "plaque", "track"]) {
    let n = id == "track" ? 2 : 6;
    fs.writeFileSync(
      U + id + ".tres",
      '[gd_resource type="StyleBoxTexture" format=3]\n\n[ext_resource type="Texture2D" path="res://' +
        U +
        id +
        '.png" id="1"]\n\n[resource]\ntexture = ExtResource("1")\n' +
        ["left", "top", "right", "bottom"]
          .map((side) => "texture_margin_" + side + " = " + n + ".0")
          .join("\n") +
        "\n",
    );
  }
  let a = C(768, 150);
  R(a, 0, 0, 768, 150, "#30283e");
  brother(a, 0, 64, 120, 2);
  for (let [h, text] of [
    [0, "feet"],
    [29, "hands"],
    [37, "belt"],
    [61, "eyes"],
    [79, "hair"],
  ]) {
    R(a, 78, 120 - h, 42, 1, cyan);
    T(a, text + " " + h, 126, 120 - h + (h == 29 ? 4 : h == 37 ? -3 : 0), 12);
  }
  stock(a, 14, 223, 120, 34, 53);
  R(a, 264, 99, 91, 1, gold);
  T(a, "seat 21", 360, 99, 12);
  actor(a, 17, 270, 120);
  counter(a, 566, 120, 150);
  R(a, 516, 80, 132, 1, gold);
  T(a, "top 40", 652, 80, 12);
  proof(a, "landmarks");
}
