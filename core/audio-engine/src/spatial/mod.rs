pub mod hrtf;
pub mod orbit_8d;
pub mod reverb;

pub use hrtf::HrtfSpatializer;
pub use orbit_8d::{Orbit8dEngine, OrbitDirection, OrbitPreset};
pub use reverb::Reverb;

use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum SpatialMode {
    Off,
    Stereo,
    Wide,
    Spatial,
    Immersive,
    EightD,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct SpatialEngine {
    pub mode: SpatialMode,
    pub orbit_8d: Orbit8dEngine,
    pub reverb: Reverb,
    pub static_azimuth_deg: f32,
    pub static_elevation_deg: f32,
    pub static_distance_m: f32,
    #[serde(skip)]
    pub hrtf: HrtfSpatializer,
    #[serde(skip)]
    sample_rate: f32,
}

impl SpatialEngine {
    pub fn new(sample_rate: f32) -> Self {
        let sr = sample_rate.max(8000.0);
        let mut engine = Self {
            mode: SpatialMode::Off,
            orbit_8d: Orbit8dEngine::new(sr),
            reverb: Reverb::new(sr),
            static_azimuth_deg: 0.0,
            static_elevation_deg: 0.0,
            static_distance_m: 1.5,
            hrtf: HrtfSpatializer::new(sr),
            sample_rate: sr,
        };
        engine.set_mode(SpatialMode::Off);
        engine
    }

    pub fn set_sample_rate(&mut self, sample_rate: f32) {
        let sr = sample_rate.max(8000.0);
        self.sample_rate = sr;
        self.orbit_8d.set_sample_rate(sr);
        self.reverb.set_sample_rate(sr);
        self.hrtf.set_sample_rate(sr);
    }

    pub fn set_mode(&mut self, mode: SpatialMode) {
        self.mode = mode;
        match mode {
            SpatialMode::Off => {
                self.orbit_8d.enabled = false;
                self.reverb.enabled = false;
                self.hrtf.reset();
            }
            SpatialMode::Stereo => {
                self.orbit_8d.enabled = false;
                self.reverb.enabled = false;
                self.hrtf.reset();
            }
            SpatialMode::Wide => {
                self.orbit_8d.enabled = false;
                self.reverb.enabled = true;
                self.reverb.wet_mix = 0.15;
                self.reverb.room_size = 0.35;
            }
            SpatialMode::Spatial => {
                self.orbit_8d.enabled = false;
                self.reverb.enabled = true;
                self.reverb.wet_mix = 0.25;
                self.reverb.room_size = 0.50;
            }
            SpatialMode::Immersive => {
                self.orbit_8d.enabled = false;
                self.reverb.enabled = true;
                self.reverb.wet_mix = 0.35;
                self.reverb.room_size = 0.70;
            }
            SpatialMode::EightD => {
                self.orbit_8d.enabled = true;
                self.reverb.enabled = true;
                self.reverb.wet_mix = 0.30;
                self.reverb.room_size = 0.55;
            }
        }
    }

    #[inline(always)]
    pub fn process_interleaved(&mut self, buffer: &mut [f32]) {
        if self.mode == SpatialMode::Off || self.mode == SpatialMode::Stereo {
            return;
        }

        let num_frames = buffer.len() / 2;

        for i in 0..num_frames {
            let left = buffer[i * 2];
            let right = buffer[i * 2 + 1];

            // 1. Calculate 3D spatial positioning coordinates
            let (azimuth, elevation, distance) = if self.mode == SpatialMode::EightD {
                self.orbit_8d.advance_sample()
            } else {
                (
                    self.static_azimuth_deg,
                    self.static_elevation_deg,
                    self.static_distance_m,
                )
            };

            // 2. HRTF Binaural processing
            let (sp_l, sp_r) = if self.mode == SpatialMode::Wide {
                // Wide mode: mild stereo widening without intense HRTF delay
                (left, right)
            } else {
                let (b_l, b_r) = self.hrtf.process_sample(left, right, azimuth, elevation, distance);
                let blend = if self.mode == SpatialMode::EightD {
                    self.orbit_8d.intensity
                } else {
                    0.8
                };
                (left * (1.0 - blend) + b_l * blend, right * (1.0 - blend) + b_r * blend)
            };

            // 3. Reverb processing
            let (rev_l, rev_r) = self.reverb.process_stereo(sp_l, sp_r);

            buffer[i * 2] = rev_l;
            buffer[i * 2 + 1] = rev_r;
        }
    }
}
