//! The database on disk: SQLite, one table, one row for each entry. Only what changed is written, in one transaction,
//! so a crash leaves either the old or the new state and never half of it. A copy is made once a day.
use super::db::{Db, now_ms};
use rusqlite::{Connection, OpenFlags, params};
use serde_json::Value;
use std::path::{Path, PathBuf};

pub const NAME: &str = "vcpdfr.db";
const BACKUPS: usize = 3;
const DAY_MS: u64 = 24 * 60 * 60 * 1000;

pub struct File {
    db: Connection,
}

fn open(path: &Path) -> rusqlite::Result<Connection> {
    let db = Connection::open(path)?;
    db.busy_timeout(std::time::Duration::from_secs(2))?;
    db.pragma_update(None, "journal_mode", "TRUNCATE")?;
    db.pragma_update(None, "synchronous", "NORMAL")?;
    db.execute_batch(
        "CREATE TABLE IF NOT EXISTS entries (
            collection TEXT NOT NULL, id TEXT NOT NULL, value TEXT NOT NULL, changed INTEGER NOT NULL,
            PRIMARY KEY (collection, id)) WITHOUT ROWID;
         PRAGMA user_version = 1;",
    )?;
    Ok(db)
}

fn read(db: &Connection) -> rusqlite::Result<Db> {
    let sound: String = db.query_row("PRAGMA quick_check(1)", [], |r| r.get(0))?;
    if sound != "ok" {
        return Err(rusqlite::Error::InvalidQuery);
    }
    let mut out = Db::empty();
    let mut rows = db.prepare("SELECT collection, id, value FROM entries")?;
    let mut rows = rows.query([])?;
    while let Some(r) = rows.next()? {
        let (name, id, text): (String, String, String) = (r.get(0)?, r.get(1)?, r.get(2)?);
        if let Ok(value) = serde_json::from_str::<Value>(&text) {
            out.insert_loaded(&name, &id, value);
        }
    }
    Ok(out)
}

fn backups(folder: &Path) -> Vec<PathBuf> {
    let mut list: Vec<PathBuf> = std::fs::read_dir(folder.join("backup"))
        .into_iter()
        .flatten()
        .flatten()
        .map(|e| e.path())
        .filter(|p| p.extension().is_some_and(|e| e == "db"))
        .collect();
    list.sort(); // the time is in the name
    list
}

fn age_ms(path: &Path) -> u64 {
    let made = path.file_stem().and_then(|s| s.to_str()?.rsplit_once('-')?.1.parse::<u64>().ok()).unwrap_or(0);
    now_ms().saturating_sub(made)
}

impl File {
    /// Opens the database in this folder, or makes it. What had to be done to get there comes back as notes for the log.
    pub fn open(folder: &Path) -> Result<(File, Db, Vec<String>), String> {
        let path = folder.join(NAME);
        let mut notes = Vec::new();
        let fresh = !path.exists();
        let first = open(&path).and_then(|db| read(&db).map(|all| (db, all)));
        let (db, mut all) = match first {
            Ok(both) => both,
            Err(why) => {
                // kept beside the new one, nothing is thrown away
                let aside = folder.join(format!("vcpdfr-damaged-{}.db", now_ms()));
                std::fs::rename(&path, &aside).map_err(|e| format!("{why}; {e}"))?;
                notes.push(format!("database damaged ({why}), kept as {}", aside.file_name().unwrap_or_default().to_string_lossy()));
                let mut found = None;
                for copy in backups(folder).into_iter().rev() {
                    if std::fs::copy(&copy, &path).is_ok()
                        && let Ok(both) = open(&path).and_then(|db| read(&db).map(|all| (db, all)))
                    {
                        notes.push(format!("continued from the copy {}", copy.file_name().unwrap_or_default().to_string_lossy()));
                        found = Some(both);
                        break;
                    }
                    let _ = std::fs::remove_file(&path);
                }
                match found {
                    Some(both) => both,
                    None => open(&path).and_then(|db| read(&db).map(|all| (db, all))).map_err(|e| e.to_string())?,
                }
            }
        };
        // the text file of the first version, once
        let old = folder.join("data.json");
        if fresh && let Ok(text) = std::fs::read_to_string(&old) {
            if all.import(&text) {
                notes.push("data.json taken over into the database".into());
            }
            let _ = std::fs::rename(&old, folder.join("data-imported.json"));
        }
        Ok((File { db }, all, notes))
    }

    /// Entries as (collection, id, JSON text), None for one that is gone.
    pub fn write(&mut self, changes: &[(String, String, Option<String>)]) -> rusqlite::Result<()> {
        let t = self.db.transaction()?;
        {
            let mut put = t.prepare_cached("INSERT INTO entries VALUES (?1, ?2, ?3, ?4) ON CONFLICT (collection, id) DO UPDATE SET value = ?3, changed = ?4")?;
            let mut gone = t.prepare_cached("DELETE FROM entries WHERE collection = ?1 AND id = ?2")?;
            for (name, id, text) in changes {
                match text {
                    Some(text) => put.execute(params![name, id, text, now_ms() as i64])?,
                    None => gone.execute(params![name, id])?,
                };
            }
        }
        t.commit()
    }

