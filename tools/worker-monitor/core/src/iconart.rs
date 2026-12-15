//! Menu bar icon art for the macOS app, drawn pixel by pixel (std only, no image crates).
//! The icon is a template image, so only the alpha channel matters: the system tints it for light or dark menu bars.
//! Left: a tiny code editor glyph. While the M5 works, code lines scroll up and a cursor blinks on a typing line.
//! Right: four status dots in a 2x2 grid in the order M1, M5, Xeon, PC.

pub const W: usize = 96;
pub const H: usize = 36;

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Dot {
    /// filled and bright
    Working,
    /// filled and dim
    Idle,
    /// hollow ring
    Offline,
}

struct Canvas {
    a: Vec<u8>,
}

impl Canvas {
    fn new() -> Canvas {
        Canvas { a: vec![0; W * H] }
    }
    fn put(&mut self, x: i32, y: i32, v: u8) {
        if x >= 0 && y >= 0 && (x as usize) < W && (y as usize) < H {
            let i = y as usize * W + x as usize;
            if v > self.a[i] {
                self.a[i] = v;
            }
        }
    }
    fn rect(&mut self, x0: i32, y0: i32, w: i32, h: i32, v: u8) {
        for y in y0..y0 + h {
            for x in x0..x0 + w {
                self.put(x, y, v);
            }
        }
    }
    /// like rect but only inside the clip band y1..y2
    fn rect_clip(&mut self, x0: i32, y0: i32, w: i32, h: i32, v: u8, y1: i32, y2: i32) {
        for y in y0.max(y1)..(y0 + h).min(y2) {
            for x in x0..x0 + w {
                self.put(x, y, v);
            }
        }
    }
    /// rounded rectangle outline, thickness t, corner radius r
    fn frame(&mut self, x0: i32, y0: i32, w: i32, h: i32, t: i32, r: i32, v: u8) {
        for y in y0..y0 + h {
            for x in x0..x0 + w {
                let edge = x < x0 + t || x >= x0 + w - t || y < y0 + t || y >= y0 + h - t;
                if !edge {
                    continue;
                }
                let cx = if x < x0 + r { x0 + r } else if x >= x0 + w - r { x0 + w - r - 1 } else { x };
                let cy = if y < y0 + r { y0 + r } else if y >= y0 + h - r { y0 + h - r - 1 } else { y };
                let d = (((x - cx) * (x - cx) + (y - cy) * (y - cy)) as f32).sqrt();
                if d <= r as f32 + 0.3 {
                    self.put(x, y, v);
                }
            }
        }
    }
    fn disc(&mut self, cx: f32, cy: f32, r: f32, v: u8) {
        for y in 0..H as i32 {
            for x in 0..W as i32 {
                let d = ((x as f32 + 0.5 - cx).powi(2) + (y as f32 + 0.5 - cy).powi(2)).sqrt();
                let cover = (r + 0.5 - d).clamp(0.0, 1.0);
                if cover > 0.0 {
                    self.put(x, y, (v as f32 * cover) as u8);
                }
            }
        }
    }
    fn ring(&mut self, cx: f32, cy: f32, r: f32, t: f32, v: u8) {
        for y in 0..H as i32 {
            for x in 0..W as i32 {
                let d = ((x as f32 + 0.5 - cx).powi(2) + (y as f32 + 0.5 - cy).powi(2)).sqrt();
                let outer = (r + 0.5 - d).clamp(0.0, 1.0);
                let inner = (d - (r - t) + 0.5).clamp(0.0, 1.0);
                let cover = outer * inner;
                if cover > 0.0 {
                    self.put(x, y, (v as f32 * cover) as u8);
                }
            }
        }
    }
}

const LENS: [i32; 9] = [18, 10, 24, 14, 20, 8, 22, 12, 16];
const LINE_PITCH: i32 = 8;

/// Draws one frame as RGBA bytes (W x H, black with alpha). When animate is false the frame is still: no scrolling, solid cursor.
pub fn render(frame: u32, animate: bool, dots: [Dot; 4]) -> Vec<u8> {
    let mut c = Canvas::new();
    // editor window
    c.frame(1, 2, 44, 32, 2, 4, 235);
    // scrolling code lines inside the clip band
    let (top, bottom) = (6, 22);
    let step = if animate { (frame as i32) * 2 } else { 0 };
    let base = step / LINE_PITCH;
    let off = step % LINE_PITCH;
    for i in 0..4 {
        let k = base + i;
        let len = LENS[(k as usize * 5 + 3) % LENS.len()];
        let indent = ((k as usize * 7 + 1) % 3) as i32 * 4;
        let y = top + i * LINE_PITCH - off;
        c.rect_clip(7 + indent, y, len, 3, 215, top, bottom);
    }
    // typing line with a blinking cursor
    let typed = if animate { 6 + ((frame / 2) % 8) as i32 * 2 } else { 14 };
    c.rect(7, 26, typed, 3, 215);
    let blink_on = !animate || (frame / 3) % 2 == 0;
    if blink_on {
        c.rect(7 + typed + 2, 24, 3, 7, 255);
    }
    // status dots
    let centers = [(60.0f32, 11.0f32), (82.0, 11.0), (60.0, 25.0), (82.0, 25.0)];
    for (i, (cx, cy)) in centers.iter().enumerate() {
        match dots[i] {
            Dot::Working => c.disc(*cx, *cy, 6.0, 255),
            Dot::Idle => c.disc(*cx, *cy, 6.0, 105),
            Dot::Offline => c.ring(*cx, *cy, 6.0, 1.7, 215),
        }
    }
    let mut out = Vec::with_capacity(W * H * 4);
    for v in c.a {
        out.extend_from_slice(&[0, 0, 0, v]);
    }
    out
}

