//! The web server of the police computer. Plain HTTP on this PC only; the player can open it to the home network, then
//! every other device needs the PIN shown on the PC.
//! Safety: no names in the Host header (DNS rebinding), a header of our own on every order (other web pages cannot send it),
//! only addresses of the home network, a few connections at a time, everything with a size and a time limit.
use super::db::{Db, now_ms};
use serde_json::{Value, json};
use std::collections::VecDeque;
use std::io::{Read, Write};
use std::net::{IpAddr, Ipv4Addr, TcpListener, TcpStream, UdpSocket};
use std::path::PathBuf;
use std::sync::atomic::{AtomicBool, AtomicUsize, Ordering::SeqCst};
use std::sync::{Arc, Mutex, MutexGuard};
use std::time::{Duration, Instant};

const HEAD_BYTES: usize = 16 * 1024;
const BODY_BYTES: usize = 64 * 1024;
const CONNECTIONS: usize = 24;
const LIMIT: Duration = Duration::from_secs(2);
/// Orders of the browser waiting for the game.
const ORDERS: usize = 40;
const PAGE: &[(&str, &str, &[u8])] = &[
    ("/", "text/html; charset=utf-8", include_bytes!("../../web/index.html")),
    ("/app.js", "text/javascript; charset=utf-8", include_bytes!("../../web/app.js")),
    ("/reports.js", "text/javascript; charset=utf-8", include_bytes!("../../web/reports.js")),
    ("/map.js", "text/javascript; charset=utf-8", include_bytes!("../../web/map.js")),
    ("/lang.js", "text/javascript; charset=utf-8", include_bytes!("../../web/lang.js")),
    ("/style.css", "text/css; charset=utf-8", include_bytes!("../../web/style.css")),
];

#[derive(Default)]
struct Login {
    pin: String,
    token: String,
    wrong: u32,
    locked: Option<Instant>,
}

pub struct Shared {
    pub db: Mutex<Db>,
    /// JSON texts for vcpdfr.core.mdt.do
    pub orders: Mutex<VecDeque<String>>,
    pub lan: AtomicBool,
    pub port: AtomicUsize,
    stop: AtomicBool,
    open: AtomicUsize,
    last: Mutex<Option<Instant>>,
    login: Mutex<Login>,
    /// scripts\vcpdfr\items and scripts\vcpdfr_mdt\photos
    items: PathBuf,
    photos: PathBuf,
    /// Another start of the game: the browsers forget what they know.
    boot: String,
}

pub fn lock<T>(m: &Mutex<T>) -> MutexGuard<'_, T> {
    m.lock().unwrap_or_else(|poisoned| poisoned.into_inner())
}

fn random<const N: usize>() -> [u8; N] {
    let mut bytes = [0u8; N];
    getrandom::fill(&mut bytes).expect("random numbers of the system");
    bytes
}

fn hex(bytes: &[u8]) -> String {
    bytes.iter().map(|b| format!("{b:02x}")).collect()
}

/// This PC in the home network. Nothing is sent: a UDP socket only picks its way.
pub fn lan_address() -> Option<Ipv4Addr> {
    let socket = UdpSocket::bind("0.0.0.0:0").ok()?;
    socket.connect("192.0.2.1:9").ok()?;
    match socket.local_addr().ok()?.ip() {
        IpAddr::V4(ip) if ip.is_private() => Some(ip),
        _ => None,
    }
}

impl Shared {
    pub fn new(db: Db, items: PathBuf, photos: PathBuf) -> Arc<Shared> {
        let number = u32::from_le_bytes(random()) % 1_000_000;
        Arc::new(Shared {
            db: Mutex::new(db),
            orders: Mutex::default(),
            lan: AtomicBool::new(false),
            port: AtomicUsize::new(0),
            stop: AtomicBool::new(false),
            open: AtomicUsize::new(0),
            last: Mutex::default(),
            login: Mutex::new(Login { pin: format!("{number:06}"), token: hex(&random::<16>()), ..Login::default() }),
            items,
            photos,
            boot: hex(&random::<6>()),
        })
    }