    /// A copy beside it when the last one is older than a day; the newest three stay.
    pub fn back_up(&self, folder: &Path) -> Result<bool, String> {
        let list = backups(folder);
        if list.last().is_some_and(|p| age_ms(p) < DAY_MS) {
            return Ok(false);
        }
        std::fs::create_dir_all(folder.join("backup")).map_err(|e| e.to_string())?;
        let to = folder.join("backup").join(format!("vcpdfr-{}.db", now_ms()));
        self.db.execute("VACUUM INTO ?1", [to.to_string_lossy()]).map_err(|e| e.to_string())?;
        // a copy that cannot be read is none
        let good = Connection::open_with_flags(&to, OpenFlags::SQLITE_OPEN_READ_ONLY).and_then(|db| read(&db)).is_ok();
        if !good {
            let _ = std::fs::remove_file(&to);
            return Err("the copy could not be read".into());
        }
        for old in list.iter().take((list.len() + 1).saturating_sub(BACKUPS)) {
            let _ = std::fs::remove_file(old);
        }
        Ok(true)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use serde_json::json;

    fn folder(name: &str) -> PathBuf {
        let dir = std::env::temp_dir().join(format!("vcpdfr-db-{name}-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        std::fs::create_dir_all(&dir).unwrap();
        dir
    }
    fn put(db: &mut Db, id: &str, xp: u32) {
        assert!(db.message(&json!({ "op": "put", "into": "careers", "id": id, "value": { "xp": xp } })));
    }

    #[test]
    fn everything_is_there_again_after_a_restart() {
        let dir = folder("restart");
        let (mut file, mut db, notes) = File::open(&dir).unwrap();
        assert!(notes.is_empty());
        put(&mut db, "o1", 900);
        put(&mut db, "o2", 5);
        file.write(&db.take_changes()).unwrap();
        assert!(db.take_changes().is_empty());
        put(&mut db, "o1", 950);
        db.remove("careers", "o2");
        file.write(&db.take_changes()).unwrap();
        drop(file);
        let (_, db, _) = File::open(&dir).unwrap();
        assert_eq!(db.get("careers", "o1").unwrap()["xp"], 950);
        assert!(db.get("careers", "o2").is_none());
        std::fs::remove_dir_all(dir).unwrap();
    }

    #[test]
    fn a_damaged_file_is_kept_and_the_copy_goes_on() {
        let dir = folder("damaged");
        let (mut file, mut db, _) = File::open(&dir).unwrap();
        put(&mut db, "o1", 900);
        file.write(&db.take_changes()).unwrap();
        assert_eq!(file.back_up(&dir), Ok(true));
        assert_eq!(file.back_up(&dir), Ok(false), "one a day");
        drop(file);
        std::fs::write(dir.join(NAME), "this is no database, only a text that is long enough to be read as one by mistake, or so we hope").unwrap();
        let (_, db, notes) = File::open(&dir).unwrap();
        assert_eq!(notes.len(), 2, "{notes:?}");
        assert_eq!(db.get("careers", "o1").unwrap()["xp"], 900);
        assert!(std::fs::read_dir(&dir).unwrap().flatten().any(|e| e.file_name().to_string_lossy().starts_with("vcpdfr-damaged-")));
        std::fs::remove_dir_all(dir).unwrap();
    }

    #[test]
    fn only_the_newest_copies_stay() {
        let dir = folder("copies");
        std::fs::create_dir_all(dir.join("backup")).unwrap();
        for made in 1_000_000_000_001u64..=1_000_000_000_004 {
            std::fs::write(dir.join("backup").join(format!("vcpdfr-{made}.db")), "").unwrap();
        }
        let (file, _, _) = File::open(&dir).unwrap();
        assert_eq!(file.back_up(&dir), Ok(true));
        let names: Vec<String> = backups(&dir).iter().map(|p| p.file_name().unwrap().to_string_lossy().into_owned()).collect();
        assert_eq!((names.len(), &names[..2]), (3, &["vcpdfr-1000000000003.db".to_string(), "vcpdfr-1000000000004.db".to_string()][..]));
        drop(file);
        std::fs::remove_dir_all(dir).unwrap();
    }

    #[test]
    fn the_text_file_of_the_first_version_is_taken_over() {
        let dir = folder("import");
        std::fs::write(dir.join("data.json"), r#"{"people":{"Ana Ray":{"age":30}},"nonsense":{"x":1}}"#).unwrap();
        let (mut file, mut db, notes) = File::open(&dir).unwrap();
        assert_eq!(notes.len(), 1);
        file.write(&db.take_changes()).unwrap();
        drop(file);
        let (_, db, notes) = File::open(&dir).unwrap();
        assert!(notes.is_empty());
        assert_eq!(db.get("people", "Ana Ray").unwrap()["age"], 30);
        std::fs::remove_dir_all(dir).unwrap();
    }
}
