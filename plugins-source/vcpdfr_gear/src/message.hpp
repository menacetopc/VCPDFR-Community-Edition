// Reads the flat JSON objects that Luau sends with vise.events.emit, and entity handles written as hex.
#pragma once

#include <vise.hpp>

#include <cstdint>
#include <cstdlib>
#include <cstring>
#include <string>
#include <string_view>

namespace gear {

class Message {
public:
    explicit Message(std::string_view json) : json_(json) {}

    // A string without its quotes, or the text of a number; empty when the key is missing. No escapes: our senders use none.
    [[nodiscard]] std::string text(const char* key) const
    {
        const std::string needle = std::string("\"") + key + "\"";
        for (auto at = json_.find(needle); at != std::string::npos; at = json_.find(needle, at + 1u)) {
            auto k = json_.find_first_not_of(" \t\r\n", at + needle.size());
            if (k == std::string::npos || json_[k] != ':') continue; // the word was a value, not a key
            k = json_.find_first_not_of(" \t\r\n", k + 1u);
            if (k == std::string::npos) return {};
            if (json_[k] == '"') {
                const auto end = json_.find('"', k + 1u);
                return end == std::string::npos ? std::string{} : json_.substr(k + 1u, end - k - 1u);
            }
            const auto end = json_.find_first_of(",} \t\r\n", k);
            return json_.substr(k, end == std::string::npos ? std::string::npos : end - k);
        }
        return {};
    }
    [[nodiscard]] double number(const char* key) const { return std::atof(text(key).c_str()); }
    // Outfit collections and counts: whole numbers of 32 bits, negative ones as the game stores them.
    [[nodiscard]] std::uint32_t whole(const char* key) const
    {
        return static_cast<std::uint32_t>(static_cast<std::int64_t>(number(key)));
    }
    [[nodiscard]] std::uint32_t hex(const char* key) const
    {
        return static_cast<std::uint32_t>(std::strtoul(text(key).c_str(), nullptr, 16));
    }
    // 32 hex digits = the 16 bytes of an entity handle, in memory order. Invalid when anything else is there.
    [[nodiscard]] vise::NativeHandle handle(const char* key) const
    {
        const std::string s = text(key);
        unsigned char b[16]{};
        if (s.size() != 32u || s.find_first_not_of("0123456789abcdefABCDEF") != std::string::npos) return {};
        for (std::size_t i = 0; i < 16u; ++i) b[i] = static_cast<unsigned char>(std::strtoul(s.substr(i * 2u, 2u).c_str(), nullptr, 16));
        vise::NativeHandle h{};
        std::memcpy(&h.lo, b, 8u);
        std::memcpy(&h.hi, b + 8, 8u);
        return h;
    }

private:
    std::string json_;
};

} // namespace gear