    pub fn pin(&self) -> String {
        lock(&self.login).pin.clone()
    }

    /// Somebody has the page open.
    pub fn watched(&self) -> bool {
        lock(&self.last).is_some_and(|t| t.elapsed() < Duration::from_secs(6))
    }

    pub fn halt(&self) {
        self.stop.store(true, SeqCst);
    }

    /// Is this order fine, and which? For the game it is a number, a word and a value.
    fn order(&self, body: &Value, local: bool) -> Result<Value, &'static str> {
        let id = body["id"].as_str().filter(|id| super::db::good_id(id)).ok_or("bad_entry")?;
        if id == "lan" {
            if !local {
                return Err("not_allowed");
            }
            self.lan.store(body["value"] == true, SeqCst);
            return Ok(json!({ "ok": true }));
        }
        let n = u32::from_le_bytes(random()) & 0x7fff_ffff;
        let text = json!({ "n": n, "id": id, "value": body["value"], "page": body["page"] }).to_string();
        let mut orders = lock(&self.orders);
        if text.len() > 1500 {
            return Err("too_long");
        }
        if orders.len() >= ORDERS {
            return Err("busy");
        }
        orders.push_back(text);
        Ok(json!({ "ok": true, "n": n }))
    }

    fn log_in(&self, pin: &str) -> Result<String, &'static str> {
        let mut login = lock(&self.login);
        if login.locked.is_some_and(|t| t.elapsed() < Duration::from_secs(60)) {
            return Err("locked");
        }
        if pin == login.pin {
            login.wrong = 0;
            return Ok(login.token.clone());
        }
        login.wrong += 1;
        if login.wrong >= 5 {
            (login.wrong, login.locked) = (0, Some(Instant::now()));
        }
        Err("wrong_pin")
    }
}

pub struct Request {
    pub method: String,
    pub path: String,
    pub query: String,
    pub headers: Vec<(String, String)>,
    pub body: Vec<u8>,
}

impl Request {
    fn header(&self, name: &str) -> &str {
        self.headers.iter().find(|(n, _)| n.eq_ignore_ascii_case(name)).map_or("", |(_, v)| v)
    }
}

pub struct Answer {
    pub code: u16,
    pub kind: &'static str,
    pub body: Vec<u8>,
    pub cookie: Option<String>,
    keep: bool,
}

fn json_answer(code: u16, value: &Value) -> Answer {
    Answer { code, kind: "application/json", body: value.to_string().into_bytes(), cookie: None, keep: false }
}
fn refuse(code: u16, why: &str) -> Answer {
    json_answer(code, &json!({ "ok": false, "why": why }))
}

fn home(ip: IpAddr) -> bool {
    match ip {
        IpAddr::V4(ip) => ip.is_loopback() || ip.is_private() || ip.is_link_local(),
        IpAddr::V6(ip) => ip.is_loopback(),
    }
}

/// "localhost:8765" or an address of the home network. A name would let a web page elsewhere pose as this one.
fn good_host(host: &str) -> bool {
    let name = host.rsplit_once(':').map_or(host, |(name, port)| if port.bytes().all(|b| b.is_ascii_digit()) { name } else { host });
    name == "localhost" || name == "[::1]" || name.parse::<Ipv4Addr>().is_ok_and(|ip| home(IpAddr::V4(ip)))
}

/// One picture by its plain name, nothing that leads out of the folder.
fn picture(folder: &std::path::Path, name: &str, end: &str, kind: &'static str) -> Answer {
    let plain = name.strip_suffix(end).is_some_and(|n| !n.is_empty() && n.len() < 60 && n.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'_' || b == b'-'));
    match plain.then(|| std::fs::read(folder.join(name))) {
        Some(Ok(body)) => Answer { code: 200, kind, body, cookie: None, keep: true },
        _ => refuse(404, "not_found"),
    }
}