/// Draws the given frames side by side, enlarged, on a dark and a light menu bar mock (white glyph on dark, black glyph on light).
/// Returns (width, height, rgba).
pub fn contact_sheet(frames: &[Vec<u8>], scale: usize) -> (usize, usize, Vec<u8>) {
    let cell_w = W * scale + 8;
    let cell_h = H * scale + 8;
    let cols = 4usize;
    let rows = (frames.len() + cols - 1) / cols;
    let width = cols * cell_w;
    let height = rows * cell_h * 2;
    let mut img = vec![255u8; width * height * 4];
    for (n, f) in frames.iter().enumerate() {
        for dark in [true, false] {
            let (bg, fg) = if dark { (36u8, 255u8) } else { (236u8, 0u8) };
            let ox = (n % cols) * cell_w;
            let oy = ((n / cols) * 2 + if dark { 0 } else { 1 }) * cell_h;
            for y in 0..cell_h {
                for x in 0..cell_w {
                    let i = ((oy + y) * width + ox + x) * 4;
                    img[i..i + 4].copy_from_slice(&[bg, bg, bg, 255]);
                }
            }
            for y in 0..H * scale {
                for x in 0..W * scale {
                    let a = f[((y / scale) * W + x / scale) * 4 + 3] as u32;
                    let i = ((oy + 4 + y) * width + ox + 4 + x) * 4;
                    let mix = (fg as u32 * a + bg as u32 * (255 - a)) / 255;
                    img[i..i + 3].copy_from_slice(&[mix as u8, mix as u8, mix as u8]);
                }
            }
        }
    }
    (width, height, img)
}

fn crc32(data: &[u8]) -> u32 {
    let mut table = [0u32; 256];
    for n in 0..256u32 {
        let mut c = n;
        for _ in 0..8 {
            c = if c & 1 != 0 { 0xEDB8_8320 ^ (c >> 1) } else { c >> 1 };
        }
        table[n as usize] = c;
    }
    let mut c = 0xFFFF_FFFFu32;
    for b in data {
        c = table[((c ^ *b as u32) & 0xFF) as usize] ^ (c >> 8);
    }
    c ^ 0xFFFF_FFFF
}

fn chunk(out: &mut Vec<u8>, kind: &[u8; 4], data: &[u8]) {
    out.extend_from_slice(&(data.len() as u32).to_be_bytes());
    let mut body = kind.to_vec();
    body.extend_from_slice(data);
    out.extend_from_slice(&body);
    out.extend_from_slice(&crc32(&body).to_be_bytes());
}

/// Minimal PNG writer (RGBA, stored deflate blocks, no compression). Debug use only.
pub fn png_encode(w: usize, h: usize, rgba: &[u8]) -> Vec<u8> {
    let mut raw = Vec::with_capacity((w * 4 + 1) * h);
    for y in 0..h {
        raw.push(0);
        raw.extend_from_slice(&rgba[y * w * 4..(y + 1) * w * 4]);
    }
    let mut z = vec![0x78, 0x01];
    let mut i = 0;
    while i < raw.len() {
        let n = (raw.len() - i).min(65535);
        let last = i + n >= raw.len();
        z.push(if last { 1 } else { 0 });
        z.extend_from_slice(&(n as u16).to_le_bytes());
        z.extend_from_slice(&(!(n as u16)).to_le_bytes());
        z.extend_from_slice(&raw[i..i + n]);
        i += n;
    }
    let (mut a, mut b) = (1u32, 0u32);
    for v in &raw {
        a = (a + *v as u32) % 65521;
        b = (b + a) % 65521;
    }
    z.extend_from_slice(&((b << 16) | a).to_be_bytes());
    let mut out = vec![0x89, b'P', b'N', b'G', 0x0D, 0x0A, 0x1A, 0x0A];
    let mut ihdr = Vec::new();
    ihdr.extend_from_slice(&(w as u32).to_be_bytes());
    ihdr.extend_from_slice(&(h as u32).to_be_bytes());
    ihdr.extend_from_slice(&[8, 6, 0, 0, 0]);
    chunk(&mut out, b"IHDR", &ihdr);
    chunk(&mut out, b"IDAT", &z);
    chunk(&mut out, b"IEND", &[]);
    out
}
