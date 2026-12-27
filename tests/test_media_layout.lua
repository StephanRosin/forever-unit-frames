local ns = H.LoadAddon()

H.check("known font", ns.Media.Font("Arial Narrow"), "Fonts\\ARIALN.TTF")
H.check("unknown font falls back", ns.Media.Font("Nope"), "Fonts\\FRIZQT__.TTF")
H.check("bar texture", ns.Media.StatusBar("Flat"), "Interface\\Buttons\\WHITE8X8")
local gloss = "Interface\\AddOns\\ForeverUnitFrames\\Media\\GlossBar.tga"
H.check("own gloss bar", ns.Media.StatusBar("FUF Gloss"), gloss)
H.check("stand-in for another addon's bar", ns.Media.StatusBar("MM: Glass"), gloss)
H.check("a stand-in is for its kind only", ns.Media.Font("MM: Glass"), "Fonts\\FRIZQT__.TTF")
H.check("unknown bar falls back", ns.Media.StatusBar("Nope"), "Interface\\Buttons\\WHITE8X8")
H.check("nil bar falls back", ns.Media.StatusBar(nil), "Interface\\Buttons\\WHITE8X8")
do
    local old = LibStub
    local lib = { IsValid = function(_, _, name) return name == "MM: Glass" end, Fetch = function() return "theirs" end }
    LibStub = function() return lib end
    H.check("the other addon's own bar wins", ns.Media.StatusBar("MM: Glass"), "theirs")
    LibStub = old
end
H.check("font list sorted", ns.Media.List("font")[1], "Alegreya")

local L = ns.Layout
-- Two rows (no title): health, power.
local function bars(...) local _, h, p = L.Rows(...); return h, p end
local h, p = bars(48, 0, 75, 25, true)
H.check("75/25 health", h, 36); H.check("75/25 power", p, 12)
h, p = bars(48, 0, 70, 20, true)
H.check("70/20 grows both", h .. "," .. p, "38,10"); H.check("sum", h + p, 48)
h, p = bars(48, 0, 90, 30, true)
H.check("over 100 clamps health", h + p, 48); H.check("over 100 power keeps its share", p, 14)
h, p = bars(48, 0, 60, 25, false)
H.check("no power: health fills", h, 48); H.check("no power: zero power", p, 0)
h, p = bars(10, 0, 75, 25, true)
H.checkTrue("tiny frame keeps 1px power", p >= 1)
