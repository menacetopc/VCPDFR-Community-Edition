-- Generated from locales/languages.json.
-- A catalog too long for one script continues in lang_<code>_2.
local function join(catalog: any, rest: any): any
    for key, value in rest do catalog.exact[key] = value end
    return catalog
end
return {
    { id = "fr", name = "Français", load = function() return join(require("vcpdfr/langues/lang_fr"), require("vcpdfr/langues/lang_fr_2")) end },
    { id = "en", name = "English", load = function() return join(require("vcpdfr/langues/lang_en"), require("vcpdfr/langues/lang_en_2")) end },
    { id = "es", name = "Español", load = function() return join(require("vcpdfr/langues/lang_es"), require("vcpdfr/langues/lang_es_2")) end },
    { id = "de", name = "Deutsch", load = function() return join(require("vcpdfr/langues/lang_de"), require("vcpdfr/langues/lang_de_2")) end },
    { id = "zh-CN", name = "简体中文", load = function() return join(require("vcpdfr/langues/lang_zh_cn"), require("vcpdfr/langues/lang_zh_cn_2")) end },
    { id = "ru", name = "Русский", load = function() return join(require("vcpdfr/langues/lang_ru"), require("vcpdfr/langues/lang_ru_2")) end },
    { id = "uk", name = "Українська", load = function() return join(require("vcpdfr/langues/lang_uk"), require("vcpdfr/langues/lang_uk_2")) end },
    { id = "tr", name = "Türkçe", load = function() return join(require("vcpdfr/langues/lang_tr"), require("vcpdfr/langues/lang_tr_2")) end },
}
