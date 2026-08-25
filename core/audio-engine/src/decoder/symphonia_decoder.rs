use super::metadata::TrackMetadata;
use super::resampler::StereoResampler;
use std::fs::File;
use std::path::Path;
use symphonia::core::audio::{AudioBufferRef, Signal};
use symphonia::core::codecs::{DecoderOptions, CODEC_TYPE_NULL};
use symphonia::core::errors::Error;
use symphonia::core::formats::FormatOptions;
use symphonia::core::io::MediaSourceStream;
use symphonia::core::meta::MetadataOptions;
use symphonia::core::probe::Hint;
use symphonia::default::{get_codecs, get_probe};

pub struct DecodedAudio {
    pub samples: Vec<f32>, // Interleaved stereo samples [L, R, L, R, ...]
    pub sample_rate: u32,
    pub channels: u32,
    pub duration_seconds: f64,
    pub metadata: TrackMetadata,
}

pub struct SymphoniaDecoder;

impl SymphoniaDecoder {
    pub fn decode_file(path_str: &str, target_sample_rate: u32) -> Result<DecodedAudio, String> {
        let path = Path::new(path_str);
        if !path.exists() {
            return Err(format!("File does not exist: {}", path_str));
        }

        let metadata = TrackMetadata::read_from_file(path_str)
            .unwrap_or_else(|_| TrackMetadata::default_from_path(path_str));

        let file = File::open(path).map_err(|e| format!("Failed to open file: {}", e))?;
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

        let probed = probe
            .format(&hint, mss, &format_opts, &meta_opts)
            .map_err(|e| format!("Unsupported media format: {}", e))?;

        let mut format = probed.format;

        // Find the default audio track
        let track = format
            .tracks()
            .iter()
            .find(|t| t.codec_params.codec != CODEC_TYPE_NULL)
            .ok_or_else(|| "No supported audio track found in file".to_string())?;

        let track_id = track.id;
        let source_sample_rate = track.codec_params.sample_rate.unwrap_or(44100);
        let num_channels = track.codec_params.channels.map(|c| c.count()).unwrap_or(2);

        let decoder_opts = DecoderOptions::default();
        let mut decoder = get_codecs()
            .make(&track.codec_params, &decoder_opts)
            .map_err(|e| format!("Failed to initialize audio decoder: {}", e))?;

        let mut raw_stereo_samples = Vec::new();

        // Read and decode all packets
        loop {
            let packet = match format.next_packet() {
                Ok(p) => p,
                Err(Error::IoError(e)) if e.kind() == std::io::ErrorKind::UnexpectedEof => break,
                Err(Error::ResetRequired) => continue,
                Err(_) => break,
            };

            if packet.track_id() != track_id {
                continue;
            }

            match decoder.decode(&packet) {
                Ok(decoded) => {
                    Self::append_audio_buffer(&decoded, &mut raw_stereo_samples, num_channels);
                }
                Err(Error::DecodeError(_)) => continue,
                Err(_) => break,
            }
        }

        if raw_stereo_samples.is_empty() {
            return Err("Decoded 0 audio samples from file".to_string());
        }

        // Resample to target sample rate if needed
        let final_samples = if target_sample_rate > 0 && target_sample_rate != source_sample_rate {
            let resampler = StereoResampler::new(source_sample_rate, target_sample_rate);
            resampler.resample(&raw_stereo_samples)
        } else {
            raw_stereo_samples
        };

        let effective_sample_rate = if target_sample_rate > 0 {
            target_sample_rate
        } else {
            source_sample_rate
        };
        let duration_seconds = (final_samples.len() / 2) as f64 / effective_sample_rate as f64;

        Ok(DecodedAudio {
            samples: final_samples,
            sample_rate: effective_sample_rate,
            channels: 2,
            duration_seconds,
            metadata,
        })
    }

    fn append_audio_buffer(
        buf_ref: &AudioBufferRef,
        out: &mut Vec<f32>,
        channels: usize,
    ) {
        match buf_ref {
            AudioBufferRef::F32(buf) => {
                let num_frames = buf.frames();
                let planes = buf.planes();
                if channels == 1 {
                    let mono = planes.planes()[0];
                    for &s in mono.iter().take(num_frames) {
                        out.push(s);
                        out.push(s);
                    }
                } else {
                    let left = planes.planes()[0];
                    let right = planes.planes()[1];
                    for i in 0..num_frames {
                        out.push(left[i]);
                        out.push(right[i]);
                    }
                }
            }
            AudioBufferRef::S16(buf) => {
                let num_frames = buf.frames();
                let planes = buf.planes();
                const SCALE: f32 = 1.0 / 32768.0;
                if channels == 1 {
                    let mono = planes.planes()[0];
                    for &s in mono.iter().take(num_frames) {
                        let f = s as f32 * SCALE;
                        out.push(f);
                        out.push(f);
                    }
                } else {
                    let left = planes.planes()[0];
                    let right = planes.planes()[1];
                    for i in 0..num_frames {
                        out.push(left[i] as f32 * SCALE);
                        out.push(right[i] as f32 * SCALE);
                    }
                }
            }
            AudioBufferRef::S32(buf) => {
                let num_frames = buf.frames();
                let planes = buf.planes();
                const SCALE: f32 = 1.0 / 2147483648.0;
                if channels == 1 {
                    let mono = planes.planes()[0];
                    for &s in mono.iter().take(num_frames) {
                        let f = s as f32 * SCALE;
                        out.push(f);
                        out.push(f);
                    }
                } else {
                    let left = planes.planes()[0];
                    let right = planes.planes()[1];
                    for i in 0..num_frames {
                        out.push(left[i] as f32 * SCALE);
                        out.push(right[i] as f32 * SCALE);
                    }
                }
            }
            AudioBufferRef::U8(buf) => {
                let num_frames = buf.frames();
                let planes = buf.planes();
                if channels == 1 {
                    let mono = planes.planes()[0];
                    for &s in mono.iter().take(num_frames) {
                        let f = (s as f32 - 128.0) / 128.0;
                        out.push(f);
                        out.push(f);
                    }
                } else {
                    let left = planes.planes()[0];
                    let right = planes.planes()[1];
                    for i in 0..num_frames {
                        out.push((left[i] as f32 - 128.0) / 128.0);
                        out.push((right[i] as f32 - 128.0) / 128.0);
                    }
                }
            }
            _ => {}
        }
    }
}
