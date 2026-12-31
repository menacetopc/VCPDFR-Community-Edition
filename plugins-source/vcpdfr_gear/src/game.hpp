// The only file that knows the inside of GTA VI 1.0.2.1: the inventory request, the parts of the SWAT rifle and read-only
// views of outfits. Everything is checked before use (build of the game, readable memory, executable code) and guarded.
// Credits: Leonida Patrol (Zockernext, GPL-3.0), Leonida Dispatch (Fritix, GPL-3.0), VISE (letilav0, MIT),
// Kerosene (ACDevkit, MIT).
#pragma once

#include <vise.hpp>

#include <cstdint>
#include <vector>

namespace gear {

// true when the game image is the verified build.
[[nodiscard]] bool game_ready() noexcept;

// Direct inventory transaction of the inventory, for Jason and Lucia. true = the game took the request; the weapon appears a moment later.
[[nodiscard]] bool submit_acquire(vise::NativeHandle ped, std::uint32_t weapon_key, std::uint32_t ammo, std::uint32_t slot,
                                  std::uint32_t& out_res) noexcept;

// Equip the verified Duke 556 parts on the player's own carried rifle. One inventory
// transaction at a time; the weapon remains usable even if a part is unavailable.
struct SwatWeaponJob {
    vise::NativeHandle ped{};
    std::uint64_t gun[2]{};
    std::uint64_t base[2]{};
    std::int32_t inventory = -1;
    std::uint32_t character = 0;
    unsigned part = 0;
    unsigned fitted = 0;
    unsigned phase = 0;
    bool redraw = false;
    double elapsed = 0;
    double part_elapsed = 0;
    double cooldown = 0;
};

// 0 = pending, 1 = all parts verified, -1 = partial or unavailable.
[[nodiscard]] int advance_swat_weapon(const vise::Host& host, SwatWeaponJob& job, double dt) noexcept;

// ---- outfits (read-only views of the game's data; layouts from VISE docs/re-deep/wardrobe-ped-models-1.0.2.1.md) ----

struct OutfitItem {
    std::uint32_t item = 0u;
    std::uint32_t variant = 0u;
    std::uint32_t slot = 0u;       // category hash (joaat of "shirts", "hair", ...), 0 = not in the catalog
    std::uint32_t tags[8]{};       // further category hashes
    std::uint32_t tag_count = 0u;
};

// Several outfits with a single walk of the item catalogs.
struct OutfitRead {
    std::uint32_t collection = 0u;
    bool ok = false;
    std::vector<OutfitItem> items;
};
void read_outfits(std::vector<OutfitRead>& outfits) noexcept;

// The outfit again after changes: categories come from `known`, the catalogs are only walked for items not in there.
[[nodiscard]] bool reread_outfit(std::uint32_t collection, const std::vector<OutfitRead>& known,
                                 std::vector<OutfitItem>& out) noexcept;

enum class Kind { Unknown, Clothing, Body };
// Clothing / body part by category name; name is "" when the hash is not in our list.
[[nodiscard]] Kind category_kind(std::uint32_t hash, const char** name) noexcept;
[[nodiscard]] Kind item_kind(const OutfitItem& item, const char** name) noexcept;

} // namespace gear
