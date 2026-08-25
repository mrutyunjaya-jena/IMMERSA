use serde::{Deserialize, Serialize};
use std::fs::File;
use std::path::Path;
use symphonia::core::formats::FormatOptions;
use symphonia::core::io::MediaSourceStream;
use symphonia::core::meta::{MetadataOptions, Tag};
use symphonia::core::probe::Hint;
use symphonia::default::get_probe;

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct TrackMetadata {
    pub file_path: String,
    pub title: String,
    pub artist: String,
    pub album: String,
    pub genre: String,
    pub year: Option<u32>,
    pub duration_seconds: f64,
    pub sample_rate: u32,
    pub channels: u32,
    pub bit_depth: Option<u32>,
    pub format_name: String,
    pub has_artwork: bool,
    pub artwork_mime: Option<String>,
    pub artwork_base64: Option<String>,
}

impl TrackMetadata {
    pub fn default_from_path(path_str: &str) -> Self {
        let path = Path::new(path_str);
        let file_stem = path
            .file_stem()
            .and_then(|s| s.to_str())
            .unwrap_or("Unknown Track")
            .to_string();

        let ext = path
            .extension()
            .and_then(|s| s.to_str())
            .unwrap_or("")
            .to_uppercase();

        Self {
            file_path: path_str.to_string(),
            title: file_stem,
            artist: "Unknown Artist".to_string(),
            album: "Unknown Album".to_string(),
            genre: "Unknown".to_string(),
            year: None,
            duration_seconds: 0.0,
            sample_rate: 44100,
            channels: 2,
            bit_depth: Some(16),
            format_name: ext,
            has_artwork: false,
            artwork_mime: None,
            artwork_base64: None,
        }
    }

    pub fn read_from_file(path_str: &str) -> Result<Self, String> {
        let mut meta = Self::default_from_path(path_str);
        let path = Path::new(path_str);

        if !path.exists() {
            return Err(format!("File not found: {}", path_str));
        }

        let file = File::open(path).map_err(|e| e.to_string())?;
        let mss = MediaSourceStream::new(Box::new(file), Default::default());

        let mut hint = Hint::new();
        if let Some(ext) = path.extension().and_then(|s| s.to_str()) {
            hint.with_extension(ext);
        }

        let probe = get_probe();
        let format_opts = FormatOptions {
            enable_gapless: true,
            ..Default::default()
        };
        let meta_opts = MetadataOptions::default();

        let mut probed = probe
            .format(&hint, mss, &format_opts, &meta_opts)
            .map_err(|e| format!("Failed to probe format: {}", e))?;

        let format = probed.format;
        if let Some(track) = format.default_track() {
            let codec_params = &track.codec_params;
            if let Some(sr) = codec_params.sample_rate {
                meta.sample_rate = sr;
            }
            if let Some(ch) = codec_params.channels {
                meta.channels = ch.count() as u32;
            }
            if let Some(bd) = codec_params.bits_per_sample {
                meta.bit_depth = Some(bd);
            }
            if let Some(n_frames) = codec_params.n_frames {
                if meta.sample_rate > 0 {
                    meta.duration_seconds = n_frames as f64 / meta.sample_rate as f64;
                }
            }
        }

        // Read metadata tags
        if let Some(metadata) = probed.metadata.get().as_ref().and_then(|m| m.current()) {
            for tag in metadata.tags() {
                Self::apply_tag(&mut meta, tag);
            }

            // Check for visuals / album cover art
            if let Some(visual) = metadata.visuals().first() {
                meta.has_artwork = true;
                meta.artwork_mime = Some(visual.media_type.clone());
                // Base64 encode for easy JSON transfer to UI
                let b64 = format_base64(&visual.data);
                meta.artwork_base64 = Some(b64);
            }
        }

        Ok(meta)
    }

    fn apply_tag(meta: &mut TrackMetadata, tag: &Tag) {
        let key = tag.std_key;
        let value = tag.value.to_string();

        use symphonia::core::meta::StandardTagKey;
        if let Some(k) = key {
            match k {
                StandardTagKey::TrackTitle => meta.title = value,
                StandardTagKey::Artist => meta.artist = value,
                StandardTagKey::Album => meta.album = value,
                StandardTagKey::Genre => meta.genre = value,
                StandardTagKey::ReleaseDate | StandardTagKey::Date => {
                    if let Ok(y) = value.chars().take(4).collect::<String>().parse::<u32>() {
                        meta.year = Some(y);
                    }
                }
                _ => {}
            }
        }
    }
}

fn format_base64(data: &[u8]) -> String {
    const BASE64_ALPHABET: &[u8; 64] =
        b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
    let mut out = String::with_capacity((data.len() + 2) / 3 * 4);
    let chunks = data.chunks_exact(3);
    let remainder = chunks.remainder();

    for chunk in chunks {
        let b0 = chunk[0];
        let b1 = chunk[1];
        let b2 = chunk[2];
        out.push(BASE64_ALPHABET[(b0 >> 2) as usize] as char);
        out.push(BASE64_ALPHABET[(((b0 & 0x03) << 4) | (b1 >> 4)) as usize] as char);
        out.push(BASE64_ALPHABET[(((b1 & 0x0f) << 2) | (b2 >> 6)) as usize] as char);
        out.push(BASE64_ALPHABET[(b2 & 0x3f) as usize] as char);
    }

    match remainder.len() {
        1 => {
            let b0 = remainder[0];
            out.push(BASE64_ALPHABET[(b0 >> 2) as usize] as char);
            out.push(BASE64_ALPHABET[((b0 & 0x03) << 4) as usize] as char);
            out.push('=');
            out.push('=');
        }
        2 => {
            let b0 = remainder[0];
            let b1 = remainder[1];
            out.push(BASE64_ALPHABET[(b0 >> 2) as usize] as char);
            out.push(BASE64_ALPHABET[(((b0 & 0x03) << 4) | (b1 >> 4)) as usize] as char);
            out.push(BASE64_ALPHABET[((b1 & 0x0f) << 2) as usize] as char);
            out.push('=');
        }
        _ => {}
    }

    out
}
