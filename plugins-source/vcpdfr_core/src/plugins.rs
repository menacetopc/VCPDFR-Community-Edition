//! Which plugins of other authors are there: Luau in VISE cannot look into a folder.
//!
//! vcpdfr.core.plugins.list -> vcpdfr.core.plugins.found "<folder> <folder> ...", the folders in scripts\lib\vcpdfr_plugins
//! that hold a plugin.luau. technique/plugins.luau loads them.
use crate::common::*;
use crate::ffi::Host;
use std::path::{Path, PathBuf};

#[derive(Default)]
pub struct State {
    folder: PathBuf,
}

const MOST: usize = 64;

/// By name, so the order is the same on every start.
pub fn find(folder: &Path) -> Vec<String> {
    let mut names: Vec<String> = std::fs::read_dir(folder)
        .into_iter()
        .flatten()
        .flatten()
        .filter(|e| e.path().join("plugin.luau").is_file())
        .filter_map(|e| e.file_name().into_string().ok())
        .filter(|n| n.len() <= 48 && n.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'_' || b == b'-'))
        .collect();
    names.sort_by_key(|n| n.to_ascii_lowercase());
    names.truncate(MOST);
    names
}

impl crate::Module for State {
    fn name(&self) -> &'static str {
        "plugins"
    }

    fn events(&self) -> &'static [&'static str] {
        &["vcpdfr.core.plugins.list"]
    }

    fn resolve(&mut self, _host: &Host) -> Result<(), &'static str> {
        self.folder = std::env::current_exe()
            .ok()
            .and_then(|exe| Some(exe.parent()?.join("scripts").join("lib").join("vcpdfr_plugins")))
            .ok_or("scripts folder")?;
        Ok(())
    }

    fn event(&mut self, host: &Host, _name: &str, _text: &str) {
        send(host, "vcpdfr.core.plugins.found", &format!("\"{}\"", find(&self.folder).join(" ")));
    }

    fn tick(&mut self, _host: &Host, _dt: f64) {}
}

#[cfg(test)]
mod tests {
    #[test]
    fn only_folders_with_a_plugin_and_a_plain_name() {
        let root = std::env::temp_dir().join(format!("vcpdfr-plugins-{}", std::process::id()));
        for name in ["Zebra", "alarm_calls", "Empty", "not plain"] {
            std::fs::create_dir_all(root.join(name)).unwrap();
            if name != "Empty" {
                std::fs::write(root.join(name).join("plugin.luau"), "").unwrap();
            }
        }
        std::fs::write(root.join("README.txt"), "").unwrap();
        assert_eq!(super::find(&root), ["alarm_calls", "Zebra"]);
        assert!(super::find(&root.join("missing")).is_empty());
        std::fs::remove_dir_all(&root).unwrap();
    }
}
