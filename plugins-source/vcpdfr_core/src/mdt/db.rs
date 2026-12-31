//! The files of the police computer: people, cars, cases, evidence, calls, reports, and the careers in the
//! departments. Kept in memory here, file.rs brings the changes to the disk.
//! The game writes facts, the browser writes reports. Every change gets a number, so a browser asks only for what is new.
use serde_json::{Map, Value, json};
use std::collections::{HashMap, HashSet};

/// Written by the game, with the most entries each may have; the ones untouched for longest go first.
pub const FROM_GAME: &[(&str, usize)] =
    &[("people", 600), ("cars", 600), ("cases", 400), ("evidence", 1500), ("calls", 400), ("log", 1200), ("shifts", 400), ("photos", 200), ("departments", 40), ("careers", 40)];
/// Written in the browser; never thrown away, but full at some point.
pub const FROM_BROWSER: &[(&str, usize)] = &[("reports", 3000), ("notes", 500), ("layouts", 60)];
/// Copies of the career for the game alone, no browser gets them.
const PRIVATE: &str = "careers";
/// The longest list inside one entry, such as the history of a person.
const LIST: usize = 60;
/// One entry of the browser as JSON text.
pub const ENTRY_BYTES: usize = 40_000;

pub fn now_ms() -> u64 {
    std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map_or(0, |d| d.as_millis() as u64)
}

pub fn good_id(id: &str) -> bool {
    !id.is_empty() && id.len() <= 80 && !id.chars().any(char::is_control)
}

#[derive(Default)]
pub struct Db {
    /// "collection" -> "id" -> entry
    all: HashMap<String, Map<String, Value>>,
    /// "collection\nid" -> number of the last change
    changed: HashMap<String, u64>,
    /// What is true right now, not saved: state, units, pages of the radio
    live: Map<String, Value>,
    live_changed: HashMap<String, u64>,
    parts: HashMap<String, Vec<Value>>,
    pub rev: u64,
    /// (collection, id) of what is not on the disk yet
    unsaved: HashSet<(String, String)>,
}

fn limit(of: &[(&str, usize)], name: &str) -> Option<usize> {
    of.iter().find(|(n, _)| *n == name).map(|(_, most)| *most)
}

impl Db {
    pub fn empty() -> Db {
        Db { rev: 1, ..Db::default() }
    }

    /// From the disk: nothing to save again. Collections nobody knows any more are left out.
    pub fn insert_loaded(&mut self, name: &str, id: &str, value: Value) {
        if limit(FROM_GAME, name).or(limit(FROM_BROWSER, name)).is_some() && value.is_object() {
            self.changed.insert(format!("{name}\n{id}"), 1);
            self.all.entry(name.to_owned()).or_default().insert(id.to_owned(), value);
        }
    }

    /// The text file of the first version.
    pub fn import(&mut self, text: &str) -> bool {
        let Ok(Value::Object(file)) = serde_json::from_str::<Value>(text) else { return false };
        for (name, entries) in file {
            if let Value::Object(entries) = entries {
                for (id, value) in entries {
                    self.insert_loaded(&name, &id, value);
                    if self.get(&name, &id).is_some() {
                        self.unsaved.insert((name.clone(), id));
                    }
                }
            }
        }
        true
    }

    /// What file.rs has to write. None: the entry is gone.
    pub fn take_changes(&mut self) -> Vec<(String, String, Option<String>)> {
        let list = std::mem::take(&mut self.unsaved);
        list.into_iter()
            .map(|(name, id)| {
                let text = self.get(&name, &id).map(Value::to_string);
                (name, id, text)
            })
            .collect()
    }

    /// The disk did not take them: once more later.
    pub fn give_back(&mut self, changes: Vec<(String, String, Option<String>)>) {
        self.unsaved.extend(changes.into_iter().map(|(name, id, _)| (name, id)));
    }

    /// The careers for a game that has lost its own: (department, field, value)
    pub fn careers(&self) -> Vec<(String, String, Value)> {
        let mut out = Vec::new();
        for (id, entry) in self.all.get(PRIVATE).into_iter().flatten() {
            for (key, value) in entry.as_object().into_iter().flatten() {
                if key != "created" && key != "changed" {
                    out.push((id.clone(), key.clone(), value.clone()));
                }
            }
        }
        out
    }

    fn touch(&mut self, name: &str, id: &str) {
        self.rev += 1;
        self.changed.insert(format!("{name}\n{id}"), self.rev);
        self.unsaved.insert((name.to_owned(), id.to_owned()));
    }

    pub fn get(&self, name: &str, id: &str) -> Option<&Value> {
        self.all.get(name)?.get(id)
    }

    pub fn count(&self, name: &str) -> usize {
        self.all.get(name).map_or(0, Map::len)
    }

    /// Fields of `value` go into the entry, null takes one out.
    fn merge(&mut self, name: &str, id: &str, value: Map<String, Value>) {
        let entries = self.all.entry(name.to_owned()).or_default();
        let entry = entries.entry(id.to_owned()).or_insert_with(|| json!({ "created": now_ms() }));
        if let Value::Object(entry) = entry {
            for (key, v) in value {
                if v.is_null() {
                    entry.remove(&key);
                } else {
                    entry.insert(key, v);
                }
            }
            entry.insert("changed".into(), now_ms().into());
        }
        self.touch(name, id);
    }