pub fn answer(shared: &Shared, peer: IpAddr, r: &Request) -> Answer {
    let local = peer.is_loopback();
    if !home(peer) || (!local && !shared.lan.load(SeqCst)) || !good_host(r.header("host")) {
        return refuse(403, "not_allowed");
    }
    let get = r.method == "GET";
    if !get && (r.method != "POST" || r.header("x-vcpdfr") != "1") {
        return refuse(403, "not_allowed");
    }
    if let (true, Some((_, kind, body))) = (get, PAGE.iter().find(|(path, _, _)| *path == r.path)) {
        return Answer { code: 200, kind, body: body.to_vec(), cookie: None, keep: false };
    }
    let body: Value = if get { Value::Null } else { serde_json::from_slice(&r.body).unwrap_or(Value::Null) };
    if !get && r.path == "/api/login" {
        return match shared.log_in(body["pin"].as_str().unwrap_or("")) {
            Ok(token) => Answer { cookie: Some(token), ..json_answer(200, &json!({ "ok": true })) },
            Err(why) => refuse(401, why),
        };
    }
    let token = lock(&shared.login).token.clone();
    if !local && !r.header("cookie").split(';').any(|c| c.trim().strip_prefix("vcpdfr=") == Some(&token)) {
        return refuse(401, "pin");
    }
    let done = |result: Result<(), &'static str>| match result {
        Ok(()) => json_answer(200, &json!({ "ok": true })),
        Err(why) => refuse(400, why),
    };
    let (into, id) = (body["into"].as_str().unwrap_or(""), body["id"].as_str().unwrap_or(""));
    match (get, r.path.as_str()) {
        (true, "/api/news") => {
            *lock(&shared.last) = Some(Instant::now());
            let ask = |key: &str| r.query.split('&').find_map(|p| p.strip_prefix(key)?.strip_prefix('='));
            let rev = if ask("boot") == Some(&shared.boot) { ask("rev").and_then(|v| v.parse().ok()).unwrap_or(0) } else { 0 };
            let mut news = lock(&shared.db).since(rev);
            news["boot"] = shared.boot.clone().into();
            news["whole"] = (rev == 0).into();
            news["now"] = now_ms().into();
            news["local"] = local.into();
            if local {
                let on = shared.lan.load(SeqCst);
                let port = shared.port.load(SeqCst);
                let address = lan_address().map(|ip| format!("http://{ip}:{port}"));
                news["lan"] = json!({ "on": on, "address": address, "pin": if on { shared.pin() } else { String::new() } });
            }
            json_answer(200, &news)
        }
        (true, path) if path.starts_with("/items/") => picture(&shared.items, &path[7..], ".png", "image/png"),
        (true, path) if path.starts_with("/photos/") => picture(&shared.photos, &path[8..], ".jpg", "image/jpeg"),
        (false, "/api/do") => match shared.order(&body, local) {
            Ok(value) => json_answer(200, &value),
            Err(why) => refuse(400, why),
        },
        (false, "/api/save") => {
            let result = lock(&shared.db).save(into, id, body["value"].clone());
            if result.is_ok() && into == "reports" && body["filed"] == true {
                // the game may reward it, and tells other mods
                let v = &body["value"];
                let short = |key: &str| v[key].as_str().unwrap_or("").chars().take(80).collect::<String>();
                let news = json!({ "n": 0, "id": "report", "value": { "id": id, "type": short("type"), "case": short("case"), "title": short("title") } });
                let mut orders = lock(&shared.orders);
                if orders.len() < ORDERS {
                    orders.push_back(news.to_string());
                }
            }
            done(result)
        }
        (false, "/api/delete") => done(lock(&shared.db).delete(into, id)),
        _ => refuse(404, "not_found"),
    }
}

