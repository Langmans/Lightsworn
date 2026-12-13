local _, ns = ...

-- Who sells Symbols of Kings on Forever: map, x, y, name and the one faction they serve, from thott.bot's
-- community data. Not who stands in a battleground or a barracks for officers.

---@type Addon
local Addon = ns

local ALLIANCE, HORDE = "Alliance", "Horde"

---@type AddonVendor[]
Addon.SYMBOL_VENDORS = {
    { 1413, 0.514, 0.302, "Hula'mahi", side = HORDE },
    { 1416, 0.217, 0.690, "Darahir", side = ALLIANCE },
    { 1416, 0.140, 0.635, "Hagatha Moorehead", side = ALLIANCE },
    { 1417, 0.270, 0.588, "Deneb Walker", side = ALLIANCE },
    { 1424, 0.508, 0.590, "Jaysin Lanyda", side = ALLIANCE },
    { 1425, 0.788, 0.782, "Mystic Yayo'jin", side = HORDE },
    { 1429, 0.649, 0.692, "Dawn Brightstar", side = ALLIANCE },
    { 1431, 0.763, 0.453, "Alyssa Eva", side = ALLIANCE },
    { 1435, 0.458, 0.528, "Thultazor", side = HORDE },
    { 1437, 0.083, 0.565, "Falkan Armonis", side = ALLIANCE },
    { 1440, 0.350, 0.485, "Llana", side = ALLIANCE },
    { 1441, 0.451, 0.508, "Montarr", side = HORDE },
    { 1442, 0.476, 0.616, "Jeeda", side = HORDE },
    { 1444, 0.309, 0.421, "Jadenvis Seawatcher", side = ALLIANCE },
    { 1444, 0.746, 0.449, "Tarhus", side = HORDE },
    { 1445, 0.365, 0.304, "Balai Lok'Wein", side = HORDE },
    { 1451, 0.487, 0.370, "Khur Hornstriker" },
    { 1452, 0.589, 0.784, "Vi'el" },
    { 1453, 0.628, 0.750, "Keldric Boucher", side = ALLIANCE },
    { 1453, 0.631, 0.749, "Kyra Boucher", side = ALLIANCE },
    { 1453, 0.446, 0.863, "Charys Yserian", side = ALLIANCE },
    { 1453, 0.474, 0.825, "Owen Vaughn", side = ALLIANCE },
    { 1453, 0.533, 0.453, "Brother Cassius", side = ALLIANCE },
    { 1454, 0.454, 0.565, "Horthus", side = HORDE },
    { 1454, 0.460, 0.457, "Hagrus", side = HORDE },
    { 1454, 0.457, 0.409, "Magenius", side = HORDE },
    { 1455, 0.192, 0.561, "Barim Jurgenstaad", side = ALLIANCE },
    { 1455, 0.313, 0.278, "Ginny Longberry", side = ALLIANCE },
    { 1456, 0.364, 0.549, "Chepi", side = HORDE },
    { 1457, 0.390, 0.742, "Alaindia", side = ALLIANCE },
    { 1457, 0.339, 0.095, "Cyroen", side = ALLIANCE },
    { 1458, 0.697, 0.390, "Thomas Mordan", side = HORDE },
    { 1458, 0.828, 0.158, "Hannah Akeley", side = HORDE },
    { 2548, 0.622, 0.860, "Marla Bell", side = ALLIANCE },
}
