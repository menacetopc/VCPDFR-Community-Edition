// vcpdfr_gear: what the Luau mod cannot do itself for the officer's gear.
//   uniform   a police uniform on the player's own body
//   weapon    the SWAT parts on the carried Duke 556
//   acquire   a weapon straight into the inventory of Jason or Lucia
//
// The mod talks to it over the VISE event bus, nothing goes through the disk. Every request carries a number ("seq") and
// gets exactly one answer with the same number. The messages are described in docs/PLUGINS.md.
//
// Part of VCPDFR Community Edition (GPL-3.0). Based on leonida_fr_swat from Leonida Dispatch (Fritix) and on
// leonida_native from Leonida Patrol (Zockernext).
#include "message.hpp"
#include "own_body.hpp"
#include "game.hpp"

#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <Windows.h>

#include <chrono>
#include <cstdarg>
#include <cstdint>
#include <cstdio>
#include <deque>
#include <future>
#include <memory>
#include <string>
#include <string_view>
#include <system_error>
#include <vector>

namespace {

constexpr const char* kVersion = "1.0.0";
constexpr std::size_t kMaxAcquires = 8u;
constexpr std::uint32_t kNoSlot = 0xA1212100u; // SLOTID_NONE: the game picks the slot

struct Acquire {
    double seq = 0;
    vise::NativeHandle ped{};
    std::uint32_t item = 0u, ammo = 0u;
};

vise::Host g_host(nullptr);
vise_handle_t g_tick{};
std::vector<vise_handle_t> g_events;
std::deque<Acquire> g_acquires;
gear::SwatWeaponJob g_weapon{};
double g_weapon_seq = 0;

void logf(vise_log_level_t level, const char* format, ...)
{
    char line[256];
    va_list args;
    va_start(args, format);
    std::vsnprintf(line, sizeof(line), format, args);
    va_end(args);
    g_host.log(level, line);
}

// Deferred: an answer inside an event or a tick would run the mod's handler in the middle of our own work.
void answer(const char* event, const char* format, ...)
{
    char payload[224];
    va_list args;
    va_start(args, format);
    std::vsnprintf(payload, sizeof(payload), format, args);
    va_end(args);
    (void)g_host.emit_event(event, payload, VISE_EVENT_EMIT_DEFERRED);
}

// ---- uniform -----------------------------------------------------------------------------------------------
// "dst" is a copy of the player as they are now: the clothes go out, the ones of "src" (an officer) and the chosen
// "pieces" go in, the body stays the player's own (own_body.hpp). Walking the game's clothing catalogs takes 180 ms and
// more, so a second thread reads them and the tick puts the clothes on once it is done.

constexpr std::uint64_t kRemoveOutfitItem = 0x015459341C6A1F83ULL; // MISC::_REMOVE_OUTFIT_COLLECTION_ITEM
constexpr std::uint64_t kInsertOutfitItem = 0x702229C7017811F7ULL; // MISC::_INSERT_OUTFIT_COLLECTION_ITEM

struct UniformJob {
    double seq = 0;
    std::uint32_t dst = 0u;
    std::vector<gear::Piece> pieces;
    std::vector<gear::OutfitRead> read; // 0 the player's own clothes, 1 the copy, 2 the officer, then the pieces
    std::chrono::steady_clock::time_point asked{};
    std::future<void> done; // last: its destructor waits, the vectors above are still there then
};
std::unique_ptr<UniformJob> g_uniform;

void uniform_answer(double seq, const gear::BodyResult& result, double ms)
{
    answer("vcpdfr.gear.uniform.done", "{\"seq\":%.0f,\"ok\":%s,\"in\":%d,\"refused\":%d,\"out\":%d,\"ms\":%.1f}", seq,
           result.changed ? "true" : "false", result.in, result.refused, result.out, ms);
}

void start_uniform(const gear::Message& m)
{
    if (g_uniform) uniform_answer(g_uniform->seq, {}, 0.0); // a newer request replaces the one still being read
    g_uniform.reset();
    auto job = std::make_unique<UniformJob>();
    job->seq = m.number("seq");
    job->asked = std::chrono::steady_clock::now();
    job->dst = m.whole("dst");
    job->pieces = gear::parse_pieces(m.text("pieces"));
    std::vector<gear::OutfitRead>& read = job->read;
    read.resize(3);
    read[0].collection = m.whole("own");
    read[1].collection = job->dst;
    read[2].collection = m.whole("src");
    for (const gear::Piece& piece : job->pieces)
        if (piece.coll != 0u) {
            read.emplace_back();
            read.back().collection = piece.coll;
        }
    try {
        if (gear::game_ready()) job->done = std::async(std::launch::async, [&read]() noexcept { gear::read_outfits(read); });
    } catch (const std::system_error&) { // no thread to be had: answered with "ok": false below
    }
    g_uniform = std::move(job);
}

struct OutfitChanges {
    std::uint32_t dst;
    double seq;
    const std::vector<gear::OutfitRead>& read;