/// None: not a request we want.
pub fn read(stream: &mut impl Read) -> Option<Request> {
    let start = Instant::now();
    let mut data = Vec::new();
    let mut chunk = [0u8; 4096];
    let end = loop {
        if let Some(at) = data.windows(4).position(|w| w == b"\r\n\r\n") {
            break at;
        }
        if data.len() > HEAD_BYTES || start.elapsed() > LIMIT {
            return None;
        }
        match stream.read(&mut chunk) {
            Ok(0) | Err(_) => return None,
            Ok(n) => data.extend_from_slice(&chunk[..n]),
        }
    };
    let head = std::str::from_utf8(&data[..end]).ok()?;
    let mut lines = head.split("\r\n");
    let mut first = lines.next()?.split(' ');
    let (method, target) = (first.next()?.to_owned(), first.next()?);
    let (path, query) = target.split_once('?').unwrap_or((target, ""));
    let headers: Vec<(String, String)> = lines.filter_map(|l| l.split_once(':')).map(|(n, v)| (n.trim().to_owned(), v.trim().to_owned())).collect();
    let mut request = Request { method, path: path.to_owned(), query: query.to_owned(), headers, body: Vec::new() };
    if !request.header("transfer-encoding").is_empty() {
        return None;
    }
    let length: usize = match request.header("content-length") {
        "" => 0,
        n => n.parse().ok()?,
    };
    if length > BODY_BYTES {
        return None;
    }
    request.body = data[end + 4..].to_vec();
    while request.body.len() < length {
        if start.elapsed() > LIMIT {
            return None;
        }
        match stream.read(&mut chunk) {
            Ok(0) | Err(_) => return None,
            Ok(n) => request.body.extend_from_slice(&chunk[..n]),
        }
    }
    request.body.truncate(length);
    Some(request)
}

fn serve(shared: &Shared, mut stream: TcpStream, peer: IpAddr) {
    // Windows hands the listener's non-blocking mode on
    let _ = stream.set_nonblocking(false);
    let _ = stream.set_read_timeout(Some(LIMIT));
    let _ = stream.set_write_timeout(Some(LIMIT));
    let Some(request) = read(&mut stream) else { return };
    let a = answer(shared, peer, &request);
    let word = match a.code {
        200 => "OK",
        400 => "Bad Request",
        401 => "Unauthorized",
        403 => "Forbidden",
        _ => "Not Found",
    };
    let mut head = format!(
        "HTTP/1.1 {} {word}\r\nContent-Type: {}\r\nContent-Length: {}\r\nConnection: close\r\nCache-Control: {}\r\nX-Content-Type-Options: nosniff\r\nX-Frame-Options: DENY\r\nReferrer-Policy: no-referrer\r\nContent-Security-Policy: default-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' data:; frame-ancestors 'none'\r\n",
        a.code, a.kind, a.body.len(), if a.keep { "private, max-age=3600" } else { "no-store" }
    );
    if let Some(token) = a.cookie {
        head += &format!("Set-Cookie: vcpdfr={token}; HttpOnly; SameSite=Strict; Path=/\r\n");
    }
    head += "\r\n";
    let _ = stream.write_all(head.as_bytes()).and_then(|()| stream.write_all(&a.body));
}

fn listen(lan: bool, port: u16) -> Option<TcpListener> {
    let listener = TcpListener::bind((if lan { Ipv4Addr::UNSPECIFIED } else { Ipv4Addr::LOCALHOST }, port)).ok()?;
    listener.set_nonblocking(true).ok()?;
    Some(listener)
}

