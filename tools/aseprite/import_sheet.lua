-- Builds an eight-direction character .aseprite from a 5-column, 8-row sheet
-- (column 0 idle, columns 1-4 walk; rows e se s sw w nw n ne). Run by
-- tools/ttb.sh aseprite create. Pixels are copied, never changed.
local p = app.params
local w, h = tonumber(p.width), tonumber(p.height)
local sheet = Image{ fromFile = p.sheet }
assert(sheet, "cannot open " .. p.sheet)
assert(sheet.width == w * 5 and sheet.height == h * 8, "sheet must be 5 x 8 cells")

local sprite = Sprite(w, h, ColorMode.RGB)
local layer = sprite.layers[1]
layer.name = "body"
local directions = { "e", "se", "s", "sw", "w", "nw", "n", "ne" }
local frame = 0

local function add(row, column, ms)
  frame = frame + 1
  if frame > #sprite.frames then sprite:newEmptyFrame() end
  local image = Image(w, h, ColorMode.RGB)
  image:drawImage(sheet, Point(-column * w, -row * h))
  sprite:newCel(layer, frame, image, Point(0, 0))
  sprite.frames[frame].duration = ms / 1000
end

local tags = {}
for row, dir in ipairs(directions) do
  local first = frame + 1
  add(row - 1, 0, tonumber(p.idle_ms))
  table.insert(tags, { "idle_" .. dir, first, first })
  for column = 1, 4 do add(row - 1, column, tonumber(p.walk_ms)) end
  table.insert(tags, { "walk_" .. dir, first + 1, first + 4 })
end
-- Tags last: adding frames after a tag would stretch it.
for _, t in ipairs(tags) do
  sprite:newTag(t[2], t[3]).name = t[1]
end
sprite:saveAs(p.out)