    fn trim(&mut self, name: &str, most: usize) {
        while self.count(name) > most {
            let Some(entries) = self.all.get(name) else { return };
            let oldest = entries.iter().min_by_key(|(_, v)| v["changed"].as_u64().unwrap_or(0)).map(|(id, _)| id.clone());
            let Some(id) = oldest else { return };
            self.remove(name, &id);
        }
    }

    pub fn remove(&mut self, name: &str, id: &str) -> bool {
        let gone = self.all.get_mut(name).is_some_and(|entries| entries.remove(id).is_some());
        if gone {
            self.touch(name, id); // the browsers hear about it, `since` sends null
        }
        gone
    }

    /// One message of the game. false: not understood.
    /// {op="live", key, value} · {op="list", key, part, of, value={...}} · {op="put", into, id, value} · {op="add", into, id, list, value} · {op="drop", into, id}
    pub fn message(&mut self, m: &Value) -> bool {
        let word = |key: &str| m[key].as_str().unwrap_or("");
        match word("op") {
            "live" => {
                let key = word("key");
                if !good_id(key) {
                    return false;
                }
                self.set_live(key, m["value"].clone());
                true
            }
            "list" => {
                let (key, part, of) = (word("key"), m["part"].as_u64().unwrap_or(0), m["of"].as_u64().unwrap_or(0));
                if !good_id(key) || part == 0 || part > of || of > 60 {
                    return false;
                }
                let parts = self.parts.entry(key.to_owned()).or_default();
                if part == 1 {
                    parts.clear();
                }
                if let Value::Array(rows) = &m["value"] {
                    parts.extend(rows.iter().cloned());
                }
                if part == of {
                    let whole = Value::Array(self.parts.remove(key).unwrap_or_default());
                    self.set_live(key, whole);
                }
                true
            }
            "drop" => {
                let (name, id) = (word("into").to_owned(), word("id").to_owned());
                limit(FROM_GAME, &name).is_some() && {
                    self.remove(&name, &id);
                    true
                }
            }
            "put" | "add" => {
                let (name, id) = (word("into").to_owned(), word("id").to_owned());
                let Some(most) = limit(FROM_GAME, &name) else { return false };
                if !good_id(&id) {
                    return false;
                }
                if word("op") == "put" {
                    let Value::Object(value) = &m["value"] else { return false };
                    self.merge(&name, &id, value.clone());
                } else {
                    let list = word("list");
                    if !good_id(list) {
                        return false;
                    }
                    let mut now = self.get(&name, &id).and_then(|e| e[list].as_array().cloned()).unwrap_or_default();
                    let mut value = m["value"].clone();
                    if let Value::Object(v) = &mut value {
                        v.insert("t".into(), now_ms().into());
                    }
                    now.push(value);
                    if now.len() > LIST {
                        now.drain(..now.len() - LIST);
                    }
                    self.merge(&name, &id, Map::from_iter([(list.to_owned(), Value::Array(now))]));
                }
                self.trim(&name, most);
                true
            }
            _ => false,
        }
    }

    pub fn set_live(&mut self, key: &str, value: Value) {
        if self.live.get(key) != Some(&value) {
            self.rev += 1;
            self.live_changed.insert(key.to_owned(), self.rev);
            self.live.insert(key.to_owned(), value);
        }
    }