/// Runs until `halt`, with every connection finished: the plugin may be unloaded right after.
pub fn run(shared: &Arc<Shared>, wanted: u16) {
    let mut threads: Vec<std::thread::JoinHandle<()>> = Vec::new();
    while !shared.stop.load(SeqCst) {
        let lan = shared.lan.load(SeqCst);
        let before = shared.port.load(SeqCst) as u16;
        let first = if before != 0 { before } else { wanted };
        let Some((port, listener)) = (first..first.saturating_add(10)).find_map(|p| Some((p, listen(lan, p)?))) else {
            std::thread::sleep(Duration::from_millis(500));
            continue;
        };
        shared.port.store(port.into(), SeqCst);
        while !shared.stop.load(SeqCst) && shared.lan.load(SeqCst) == lan {
            threads.retain(|t| !t.is_finished());
            match listener.accept() {
                Ok((stream, peer)) if shared.open.load(SeqCst) < CONNECTIONS => {
                    let s = shared.clone();
                    s.open.fetch_add(1, SeqCst);
                    threads.push(std::thread::spawn(move || {
                        serve(&s, stream, peer.ip());
                        s.open.fetch_sub(1, SeqCst);
                    }));
                }
                Ok(_) => {}
                Err(_) => std::thread::sleep(Duration::from_millis(15)),
            }
        }
    }
    for t in threads {
        let _ = t.join();
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn every_text_of_the_page_is_in_all_languages() {
        let page = include_str!("../../web/lang.js").replace("\r\n", "\n");
        let table = page.split('`').nth(1).unwrap().trim();
        let mut seen = std::collections::HashSet::new();
        for line in table.lines() {
            let parts: Vec<&str> = line.split('|').collect();
            assert!(parts.len() == 9 && parts.iter().all(|p| !p.is_empty()), "{line}");
            assert!(seen.insert(parts[0]), "twice: {}", parts[0]);
        }
        for script in [include_str!("../../web/app.js"), include_str!("../../web/reports.js")] {
            for key in script.split("T(\"").skip(1).filter_map(|p| p.split_once('"')).filter(|(_, rest)| rest.starts_with([')', ','])).map(|(key, _)| key) {
                assert!(seen.contains(key), "no text for {key}");
            }
        }
    }

    fn shared() -> Arc<Shared> {
        Shared::new(Db::default(), "items".into(), "photos".into())
    }
    fn ask(method: &str, path: &str, headers: &[(&str, &str)], body: Value) -> Request {
        let (path, query) = path.split_once('?').unwrap_or((path, ""));
        let mut all = vec![("Host".to_owned(), "localhost:8765".to_owned())];
        all.extend(headers.iter().map(|(n, v)| (n.to_string(), v.to_string())));
        Request { method: method.into(), path: path.into(), query: query.into(), headers: all, body: body.to_string().into_bytes() }
    }
    const ME: IpAddr = IpAddr::V4(Ipv4Addr::LOCALHOST);
    const PHONE: IpAddr = IpAddr::V4(Ipv4Addr::new(192, 168, 1, 20));
    const OURS: &[(&str, &str)] = &[("X-VCPDFR", "1")];

    #[test]
    fn other_web_pages_get_nothing() {
        let s = shared();
        let mut r = ask("GET", "/api/news", &[], Value::Null);
        assert_eq!(answer(&s, ME, &r).code, 200);
        for host in ["evil.example", "evil.example:8765", "localhost.evil.example", "8.8.8.8:8765", ""] {
            r.headers[0].1 = host.into();
            assert_eq!(answer(&s, ME, &r).code, 403, "{host}");
        }
        assert_eq!(answer(&s, ME, &ask("POST", "/api/do", &[], json!({ "id": "accept" }))).code, 403);
        assert_eq!(answer(&s, ME, &ask("OPTIONS", "/api/do", OURS, Value::Null)).code, 403);
        assert_eq!(answer(&s, ME, &ask("POST", "/api/do", OURS, json!({ "id": "accept" }))).code, 200);
        assert_eq!(lock(&s.orders).len(), 1);
    }

    #[test]
    fn other_devices_need_the_switch_and_the_pin() {
        let s = shared();
        let news = ask("GET", "/api/news", &[], Value::Null);
        assert_eq!(answer(&s, PHONE, &news).code, 403);
        assert_eq!(answer(&s, ME, &ask("POST", "/api/do", OURS, json!({ "id": "lan", "value": true }))).code, 200);
        assert_eq!(answer(&s, PHONE, &news).code, 401);
        assert_eq!(answer(&s, "8.8.8.8".parse().unwrap(), &news).code, 403);
        assert_eq!(answer(&s, PHONE, &ask("GET", "/", &[], Value::Null)).code, 200, "the page asks for the PIN");
        let a = answer(&s, PHONE, &ask("POST", "/api/login", OURS, json!({ "pin": s.pin() })));
        let cookie = format!("a=b; vcpdfr={}", a.cookie.unwrap());
        let a = answer(&s, PHONE, &ask("GET", "/api/news", &[("Cookie", &cookie)], Value::Null));
        assert_eq!(a.code, 200);
        assert!(!String::from_utf8(a.body).unwrap().contains(&s.pin()), "only the PC shows the PIN");
        let off = ask("POST", "/api/do", &[("X-VCPDFR", "1"), ("Cookie", &cookie)], json!({ "id": "lan", "value": false }));
        assert_eq!(answer(&s, PHONE, &off).code, 400);
    }

    #[test]
    fn guessing_the_pin_is_stopped() {
        let s = shared();
        s.lan.store(true, SeqCst);
        let guess = |pin: &str| answer(&s, PHONE, &ask("POST", "/api/login", OURS, json!({ "pin": pin }))).code;
        for _ in 0..5 {
            assert_eq!(guess("nope"), 401);
        }
        assert_eq!(guess(&s.pin()), 401, "locked for a minute, even with the right one");
    }

    #[test]
    fn pictures_stay_in_their_folder() {
        let s = shared();
        for path in ["/items/../data.json", "/items/..%2fdata.json", "/items/a/b.png", "/photos/.jpg", "/items/C:x.png", "/photos/x.png"] {
            assert_eq!(answer(&s, ME, &ask("GET", path, &[], Value::Null)).code, 404, "{path}");
        }
    }

    #[test]
    fn filed_reports_reach_the_game() {
        let s = shared();
        let save = |filed: bool| ask("POST", "/api/save", OURS, json!({ "into": "reports", "id": "r1", "filed": filed, "value": { "type": "arrest", "case": "c4" } }));
        assert_eq!(answer(&s, ME, &save(false)).code, 200);
        assert_eq!(lock(&s.orders).len(), 0);
        assert_eq!(answer(&s, ME, &save(true)).code, 200);
        let order: Value = serde_json::from_str(&lock(&s.orders)[0]).unwrap();
        assert_eq!((order["id"].as_str(), order["value"]["case"].as_str()), (Some("report"), Some("c4")));
        assert_eq!(answer(&s, ME, &ask("POST", "/api/save", OURS, json!({ "into": "cases", "id": "c", "value": {} }))).code, 400);
    }

    #[test]
    fn only_whole_and_small_requests() {
        let get = |text: &str| read(&mut text.as_bytes());
        let r = get("POST /api/do?x=1 HTTP/1.1\r\nHost: localhost\r\nContent-Length: 2\r\n\r\n{}and more").unwrap();
        assert_eq!((r.method.as_str(), r.path.as_str(), r.query.as_str(), r.body.as_slice()), ("POST", "/api/do", "x=1", b"{}".as_slice()));
        assert!(get("GET / HTTP/1.1\r\nHost: x").is_none());
        assert!(get("POST / HTTP/1.1\r\nContent-Length: 5\r\n\r\n{}").is_none());
        assert!(get("POST / HTTP/1.1\r\nContent-Length: 999999999\r\n\r\n{}").is_none());
        assert!(get("POST / HTTP/1.1\r\nTransfer-Encoding: chunked\r\n\r\n").is_none());
        assert!(get(&format!("GET / HTTP/1.1\r\nA: {}", "x".repeat(HEAD_BYTES * 2))).is_none());
    }

    #[test]
    fn answers_over_a_real_connection_and_ends() {
        let s = shared();
        let (run_s, port) = (s.clone(), 18_765);
        let server = std::thread::spawn(move || run(&run_s, port));
        let mut port = 0;
        for _ in 0..100 {
            port = s.port.load(SeqCst);
            if port != 0 {
                break;
            }
            std::thread::sleep(Duration::from_millis(20));
        }
        let talk = |text: &str| {
            let mut c = TcpStream::connect(("127.0.0.1", port as u16)).unwrap();
            c.write_all(text.as_bytes()).unwrap();
            let mut out = String::new();
            let _ = c.read_to_string(&mut out);
            out
        };
        let page = talk("GET / HTTP/1.1\r\nHost: localhost\r\n\r\n");
        assert!(page.starts_with("HTTP/1.1 200 OK") && page.contains("<!doctype html>"), "{page}");
        assert!(!s.watched());
        assert!(talk("GET /api/news HTTP/1.1\r\nHost: localhost\r\n\r\n").contains("\"rev\""));
        assert!(s.watched());
        s.halt();
        server.join().unwrap();
    }
}
