-- Les plugins dans le vrai script et le vrai VISE : chargement, attente dans une routine a part, erreur contenue.
-- tools/verifier.ps1 copie examples/plugins et tests/plugins dans lib/vcpdfr_plugins.
local T = require("vise_test")

T.test("plugins: trouves, demarres, et le service continue", function()
    T.fake("CAMERA::IS_SCREEN_FADED_IN", "b", true)
    T.fake("PLAYER::PLAYER_PED_ID", "h", 1)
    T.fake("ENTITY::DOES_ENTITY_EXIST", "b", true)
    T.fake("ENTITY::GET_ENTITY_COORDS", "v3", -1258, -1411, 5.8)
    T.fake("PAD::IS_CONTROL_PRESSED", "b", false)
    T.fake("MAP::BLIP_ADD_FOR_COORDS", "i32", 77)
    T.fake("MAP::DOES_BLIP_EXIST", "b", true)
    T.wait(3000)
    vise.events.emit("vcpdfr.core.pong", "plugins")
    vise.events.emit("vcpdfr.core.plugins.found", "Attente ExampleCallouts Panne")
    T.wait(2000)
    T.truthy(T.logged("plugin: Attente 2.0"), "charge")
    T.truthy(T.logged("[Attente] apres 200 ms"), "Initialize peut attendre")
    T.truthy(T.logged("[Attente] fibre true"), "attendre dans pcall")
    T.truthy(T.logged("plugin Panne: Initialize"), "l'erreur est nommee")
    T.truthy(T.logged("plugin: Example Callouts 1.0.0"), "l'exemple est charge")
end)

T.test("plugins: la prise de service arrive chez eux, l'appel de l'exemple est inscrit", function()
    T.wait(8000)
    for _, key in { "F6", "RETURN", "RETURN", "RETURN" } do
        T.press(key)
        T.wait(300)
    end
    T.wait(3000)
    T.truthy(T.logged("[Attente] service true"))
    T.truthy(T.logged("plugin callout: Stolen Delivery Van"))
end)
