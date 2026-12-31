//! The police computer (MDT) in the browser: a small web server in the game, fed by scripts/lib/vcpdfr/radio/mdt.luau.
//!
//! vcpdfr.core.mdt.start {port, serve} -> vcpdfr.core.mdt.db {careers} when the database is open (careers: departments in it),
//!                                    vcpdfr.core.mdt.up {port, address, pin} each time one of them changes. serve=false: no page
//! vcpdfr.core.mdt.restore           -> vcpdfr.core.mdt.career {id, key, value} for each saved value, then {done=true}
//! vcpdfr.core.mdt.put {op, ...}     one fact, see db.rs
//! vcpdfr.core.mdt.photo {id}        takes a picture, the entry "photos" says whether it worked
//! vcpdfr.core.mdt.open              opens the page in the player's browser
//! vcpdfr.core.mdt.watched {on}   <- somebody has the page open, or no longer
//! vcpdfr.core.mdt.do {n, id, value} <- an order from the page; the game checks it like a press on the radio
pub mod db;
pub mod file;
pub mod photo;
pub mod server;
use crate::common::*;
use crate::ffi::Host;
use serde_json::{Value, json};
use server::{Shared, lock};
use std::path::PathBuf;
use std::sync::Arc;
use std::sync::atomic::Ordering::SeqCst;
use std::thread::JoinHandle;
use std::time::{Duration, Instant};

#[derive(Default)]
pub struct State {
    shared: Option<Arc<Shared>>,
    threads: Vec<JoinHandle<()>>,
    folder: PathBuf,
    told: String,
    watched: bool,
    wait: f64,
    notes: Vec<String>,
    /// Departments in the database, told once.
    careers: Option<usize>,
    /// What the game asked back, a few each tick.
    back: Vec<String>,
}

const SAVE_EVERY: Duration = Duration::from_secs(2);

/// Saves in the background until the end, and once more then.
fn keep(shared: &Shared, mut file: file::File, folder: &std::path::Path, stop: &std::sync::atomic::AtomicBool) {
    let _ = file.back_up(folder);
    let mut last = Instant::now();
    loop {
        let end = stop.load(SeqCst);
        if end || last.elapsed() >= SAVE_EVERY {
            last = Instant::now();
            let changes = lock(&shared.db).take_changes();
            if !changes.is_empty() && file.write(&changes).is_err() {
                lock(&shared.db).give_back(changes); // the disk is full or busy: the next round tries again
            }
        }
        if end {
            return;
        }
        std::thread::sleep(Duration::from_millis(100));
    }
}

static STOP: std::sync::atomic::AtomicBool = std::sync::atomic::AtomicBool::new(false);

impl State {
    fn start(&mut self, port: u16, serve: bool) {
        if let Some(shared) = &self.shared {
            self.told.clear(); // the script was reloaded: tell it again
            self.careers = Some(lock(&shared.db).count("careers"));
            return;
        }
        let Some(scripts) = std::env::current_exe().ok().and_then(|exe| Some(exe.parent()?.join("scripts"))) else { return };
        self.folder = scripts.join("vcpdfr_mdt");
        let photos = self.folder.join("photos");
        if std::fs::create_dir_all(&photos).is_err() {
            self.notes.push("mdt: cannot create scripts\\vcpdfr_mdt".into());
            return;
        }
        let (file, db, notes) = match file::File::open(&self.folder) {
            Ok(open) => open,
            Err(why) => {
                self.notes.push(format!("database: cannot be opened: {why}"));
                return;
            }
        };
        self.notes.extend(notes);
        self.careers = Some(db.count("careers"));
        let shared = Shared::new(db, scripts.join("vcpdfr").join("items"), photos);
        STOP.store(false, SeqCst);
        let (a, b, folder) = (shared.clone(), shared.clone(), self.folder.clone());
        if serve {
            self.threads.push(std::thread::spawn(move || server::run(&a, port)));
        }
        self.threads.push(std::thread::spawn(move || keep(&b, file, &folder, &STOP)));
        self.shared = Some(shared);
    }

    fn photo(&mut self, id: &str) {
        let Some(shared) = self.shared.clone() else { return };
        if id.is_empty() || id.len() > 40 || !id.bytes().all(|b| b.is_ascii_alphanumeric()) {
            return;
        }
        let (id, folder) = (id.to_owned(), self.folder.join("photos"));
        self.threads.retain(|t| !t.is_finished());
        self.threads.push(std::thread::spawn(move || {
            let ok = photo::take(&folder.join(format!("{id}.jpg")));
            let mut db = lock(&shared.db);
            db.message(&json!({ "op": "put", "into": "photos", "id": id, "value": { "ok": ok } }));
            // files whose entry had to make room
            for old in std::fs::read_dir(&folder).into_iter().flatten().flatten() {
                let name = old.file_name().to_string_lossy().into_owned();
                if name.strip_suffix(".jpg").is_some_and(|n| db.get("photos", n).is_none()) {
                    let _ = std::fs::remove_file(old.path());
                }
            }
        }));
    }
}

