// A ping with a missing native, ping -> pong, a whole teleport, bad input, cancel.
mod common;
use common::*;
use vcpdfr_core::teleport;

#[test]
fn teleport_round() {
    set_missing(Some("ENTITY::DOES_ENTITY_EXIST"));
    let host = load();
    let send = |name: &str, body: &str| host.send(name, body);
    let run = |dt| host.run(dt);
    let take = take_calls;

    // a missing native: logged once, module not reported, its events ignored
    // other modules show up in the log and the pong too: only check what is teleport's
    let missing = "vcpdfr_core: native not found: ENTITY::DOES_ENTITY_EXIST";
    send("vcpdfr.core.ping", "");
    assert!(seen().iter().any(|l| l == missing));
    send("vcpdfr.core.ping", "");
    send("vcpdfr.core.tp", "\"0100000000000000020000000000000a 1 2 3 4\"");
    run(0.1);
    assert!(take().is_empty());
    let lines = seen();
    assert!(!lines.iter().any(|l| l == missing || l.contains("teleport")), "{lines:?}");
    set_missing(None);

    send("vcpdfr.core.ping", "");
    let job = "\"0100000000000000020000000000000a 1.5 -2.0 3.0 1000\"";
    let ent = [1u64, 0x0a00_0000_0000_0002];
    send("vcpdfr.core.tp", job);
    assert!(take().is_empty(), "natives only on the tick");
    run(0.1);
    // never number literals: the hashes depend on which other modules resolve first
    let exists = hash("ENTITY::DOES_ENTITY_EXIST");
    let collision = hash("STREAMING::REQUEST_COLLISION_AT_COORD");
    let coords = hash("ENTITY::SET_ENTITY_COORDS_NO_OFFSET");
    let freeze = hash("ENTITY::FREEZE_ENTITY_POSITION");
    let xy = u64::from(1.5f32.to_bits()) | u64::from((-2.0f32).to_bits()) << 32;
    let z = u64::from(3.0f32.to_bits());
    assert_eq!(take(), [
        (exists, ent.to_vec()),
        (collision, vec![xy, z]),
        (coords, vec![ent[0], ent[1], xy, z, 0, 0, 0, 0]),
        (freeze, vec![ent[0], ent[1], 1]),
    ]);
    run(0.5);
    assert_eq!(take().len(), 2); // still holding: exists, collision
    run(0.6);
    assert_eq!(take().last().unwrap(), &(freeze, vec![ent[0], ent[1], 0]));
    run(0.1);
    assert!(take().is_empty());

    send("vcpdfr.core.tp", job);
    send("vcpdfr.core.tp.cancel", "\"\"");
    run(0.1);
    assert!(take().is_empty());
    send("vcpdfr.core.tp", "\"nonsense\"");
    for bad in ["", "zz 1 2 3 4", "0100000000000000020000000000000a nan 0 0 10", "00000000000000000000000000000000 1 2 3 4"] {
        assert!(teleport::parse(bad).is_none(), "{bad}");
    }
    host.shutdown();
    let lines = seen();
    assert!(lines.iter().any(|l| l.starts_with("vcpdfr.core.pong") && l.contains("teleport")));
    let own: Vec<&String> = lines.iter().filter(|l| l.starts_with("vcpdfr_core: ") && (l.contains("teleport") || l.ends_with("shutdown"))).collect();
    assert_eq!(own, ["vcpdfr_core: teleport done", "vcpdfr_core: bad teleport request ignored", "vcpdfr_core: shutdown"]);
}