    /// An entry written in the browser. Err is a word the page translates.
    pub fn save(&mut self, name: &str, id: &str, value: Value) -> Result<(), &'static str> {
        let most = limit(FROM_BROWSER, name).ok_or("not_allowed")?;
        let Value::Object(mut value) = value else { return Err("bad_entry") };
        if !good_id(id) || value.values().any(Value::is_null) {
            return Err("bad_entry");
        }
        if Value::Object(value.clone()).to_string().len() > ENTRY_BYTES {
            return Err("too_long");
        }
        let created = self.get(name, id).map(|e| e["created"].clone());
        if created.is_none() && self.count(name) >= most {
            return Err("full");
        }
        value.insert("created".into(), created.unwrap_or_else(|| now_ms().into()));
        value.insert("changed".into(), now_ms().into());
        self.all.entry(name.to_owned()).or_default().insert(id.to_owned(), Value::Object(value));
        self.touch(name, id);
        Ok(())
    }

    pub fn delete(&mut self, name: &str, id: &str) -> Result<(), &'static str> {
        limit(FROM_BROWSER, name).ok_or("not_allowed")?;
        if self.remove(name, id) { Ok(()) } else { Err("not_found") }
    }

    /// Everything that changed after `rev`: { rev, live: {...}, entries: [[collection, id, entry or null], ...] }
    pub fn since(&self, rev: u64) -> Value {
        let live: Map<String, Value> =
            self.live.iter().filter(|(key, _)| self.live_changed.get(*key).is_some_and(|c| *c > rev)).map(|(k, v)| (k.clone(), v.clone())).collect();
        let mut entries = Vec::new();
        for (key, _) in self.changed.iter().filter(|(_, c)| **c > rev) {
            if let Some((name, id)) = key.split_once('\n')
                && name != PRIVATE
            {
                let entry = self.get(name, id).cloned().unwrap_or(Value::Null);
                if !(entry.is_null() && rev == 0) {
                    entries.push(json!([name, id, entry]));
                }
            }
        }
        json!({ "rev": self.rev, "live": live, "entries": entries })
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn put(db: &mut Db, into: &str, id: &str, value: Value) -> bool {
        db.message(&json!({ "op": "put", "into": into, "id": id, "value": value }))
    }

    #[test]
    fn facts_are_merged_and_only_news_is_sent() {
        let mut db = Db::default();
        assert!(put(&mut db, "people", "Ana Ray", json!({ "age": 30, "warrant": true })));
        let rev = db.rev;
        assert!(put(&mut db, "people", "Ana Ray", json!({ "warrant": null, "license": "Valid" })));
        assert!(db.message(&json!({ "op": "add", "into": "people", "id": "Ana Ray", "list": "history", "value": { "text": "x" } })));
        let entry = db.get("people", "Ana Ray").unwrap();
        assert_eq!((entry["age"].as_u64(), entry["license"].as_str(), entry.get("warrant")), (Some(30), Some("Valid"), None));
        assert!(entry["history"][0]["t"].as_u64().unwrap() > 0);
        assert_eq!(db.since(rev)["entries"].as_array().unwrap().len(), 1);
        assert_eq!(db.since(db.rev)["entries"].as_array().unwrap().len(), 0);
        assert!(db.message(&json!({ "op": "drop", "into": "people", "id": "Ana Ray" })));
        assert!(db.get("people", "Ana Ray").is_none());
        assert!(!db.message(&json!({ "op": "drop", "into": "reports", "id": "r1" })), "what the player wrote stays");
    }

    #[test]
    fn the_oldest_goes_when_a_collection_is_full() {
        let mut db = Db::default();
        for i in 0..405 {
            put(&mut db, "shifts", &format!("s{i}"), json!({ "xp": i }));
            if let Some(Value::Object(e)) = db.all.get_mut("shifts").and_then(|s| s.get_mut(&format!("s{i}"))) {
                e.insert("changed".into(), json!(i));
            }
        }
        assert_eq!(db.count("shifts"), 400);
        assert!(db.get("shifts", "s404").is_some());
        assert!(db.get("shifts", "s0").is_none());
    }

    #[test]
    fn the_browser_only_writes_what_is_its_own() {
        let mut db = Db::default();
        assert_eq!(db.save("cases", "c1", json!({})), Err("not_allowed"));
        assert_eq!(db.save("reports", "", json!({})), Err("bad_entry"));
        assert_eq!(db.save("reports", "r1", json!([1])), Err("bad_entry"));
        assert_eq!(db.save("reports", "r1", json!({ "text": "x".repeat(ENTRY_BYTES) })), Err("too_long"));
        assert_eq!(db.save("reports", "r1", json!({ "text": "x" })), Ok(()));
        let created = db.get("reports", "r1").unwrap()["created"].clone();
        assert_eq!(db.save("reports", "r1", json!({ "text": "y", "created": 1 })), Ok(()));
        assert_eq!(db.get("reports", "r1").unwrap()["created"], created);
        let rev = db.rev;
        assert_eq!(db.delete("reports", "r1"), Ok(()));
        assert_eq!(db.since(rev)["entries"][0], json!(["reports", "r1", null]));
        assert_eq!(db.delete("cases", "c1"), Err("not_allowed"));
        assert!(!put(&mut db, "reports", "r2", json!({})), "the game does not write reports");
    }

    #[test]
    fn long_lists_come_in_parts() {
        let mut db = Db::default();
        let part = |n: u64, rows: Value| json!({ "op": "list", "key": "page:missions", "part": n, "of": 2, "value": rows });
        assert!(db.message(&part(1, json!([1, 2]))));
        assert!(db.live.is_empty());
        assert!(db.message(&part(2, json!([3]))));
        assert_eq!(db.live["page:missions"], json!([1, 2, 3]));
        assert!(db.message(&json!({ "op": "list", "key": "units", "part": 1, "of": 1, "value": {} })), "Luau writes an empty list as {{}}");
        assert_eq!(db.live["units"], json!([]));
        assert!(!db.message(&part(3, json!([]))));
    }

    #[test]
    fn careers_are_for_the_game_only() {
        let mut db = Db::empty();
        assert!(put(&mut db, "careers", "o1", json!({ "xp": { "v": 900 } })));
        assert_eq!(db.since(0)["entries"], json!([]));
        assert_eq!(db.careers(), [("o1".to_string(), "xp".to_string(), json!({ "v": 900 }))]);
        assert_eq!(db.save("careers", "o1", json!({})), Err("not_allowed"));
        assert_eq!(db.take_changes().len(), 1);
    }
}
