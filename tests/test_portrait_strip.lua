local M = H.M
local ns = H.LoadAddon()
ns.Config.Use({})
ns.Single.CreateAll()
local C = ns.Config
local f = ns.Frames.player
M.units.player = { name = "Me", health = 5, healthMax = 10 }
local w, h = ns.Single.Size("player")

-- Above the health bar: a strip as wide as the frame, the frame grown by it.
C.Set("player", "portraitMode", "TOP")
C.Set("player", "portraitHeight", 30)
H.check("frame grows by the strip", f:GetHeight(), h + 30)
H.check("width unchanged", f:GetWidth(), w)
H.check("strip as wide as the frame", select(4, f.portraitBg:GetPoint(2)), 0)
H.check("strip height", f.portraitBg:GetHeight(), 30)
H.check("strip under the title row", select(5, f.portraitBg:GetPoint(1)), -f.titleHeight)
H.check("health below the strip", select(5, f.health:GetPoint(1)), -(f.titleHeight + 30))
H.check("health from the left edge", select(4, f.health:GetPoint(1)), 0)
H.check("bars keep their height", f.layoutHeight, h)
H.check("2D: the picture's middle band", f.portrait2D._texCoord[3], 0.5 - 30 / w / 2)

-- 3D: zoom and the view's vertical shift.
C.Set("player", "portraitStyle", "3D")
M.FireEvent("UNIT_MODEL_CHANGED", "player")
local model = f.portrait3D
H.check("default zoom: the client's framing", model._camScale, 1)
H.check("default: no shift", model._view and model._view[2], 0)
C.Set("player", "portraitZoom", 80)
H.check("zoomed out", model._camScale, 1.25)
H.check("profile keeps zoom below 100", ns.Codec.Decode(ns.Codec.Encode(C.Profile())).player.portraitZoom, 80)
C.Set("player", "portraitZoom", 50)
M.FireEvent("UNIT_MODEL_CHANGED", "player")
H.check("widest view after model change", model._camScale, 2)
C.Set("player", "portraitZoom", 0)
H.check("zero clamps to minimum zoom", C.Get("player", "portraitZoom"), 50)
C.Set("player", "portraitZoom", 200)
C.Set("player", "portraitOffsetY", -12)
H.check("zoomed in", model._camScale, 0.5)
H.check("shifted", model._view[2], -12)
H.check("portrait zoom kept", model._zoom, 1)

-- Back to the side: the strip and its crop go.
C.Set("player", "portraitMode", "LEFT")
H.check("frame back to its height", f:GetHeight(), h)
H.check("full picture again", f.portrait2D._texCoord[3], 0)
H.check("square again", f.portraitBg:GetWidth(), h)

-- Square 2D: the round picture's inner square, in the strip its middle band.
C.Set("player", "portraitStyle", "2D")
C.Set("player", "portraitSquare", true)
local tc = f.portrait2D._texCoord
H.check("square: inner square", table.concat({ tc[1], tc[2], tc[3], tc[4] }, " "), "0.15 0.85 0.15 0.85")
C.Set("player", "portraitMode", "TOP")
tc = f.portrait2D._texCoord
H.check("square strip: inner width", tc[1] .. " " .. tc[2], "0.15 0.85")
H.check("square strip: band of the inner square", tc[3], 0.5 - 30 / w * 0.7 / 2)
C.Set("player", "portraitMode", "LEFT")
M.units.player.classToken = nil
C.Set("player", "portraitStyle", "CLASS")
C.Set("player", "portraitSquare", false)
H.check("round again", f.portrait2D._texCoord[1], 0)
