-- Hậu kỳ ảnh PixelLab bằng Aseprite (chạy nền):
--   aseprite -b --script-param in=a.png --script-param out=b.png [--script-param ase=b.aseprite]
--            [--script-param orphans=1] [--script-param alpha=1] --script tools/aseprite/postprocess.lua
-- 1. Ép về bảng Endesga 32 (màu gần nhất, không dither).
-- 2. Alpha nhị phân (bỏ viền mờ bán trong suốt).
-- 3. Xóa pixel mồ côi: pixel khác hẳn cả 4 hàng xóm -> lấy màu hàng xóm phổ biến nhất.
-- 4. Lưu PNG + file .aseprite (để sửa tay).
local P = app.params
local HEX = { "be4a2f","d77643","ead4aa","e4a672","b86f50","733e39","3e2731","a22633","e43b44","f77622",
  "feae34","fee761","63c74d","3e8948","265c42","193c3e","124e89","0099db","2ce8f5","ffffff","c0cbdc",
  "8b9bb4","5a6988","3a4466","262b44","181425","ff0044","68386c","b55088","f6757a","e8b796","c28569" }

local spr = app.open(P["in"])
if not spr then error("không mở được " .. tostring(P["in"])) end
if spr.colorMode ~= ColorMode.RGB then app.command.ChangePixelFormat{ format = "rgb" } end

local pal = Palette(#HEX + 1)
pal:setColor(0, Color{ r = 0, g = 0, b = 0, a = 0 })
for i, h in ipairs(HEX) do
  pal:setColor(i, Color{ r = tonumber(h:sub(1, 2), 16), g = tonumber(h:sub(3, 4), 16), b = tonumber(h:sub(5, 6), 16) })
end

local pc = app.pixelColor
-- 2. alpha nhị phân trước khi map màu
if P.alpha ~= "0" then
  for _, cel in ipairs(spr.cels) do
    local img = cel.image:clone()
    for it in img:pixels() do
      local v = it()
      local a = pc.rgbaA(v)
      if a < 128 then it(0) else it(pc.rgba(pc.rgbaR(v), pc.rgbaG(v), pc.rgbaB(v), 255)) end
    end
    cel.image = img
  end
end

-- 1. ép bảng màu
spr:setPalette(pal)
spr.transparentColor = 0
app.command.ChangePixelFormat{ format = "indexed", dithering = "none", rgbmap = "rgb5a3" }
app.command.ChangePixelFormat{ format = "rgb" }

-- 3. pixel mồ côi
if P.orphans ~= "0" then
  for _, cel in ipairs(spr.cels) do
    local src = cel.image
    local img = src:clone()
    local w, h = src.width, src.height
    for y = 0, h - 1 do
      for x = 0, w - 1 do
        local v = src:getPixel(x, y)
        if pc.rgbaA(v) > 0 then
          local cnt, same, n = {}, 0, 0
          for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
            local nx, ny = x + d[1], y + d[2]
            if nx >= 0 and ny >= 0 and nx < w and ny < h then
              local u = src:getPixel(nx, ny)
              n = n + 1
              if u == v then same = same + 1 end
              cnt[u] = (cnt[u] or 0) + 1
            end
          end
          if n == 4 and same == 0 then
            local best, bc = nil, 0
            for u, c in pairs(cnt) do if c > bc then best, bc = u, c end end
            -- chỉ thay khi ≥3 hàng xóm cùng màu (đốm lẻ thật sự), giữ chi tiết mảnh như mắt, viền
            if bc >= 3 then img:drawPixel(x, y, best) end
          end
        end
      end
    end
    cel.image = img
  end
end

spr:saveCopyAs(P.out)
if P.ase and P.ase ~= "" then spr:saveCopyAs(P.ase) end
spr:close()
print("ok " .. P.out)
