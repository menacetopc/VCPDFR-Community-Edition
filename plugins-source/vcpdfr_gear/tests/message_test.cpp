// Offline test of the event payloads (src/message.hpp).
#include "../src/message.hpp"

#include <cstdio>

int main()
{
    int bad = 0;
    const auto check = [&bad](bool ok, const char* what) {
        if (!ok) ++bad;
        std::printf("%s %s\n", ok ? "ok    " : "FAILED", what);
    };
    const gear::Message m(R"({"dst": 4294901761,"seq":12.0 ,"pieces":"14:9925C067,1;0:2","own":-65535,"item":"298D4E30","ped":"0102030405060708090a0b0c0D0E0F10","word":"seq"})");
    check(m.number("seq") == 12.0, "number, also when the word is a value elsewhere");
    check(m.whole("dst") == 4294901761u && m.whole("own") == 4294901761u, "collections, signed or not");
    check(m.text("pieces") == "14:9925C067,1;0:2", "text with separators inside");
    check(m.hex("item") == 0x298D4E30u, "hex number");
    check(m.handle("ped").lo == 0x0807060504030201ull && m.handle("ped").hi == 0x100f0e0d0c0b0a09ull, "entity handle");
    check(m.text("none").empty() && m.number("none") == 0.0 && !m.handle("item").valid(), "missing or too short");
    check(gear::Message("").text("a").empty() && gear::Message("{\"a\":\"x").text("a").empty() && gear::Message("{\"a\"").text("a").empty(), "cut off");
    return bad == 0 ? 0 : 1;
}
