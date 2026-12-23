const fs = require("fs"),
  assert = require("node:assert/strict"),
  { GifReader } = require("omggif"),
  { createCanvas, loadImage } = require("@napi-rs/canvas");
const root = "docs/art05/",
  m = JSON.parse(fs.readFileSync(root + "manifest.json"));
async function pixels(path) {
  let a = await loadImage(path),
    g = createCanvas(a.width, a.height).getContext("2d");
  g.drawImage(a, 0, 0);
  return g.getImageData(0, 0, a.width, a.height).data;
}
async function check() {
  const gif = new GifReader(fs.readFileSync(root + "backup.gif"));
  let i = 0;
  for (const [id, seq] of Object.entries(m.backup.seq)) {
    assert.equal(seq.frames.filter((f) => f.event == "impact").length, 1);
    assert.equal(
      seq.short.filter((j) => seq.frames[j].event == "impact").length,
      1,
    );
    assert.equal(seq.frames.at(-1).ops.length, 0);
    for (const f of seq.frames) {
      assert.equal(f.ms, gif.frameInfo(i++).delay * 10);
      for (let op of f.ops) {
        let a = op.anchor.startsWith("ally")
          ? m.backup.party[+op.anchor.slice(-1)]
          : {
              alex: m.backup.party[1],
              target: m.backup.targets[0],
              line: m.backup.line,
            }[op.anchor];
        let dim = m.files["assets/combat/backup/" + op.key + ".png"];
        let bottom = a[1] + op.offset[1] - m.backup.pivots[op.key][1] + dim[1];
        assert(bottom <= 255, id);
      }
    }
  }
  assert.equal(i, gif.numFrames());
  for (let [f, [w, h]] of Object.entries(m.files)) {
    if (f.endsWith("@3x.png")) {
      let before = await pixels(f.replace("@3x", "")),
        after = await pixels(f);
      for (let y = 0; y < h; y++)
        for (let x = 0; x < w; x++)
          for (let z = 0; z < 4; z++) {
            let a =
                before[
                  4 * ((Math.floor(y / 3) * w) / 3 + Math.floor(x / 3)) + z
                ],
              b = after[4 * (y * w + x) + z];
            assert.equal(a, b, f);
          }
    }
    if (f.startsWith("assets/portraits/")) {
      assert.equal(w, 128);
      assert.equal(h, 128);
      let d = await pixels(f);
      for (let p = 0; p < d.length; p += 4)
        if (d[p + 3]) assert(d[p + 1] <= Math.max(d[p], d[p + 2]) + 2, f);
    }
  }
  for (let r of Object.values(m.rooms))
    for (let p of r.props) assert.equal(p.base[1], p.sortY);
  console.log(
    "Verified nearest enlargements, chroma edges, depth breaks and " +
      i +
      " timed GIF frames.",
  );
}
check();
