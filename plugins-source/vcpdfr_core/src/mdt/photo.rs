//! A picture of the game for the case file: the game's own window, made small, saved as JPEG.
//! Only this window is asked, never the screen, so nothing else on the desktop can end up in it.
use std::path::Path;

const WIDTH: usize = 960;

/// `from` holds 4 bytes per pixel, blue first. Averages blocks, returns RGB.
pub fn smaller(from: &[u8], w: usize, h: usize, to_w: usize) -> Option<(Vec<u8>, usize, usize)> {
    if w == 0 || h == 0 || from.len() < w * h * 4 {
        return None;
    }
    let to_w = to_w.min(w);
    let to_h = (h * to_w / w).max(1);
    let mut out = Vec::with_capacity(to_w * to_h * 3);
    for y in 0..to_h {
        let (y0, y1) = (y * h / to_h, ((y + 1) * h / to_h).max(y * h / to_h + 1));
        for x in 0..to_w {
            let (x0, x1) = (x * w / to_w, ((x + 1) * w / to_w).max(x * w / to_w + 1));
            let mut sum = [0u32; 3];
            for row in y0..y1 {
                for p in from[(row * w + x0) * 4..(row * w + x1) * 4].chunks_exact(4) {
                    for c in 0..3 {
                        sum[c] += u32::from(p[2 - c]);
                    }
                }
            }
            let n = ((y1 - y0) * (x1 - x0)) as u32;
            out.extend(sum.map(|s| (s / n) as u8));
        }
    }
    Some((out, to_w, to_h))
}

/// Some systems hand out an empty window. That is no picture.
pub fn empty(rgb: &[u8]) -> bool {
    let (low, high) = rgb.iter().step_by(7).fold((255u8, 0u8), |(l, h), v| (l.min(*v), h.max(*v)));
    high - low.min(high) < 12
}

pub fn save(pixels: &[u8], w: usize, h: usize, path: &Path) -> bool {
    let Some((rgb, w, h)) = smaller(pixels, w, h, WIDTH) else { return false };
    if empty(&rgb) {
        return false;
    }
    let (Ok(small_w), Ok(small_h)) = (u16::try_from(w), u16::try_from(h)) else { return false };
    jpeg_encoder::Encoder::new_file(path, 82).and_then(|e| e.encode(&rgb, small_w, small_h, jpeg_encoder::ColorType::Rgb)).is_ok()
}

#[cfg(windows)]
mod window {
    use std::ffi::c_void;
    type H = *mut c_void;
    #[link(name = "user32")]
    unsafe extern "system" {
        fn GetDC(window: H) -> H;
        fn ReleaseDC(window: H, dc: H) -> i32;
        fn PrintWindow(window: H, dc: H, flags: u32) -> i32;
    }
    #[link(name = "gdi32")]
    unsafe extern "system" {
        fn CreateCompatibleDC(dc: H) -> H;
        fn DeleteDC(dc: H) -> i32;
        fn CreateDIBSection(dc: H, info: *const [u32; 11], usage: u32, bits: *mut *mut u8, section: H, offset: u32) -> H;
        fn SelectObject(dc: H, object: H) -> H;
        fn DeleteObject(object: H) -> i32;
        fn GdiFlush() -> i32;
    }

    /// The inside of the window, 4 bytes per pixel, top row first.
    pub fn pixels(window: H, w: i32, h: i32) -> Option<Vec<u8>> {
        let size = usize::try_from(w).ok()?.checked_mul(usize::try_from(h).ok()?)?.checked_mul(4)?;
        // BITMAPINFOHEADER: size, width, height (negative: top row first), planes and bits, no compression
        let info: [u32; 11] = [40, w as u32, (-h) as u32, 1 | 32 << 16, 0, 0, 0, 0, 0, 0, 0];
        unsafe {
            let screen = GetDC(std::ptr::null_mut());
            let dc = CreateCompatibleDC(screen);
            let mut bits = std::ptr::null_mut();
            let bitmap = CreateDIBSection(dc, &info, 0, &mut bits, std::ptr::null_mut(), 0);
            let mut out = None;
            if !bitmap.is_null() && !bits.is_null() {
                let before = SelectObject(dc, bitmap);
                // only the inside, with what the graphics card drew
                if PrintWindow(window, dc, 1 | 2) != 0 {
                    GdiFlush();
                    out = Some(std::slice::from_raw_parts(bits, size).to_vec());
                }
                SelectObject(dc, before);
                DeleteObject(bitmap);
            }
            DeleteDC(dc);
            ReleaseDC(std::ptr::null_mut(), screen);
            out
        }
    }
}

#[cfg(windows)]
pub fn take(path: &Path) -> bool {
    let Some((window, w, h)) = crate::game_window() else { return false };
    window::pixels(window, w, h).is_some_and(|p| save(&p, w as usize, h as usize, path))
}
#[cfg(not(windows))]
pub fn take(_path: &Path) -> bool {
    false
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn made_smaller_with_the_colours_in_order() {
        // left half blue, right half red, as the window hands them out: blue, green, red, nothing
        let row: Vec<u8> = (0..8).flat_map(|x| if x < 4 { [200, 10, 0, 0] } else { [0, 10, 200, 0] }).collect();
        let (rgb, w, h) = smaller(&row.repeat(4), 8, 4, 2).unwrap();
        assert_eq!((w, h, rgb), (2, 1, vec![0, 10, 200, 200, 10, 0]));
        assert!(smaller(&[0; 8], 2, 2, 2).is_none());
    }

    #[test]
    fn a_black_window_is_no_picture() {
        assert!(empty(&[0; 900]));
        assert!(!empty(&(0..=255).collect::<Vec<u8>>()));
        let path = std::env::temp_dir().join(format!("vcpdfr-photo-{}.jpg", std::process::id()));
        assert!(!save(&[0; 64], 4, 4, &path));
        let picture: Vec<u8> = (0..64 * 48 * 4).map(|i| (i % 251) as u8).collect();
        assert!(save(&picture, 64, 48, &path));
        assert!(std::fs::read(&path).unwrap().starts_with(&[0xff, 0xd8]));
        std::fs::remove_file(path).unwrap();
    }
}
