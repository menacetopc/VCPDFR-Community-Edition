-- VCPDFR: the objects a search can find. Every id has a picture, scripts/vcpdfr/items/<id>.png (tools/build-items.py).
-- The texts are the source texts of locales/*.json.
local I: any = {}

-- short names under the pictures
I.NAMES = {
    pistol = "Arme de poing", shotgun = "Fusil a canon scie", knife = "Couteau pliant",
    cocaine = "Cocaine", weed = "Cannabis", meth = "Methamphetamine", pills = "Pilules sans ordonnance",
    deal = "Billets et balance", fake_ids = "Faux papiers", bank_cards = "Cartes bancaires volees", plates = "Plaques volees",
    electronics = "Electronique volee", stolen_bag = "Sac vole", shop_goods = "Marchandise impayee", burglar_tools = "Outils d'effraction",
    rum = "Bouteille de rhum ouverte", vodka = "Bouteille de vodka entamee", beer = "Biere ouverte", cooler = "Glaciere de bieres ouvertes",
    wallet = "Portefeuille", phone = "Telephone", keys = "Trousseau de cles", cash = "Argent liquide", cigarettes = "Paquet de cigarettes",
    lighter = "Briquet", gum = "Chewing-gum", sunglasses = "Lunettes de soleil", earbuds = "Ecouteurs", medicine = "Medicaments sur ordonnance",
    fast_food = "Restes de fast-food", sandwich = "Sandwich entame", flamingo = "Flamant rose gonflable", laundry = "Sac de linge sale",
    tickets = "Amendes impayees", flip_flop = "Une seule tong", gator = "Alligator en caoutchouc", fishing_rod = "Canne a peche cassee",
    evidence = "Objet suspect", casings = "Douilles", photo = "Photo de la scene", bag = "Sac de preuves", marker = "Repere de trace",
}

-- what everybody carries, and what lies around in a car
I.POCKETS = { "wallet", "phone", "keys", "cash", "cigarettes", "lighter", "gum", "sunglasses", "earbuds", "medicine" }
I.CAR = { "fast_food", "sandwich", "flamingo", "laundry", "tickets", "flip_flop", "gator", "fishing_rod", "sunglasses", "medicine" }

-- the finds of the records (C.CARRY, C.CONTRABAND, C.OPEN_ALCOHOL, missions/calls.luau) by a word in their text; the first match
-- counts. The English words are for calls of other mods (docs/API.md).
local WORDS = {
    { "canon scie", "shotgun" }, { "fusil", "shotgun" }, { "shotgun", "shotgun" }, { "arme de poing", "pistol" }, { "pistol", "pistol" },
    { "handgun", "pistol" }, { "couteau", "knife" }, { "knife", "knife" }, { "balance", "deal" }, { "cocaine", "cocaine" },
    { "herbe", "weed" }, { "cannabis", "weed" }, { "weed", "weed" }, { " meth", "meth" }, { "pilule", "pills" }, { "pills", "pills" },
    { "identite", "fake_ids" }, { "cartes bancaires", "bank_cards" }, { "credit card", "bank_cards" }, { "plaques", "plates" },
    { "electroni", "electronics" }, { "phones", "electronics" }, { "slim jim", "burglar_tools" }, { "tournevis", "burglar_tools" },
    { "screwdriver", "burglar_tools" }, { "glaciere", "cooler" }, { "rhum", "rum" }, { "vodka", "vodka" }, { "biere", "beer" },
    { "beer", "beer" }, { "marchandise", "shop_goods" }, { "un sac signale", "stolen_bag" }, { "bag", "stolen_bag" },
}

function I.id_of(text: any): string
    local low = string.lower(tostring(text))
    for _, w in WORDS do
        if string.find(low, w[1], 1, true) ~= nil then
            return w[2]
        end
    end
    return "evidence"
end

function I.picture(id: string): string
    return "vcpdfr/items/" .. id .. ".png"
end

return I