    bool insert(std::uint32_t item, std::uint32_t variant)
    {
        vise::NativeCall call{};
        return call.push_u32(dst) && call.push_u64((static_cast<std::uint64_t>(variant) << 32u) | item) &&
               g_host.invoke_native(kInsertOutfitItem, call) == VISE_OK && (call.return_u64() & 0xFFu) != 0u;
    }
    bool remove(std::uint32_t item)
    {
        vise::NativeCall call{};
        return call.push_u32(dst) && call.push_u32(item) && g_host.invoke_native(kRemoveOutfitItem, call) == VISE_OK &&
               (call.return_u64() & 0xFFu) != 0u;
    }
    bool piece(std::uint32_t coll, std::vector<gear::OutfitItem>& items)
    {
        for (std::size_t i = 3u; i < read.size(); ++i)
            if (read[i].collection == coll && read[i].ok) {
                items = read[i].items;
                return true;
            }
        return false;
    }
    bool now(std::vector<gear::OutfitItem>& items) { return gear::reread_outfit(dst, read, items); }
    void left_out(const gear::OutfitItem&) {} // normal: skin and rig items of the officer
    void refused(const gear::OutfitItem& it)
    {
        logf(VISE_LOG_WARN, "vcpdfr_gear: uniform %.0f: refused item %08X slot %08X", seq, it.item, it.slot);
    }
};

void finish_uniform()
{
    if (!g_uniform) return;
    const bool started = g_uniform->done.valid();
    if (started && g_uniform->done.wait_for(std::chrono::seconds(0)) != std::future_status::ready) return;
    const std::unique_ptr<UniformJob> job = std::move(g_uniform);
    const std::vector<gear::OutfitRead>& read = job->read;
    gear::BodyResult result;
    if (started && gear::game_ready() && job->dst != 0u && job->dst != read[0].collection) {
        OutfitChanges changes{job->dst, job->seq, read};
        result = gear::dress_own_body(read[0].items, read[1].items, read[2].items, job->pieces, changes);
    }
    const double ms = std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - job->asked).count();
    logf(result.changed ? VISE_LOG_INFO : VISE_LOG_WARN,
         "vcpdfr_gear: uniform %.0f %s: %d in, %d refused, %d out (items %u/%u/%u, %.0f ms)", job->seq,
         result.changed ? "ready" : "nothing changed", result.in, result.refused, result.out,
         static_cast<unsigned>(read[0].items.size()), static_cast<unsigned>(read[1].items.size()),
         static_cast<unsigned>(read[2].items.size()), ms);
    uniform_answer(job->seq, result, ms);
}

// ---- weapons -----------------------------------------------------------------------------------------------

void run_acquires()
{
    if (g_acquires.empty()) return;
    const Acquire a = g_acquires.front(); // one a tick: each is an inventory transaction
    g_acquires.pop_front();
    std::uint32_t result = 0xFFFFFFFFu;
    const bool ok = gear::game_ready() && gear::submit_acquire(a.ped, a.item, a.ammo, kNoSlot, result);
    logf(ok ? VISE_LOG_INFO : VISE_LOG_WARN, "vcpdfr_gear: acquire %.0f item %08X %s (result %u)", a.seq, a.item,
         ok ? "taken by the game" : "refused", result);
    answer("vcpdfr.gear.acquire.done", "{\"seq\":%.0f,\"ok\":%s}", a.seq, ok ? "true" : "false");
}

void weapon_answer(unsigned fitted)
{
    answer("vcpdfr.gear.weapon.done", "{\"seq\":%.0f,\"fitted\":%u,\"total\":8}", g_weapon_seq, fitted);
}

