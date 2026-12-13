local _, ns = ...

-- Who sells Symbols of Kings on Classic Era to the Alliance, whose paladins they are: map, x, y and name,
-- from Wowhead's Classic database. Not who stands in a battleground or a barracks for officers.

---@type Addon
local Addon = ns

---@type AddonVendor[]
Addon.SYMBOL_VENDORS = {
    { 1417, 0.270, 0.588, "Deneb Walker" },
    { 1424, 0.508, 0.590, "Jaysin Lanyda" },
    { 1429, 0.648, 0.692, "Dawn Brightstar" },
    { 1431, 0.760, 0.452, "Alyssa Eva" },
    { 1437, 0.084, 0.565, "Falkan Armonis" },
    { 1440, 0.350, 0.485, "Llana" },
    { 1444, 0.308, 0.420, "Jadenvis Seawatcher" },
    { 1451, 0.488, 0.370, "Khur Hornstriker" },
    { 1452, 0.588, 0.784, "Vi'el" },
    { 1453, 0.558, 0.652, "Keldric Boucher" },
    { 1453, 0.562, 0.650, "Kyra Boucher" },
    { 1453, 0.324, 0.800, "Charys Yserian" },
    { 1453, 0.360, 0.748, "Owen Vaughn" },
    { 1453, 0.434, 0.268, "Brother Cassius" },
    { 1455, 0.195, 0.562, "Barim Jurgenstaad" },
    { 1455, 0.312, 0.275, "Ginny Longberry" },
    { 1457, 0.390, 0.745, "Alaindia" },
    { 1457, 0.342, 0.095, "Cyroen" },
}
