use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize)]
pub enum StemType {
    Vocals,
    Drums,
    Bass,
    Other,
    Instrumental,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct StemTrack {
    pub stem_type: StemType,
    pub volume: f32, // 0.0 to 1.5 (linear)
    pub pan: f32,    // -1.0 (Left) to +1.0 (Right)
    pub muted: bool,
    pub solo: bool,
    #[serde(skip)]
    pub buffer: Vec<f32>, // Interleaved stereo samples
}

impl StemTrack {
    pub fn new(stem_type: StemType) -> Self {
        Self {
            stem_type,
            volume: 1.0,
            pan: 0.0,
            muted: false,
            solo: false,
            buffer: Vec::new(),
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct StemMixer {
    pub enabled: bool,
    pub is_separated: bool,
    pub is_vocal_only: bool,
    pub is_instrumental_only: bool,
    pub vocals: StemTrack,
    pub drums: StemTrack,
    pub bass: StemTrack,
    pub other: StemTrack,
}

impl StemMixer {
    pub fn new() -> Self {
        Self {
            enabled: false,
            is_separated: false,
            is_vocal_only: false,
            is_instrumental_only: false,
            vocals: StemTrack::new(StemType::Vocals),
            drums: StemTrack::new(StemType::Drums),
            bass: StemTrack::new(StemType::Bass),
            other: StemTrack::new(StemType::Other),
        }
    }

    pub fn reset_mix(&mut self) {
        self.enabled = false;
        self.is_vocal_only = false;
        self.is_instrumental_only = false;

        self.vocals.volume = 1.0;
        self.vocals.muted = false;
        self.vocals.solo = false;
        self.vocals.pan = 0.0;

        self.drums.volume = 1.0;
        self.drums.muted = false;
        self.drums.solo = false;
        self.drums.pan = 0.0;

        self.bass.volume = 1.0;
        self.bass.muted = false;
        self.bass.solo = false;
        self.bass.pan = 0.0;

        self.other.volume = 1.0;
        self.other.muted = false;
        self.other.solo = false;
        self.other.pan = 0.0;
    }

    pub fn set_vocal_only(&mut self) {
        self.enabled = true;
        self.is_vocal_only = true;
        self.is_instrumental_only = false;

        self.vocals.volume = 1.0;
        self.vocals.muted = false;
        self.vocals.solo = true;

        self.drums.volume = 0.0;
        self.drums.muted = true;
        self.drums.solo = false;

        self.bass.volume = 0.0;
        self.bass.muted = true;
        self.bass.solo = false;

        self.other.volume = 0.0;
        self.other.muted = true;
        self.other.solo = false;
    }

    pub fn set_instrumental_only(&mut self) {
        self.enabled = true;
        self.is_vocal_only = false;
        self.is_instrumental_only = true;

        self.vocals.volume = 0.0;
        self.vocals.muted = true;
        self.vocals.solo = false;

        self.drums.volume = 1.0;
        self.drums.muted = false;
        self.drums.solo = false;

        self.bass.volume = 1.0;
        self.bass.muted = false;
        self.bass.solo = false;

        self.other.volume = 1.0;
        self.other.muted = false;
        self.other.solo = false;
    }

    pub fn get_stem_mut(&mut self, stem: StemType) -> Option<&mut StemTrack> {
        self.enabled = true;
        match stem {
            StemType::Vocals => Some(&mut self.vocals),
            StemType::Drums => Some(&mut self.drums),
            StemType::Bass => Some(&mut self.bass),
            StemType::Other => Some(&mut self.other),
            StemType::Instrumental => None,
        }
    }

    /// Process in real-time when stems are not yet separated (Real-time Mid/Side Center Channel Extraction & Vocal Cancellation)
    pub fn process_realtime_stereo(&self, in_left: f32, in_right: f32) -> (f32, f32) {
        if !self.enabled {
            return (in_left, in_right);
        }

        // Calculate Mid (Mono/Center) and Side (Stereo)
        let mid = (in_left + in_right) * 0.5;
        let side = (in_left - in_right) * 0.5;

        // 1. Vocal Only (Acapella mode)
        if self.is_vocal_only || (self.vocals.solo && !self.vocals.muted) {
            let vocal_gain = self.vocals.volume * 1.5;
            // Center channel isolated with subtle stereo ambience
            let out_l = (mid * 0.9 + side * 0.1) * vocal_gain;
            let out_r = (mid * 0.9 - side * 0.1) * vocal_gain;
            return (out_l, out_r);
        }

        // 2. Karaoke (Instrumental only - Vocal cancellation)
        if self.is_instrumental_only || self.vocals.muted || self.vocals.volume < 0.05 {
            // Cancel center vocal, boost side stereo instruments and low bass
            let vocal_bleed = self.vocals.volume * 0.5;
            let out_l = side * 1.4 + mid * vocal_bleed;
            let out_r = -side * 1.4 + mid * vocal_bleed;
            return (out_l, out_r);
        }

        // 3. Proportional Stem Fader Mix
        let vocal_gain = self.vocals.volume;
        let drum_gain = self.drums.volume;
        let bass_gain = self.bass.volume;
        let other_gain = self.other.volume;

        let comp_mid = mid * (vocal_gain * 0.5 + drum_gain * 0.3 + bass_gain * 0.2);
        let comp_side = side * other_gain;

        let out_l = comp_mid + comp_side;
        let out_r = comp_mid - comp_side;

        (out_l, out_r)
    }

    /// Mix active stem buffers into output stereo slice starting at given frame offset
    pub fn mix_into_slice(&self, frame_offset: usize, output: &mut [f32]) -> bool {
        if !self.enabled || !self.is_separated {
            return false;
        }

        let num_frames = output.len() / 2;
        let any_solo = self.vocals.solo || self.drums.solo || self.bass.solo || self.other.solo;

        output.fill(0.0);

        let stems = [&self.vocals, &self.drums, &self.bass, &self.other];

        for stem in stems {
            let is_active = if any_solo {
                stem.solo
            } else {
                !stem.muted && stem.volume > 0.001
            };

            if !is_active || stem.buffer.is_empty() {
                continue;
            }

            let start_sample = frame_offset * 2;
            let end_sample = (frame_offset + num_frames) * 2;

            if start_sample >= stem.buffer.len() {
                continue;
            }

            let available_end = end_sample.min(stem.buffer.len());
            let available_samples = available_end - start_sample;

            let pan_l = ((1.0 - stem.pan) * 0.5).clamp(0.0, 1.0) * stem.volume;
            let pan_r = ((1.0 + stem.pan) * 0.5).clamp(0.0, 1.0) * stem.volume;

            for i in 0..(available_samples / 2) {
                let s_l = stem.buffer[start_sample + i * 2];
                let s_r = stem.buffer[start_sample + i * 2 + 1];

                output[i * 2] += s_l * pan_l;
                output[i * 2 + 1] += s_r * pan_r;
            }
        }

        true
    }
}