#[cfg(windows)]
fn open_page(port: usize) {
    #[link(name = "shell32")]
    unsafe extern "system" {
        fn ShellExecuteW(window: *mut u8, verb: *const u16, file: *const u16, args: *const u16, folder: *const u16, show: i32) -> isize;
    }
    let wide = |s: &str| s.encode_utf16().chain([0]).collect::<Vec<u16>>();
    let (verb, page) = (wide("open"), wide(&format!("http://localhost:{port}/")));
    unsafe { ShellExecuteW(std::ptr::null_mut(), verb.as_ptr(), page.as_ptr(), std::ptr::null(), std::ptr::null(), 1) };
}
#[cfg(not(windows))]
fn open_page(_port: usize) {}

impl crate::Module for State {
    fn name(&self) -> &'static str {
        "mdt"
    }

    fn events(&self) -> &'static [&'static str] {
        &["vcpdfr.core.mdt.start", "vcpdfr.core.mdt.put", "vcpdfr.core.mdt.photo", "vcpdfr.core.mdt.open", "vcpdfr.core.mdt.restore"]
    }

    fn resolve(&mut self, _host: &Host) -> Result<(), &'static str> {
        Ok(()) // no natives
    }

    fn event(&mut self, host: &Host, name: &str, text: &str) {
        let value: Value = serde_json::from_str(text).unwrap_or(Value::Null);
        match name {
            "vcpdfr.core.mdt.start" => {
                let port = value["port"].as_u64().and_then(|p| u16::try_from(p).ok()).filter(|p| *p >= 1024).unwrap_or(8765);
                self.start(port, value["serve"] != false);
            }
            "vcpdfr.core.mdt.put" => {
                if let Some(shared) = &self.shared
                    && !lock(&shared.db).message(&value)
                {
                    log(host, &format!("vcpdfr_core: mdt: not understood: {}", text.chars().take(120).collect::<String>()));
                }
            }
            "vcpdfr.core.mdt.restore" => {
                if let Some(shared) = &self.shared {
                    let all = lock(&shared.db).careers();
                    self.back = std::iter::once(json!({ "done": true }).to_string())
                        .chain(all.into_iter().map(|(id, key, value)| json!({ "id": id, "key": key, "value": value }).to_string()))
                        .collect(); // taken from the end
                }
            }
            "vcpdfr.core.mdt.photo" => self.photo(value["id"].as_str().unwrap_or("")),
            "vcpdfr.core.mdt.open" => {
                if let Some(port) = self.shared.as_ref().map(|s| s.port.load(SeqCst)).filter(|p| *p != 0) {
                    self.threads.push(std::thread::spawn(move || open_page(port)));
                }
            }
            _ => {}
        }
    }

    fn tick(&mut self, host: &Host, dt: f64) {
        for note in self.notes.drain(..) {
            log(host, &format!("vcpdfr_core: {note}"));
        }
        let Some(shared) = &self.shared else { return };
        if let Some(n) = self.careers.take() {
            send(host, "vcpdfr.core.mdt.db", &json!({ "careers": n }).to_string());
        }
        for _ in 0..4 {
            if let Some(text) = self.back.pop() {
                send(host, "vcpdfr.core.mdt.career", &text);
            }
        }
        if let Some(order) = lock(&shared.orders).pop_front() {
            send(host, "vcpdfr.core.mdt.do", &order);
        }
        self.wait -= dt;
        if self.wait > 0.0 {
            return;
        }
        self.wait = 0.5;
        let port = shared.port.load(SeqCst);
        if port != 0 {
            let lan = shared.lan.load(SeqCst);
            let address = if lan { server::lan_address().map(|ip| format!("{ip}:{port}")) } else { None };
            let news = json!({ "port": port, "address": address.unwrap_or_default(), "pin": if lan { shared.pin() } else { String::new() } }).to_string();
            if news != self.told {
                send(host, "vcpdfr.core.mdt.up", &news);
                self.told = news;
            }
        }
        let watched = shared.watched();
        if watched != self.watched {
            self.watched = watched;
            send(host, "vcpdfr.core.mdt.watched", if watched { "{\"on\":true}" } else { "{\"on\":false}" });
        }
    }
}

impl Drop for State {
    /// The threads must be gone before the plugin is unloaded.
    fn drop(&mut self) {
        if let Some(shared) = self.shared.take() {
            shared.halt();
            STOP.store(true, SeqCst);
        }
        for t in self.threads.drain(..) {
            let _ = t.join();
        }
    }
}
