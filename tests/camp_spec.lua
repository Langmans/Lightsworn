-- Camp Benefits on Forever give a lesser Might, Wisdom or Kings (Core/Buffs.lua): who has only that still
-- needs the blessing, and the tooltip says why.

local ME = "Aldo Dawn"
local MIGHT, CAMP = 19740, 1229741

describe("a camp's lesser blessing", function()
    local client, Addon

    before_each(function()
        client = NewClient({ known = { MIGHT } }):login()
        Addon = client.Addon
        Addon.db.profile.soloAssign = false
        client:group({ { name = "Wyn", surname = "Far", class = "WARRIOR" } })
        Addon:SetBlessing(ME, "WARRIOR", "might")
        client:advance(1)
    end)
    ---What the cell's tooltip says of Wyn.
    local function wyn()
        Addon:ShowCellTooltip(UIParent, "WARRIOR", "might")
        for _, line in ipairs(client.tooltipLines) do
            if line[1] == "Wyn Far" then return line[2] end
        end
    end

    it("counts as missing, and says it is the camp's", function()
        client.units.party1.tooltips = {
            [CAMP] = "Lodestone: Melee Attack Power increased by 67.\nFish Bowl: All stats increased by 2%.",
        }
        client:buff("party1", CAMP, 1800):advance(1)
        assert.are.equal("camp only", wyn())
        assert.are.equal("0/1", Addon.CellText(Addon.coverage.byClass.WARRIOR.cells.might))
        client:buff("party1", MIGHT, 300):advance(1)
        assert.are.equal("4m", wyn())
        client.units.party1.buffs = {}
        client:buff("party1", CAMP, nil):advance(1)
        assert.are.equal("missing", wyn())
        assert.are.same({}, client.errors)
    end)

    it("is plain missing when the camp gives something else, or its tooltip can't be read", function()
        client.units.party1.tooltips = { [CAMP] = "Mana Well: Mana regeneration increased." }
        client:buff("party1", CAMP, 1800):advance(1)
        assert.are.equal("missing", wyn())
        client.units.party1.tooltips = nil
        client:buff("party1", CAMP, 1700):advance(1)
        assert.are.equal("missing", wyn())
    end)
end)