void run_weapon(double dt)
{
    if (!g_weapon.ped.valid()) return;
    const int result = gear::advance_swat_weapon(g_host, g_weapon, dt);
    if (result == 0) return;
    logf(result > 0 ? VISE_LOG_INFO : VISE_LOG_WARN, "vcpdfr_gear: weapon %.0f: %u of 8 parts verified", g_weapon_seq, g_weapon.fitted);
    weapon_answer(g_weapon.fitted);
    g_weapon = {};
}

// ---- event bus ---------------------------------------------------------------------------------------------
// Handlers only note what to do; everything that touches the game runs in the tick.

void on_ping(const gear::Message&)
{
    answer("vcpdfr.gear.pong", "{\"version\":\"%s\",\"game\":%s}", kVersion, gear::game_ready() ? "true" : "false");
}

void on_acquire(const gear::Message& m)
{
    const Acquire a{m.number("seq"), m.handle("ped"), m.hex("item"), m.whole("ammo")};
    if (!a.ped.valid() || a.item == 0u || g_acquires.size() >= kMaxAcquires) {
        logf(VISE_LOG_WARN, "vcpdfr_gear: acquire %.0f: %s", a.seq, g_acquires.size() >= kMaxAcquires ? "too many at once" : "bad request");
        answer("vcpdfr.gear.acquire.done", "{\"seq\":%.0f,\"ok\":false}", a.seq);
        return;
    }
    g_acquires.push_back(a);
}

void on_weapon(const gear::Message& m)
{
    if (g_weapon.ped.valid()) weapon_answer(g_weapon.fitted); // replaced
    g_weapon = {};
    g_weapon_seq = m.number("seq");
    g_weapon.ped = m.handle("ped");
    if (!g_weapon.ped.valid()) {
        logf(VISE_LOG_WARN, "vcpdfr_gear: weapon %.0f: bad request", g_weapon_seq);
        weapon_answer(0u);
    }
}

void on_weapon_cancel(const gear::Message&) { g_weapon = {}; }

struct Route {
    const char* event;
    void (*run)(const gear::Message&);
};
constexpr Route kRoutes[] = {
    {"vcpdfr.core.ping", on_ping},
    {"vcpdfr.gear.uniform", start_uniform},
    {"vcpdfr.gear.acquire", on_acquire},
    {"vcpdfr.gear.weapon", on_weapon},
    {"vcpdfr.gear.weapon.cancel", on_weapon_cancel},
};

void VISE_CALL on_event(void*, vise_str_view_t name, vise_str_view_t payload)
{
    const std::string_view event(name.data, name.len);
    for (const Route& route : kRoutes)
        if (event == route.event) {
            route.run(gear::Message(payload.len == 0u ? std::string_view{} : std::string_view(payload.data, payload.len)));
            return;
        }
}

void VISE_CALL on_tick(void*, double dt)
{
    if (!(dt >= 0.0 && dt <= 1.0)) dt = 0.0;
    finish_uniform();
    run_acquires();
    run_weapon(dt);
}

void disconnect()
{
    for (const vise_handle_t handle : g_events) (void)g_host.unsubscribe_event(handle);
    g_events.clear();
    (void)g_host.unregister_tick(g_tick);
    g_uniform.reset();
    g_acquires.clear();
    g_weapon = {};
}

} // namespace

VISE_PLUGIN_ENTRY(const vise_host_api_v1* host, vise_plugin_info_v1* info)
{
    const vise::Host api(host);
    if (const auto status = api.check(); status != VISE_OK) return status;
    if (g_host) return VISE_ERR_ALREADY_REGISTERED;
    if (const auto status = vise::fill_info(info, "vcpdfr_gear", kVersion, "VCPDFR Community Edition"); status != VISE_OK) return status;
    g_host = api;
    auto status = api.register_tick(on_tick, nullptr, &g_tick);
    for (const Route& route : kRoutes) {
        if (status != VISE_OK) break;
        vise_handle_t handle{};
        status = api.subscribe_event(route.event, on_event, nullptr, &handle);
        if (status == VISE_OK) g_events.push_back(handle);
    }
    if (status != VISE_OK) {
        disconnect();
        g_host = vise::Host(nullptr);
        return status;
    }
    logf(VISE_LOG_INFO, "vcpdfr_gear: %s loaded", kVersion);
    return VISE_OK;
}

VISE_PLUGIN_SHUTDOWN(const vise_host_api_v1* host)
{
    if (g_host.get() != host) return;
    disconnect();
    g_host.log(VISE_LOG_INFO, "vcpdfr_gear: shutdown");
    g_host = vise::Host(nullptr);
}
