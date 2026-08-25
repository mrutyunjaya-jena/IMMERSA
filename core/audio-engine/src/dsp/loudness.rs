use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct LoudnessNormalizer {
    pub enabled: bool,
    pub target_lufs: f32, // e.g. -14.0 LUFS
    #[serde(skip)]
    current_gain: f32,
    #[serde(skip)]
    short_term_energy: f32,
}

impl LoudnessNormalizer {
    pub fn new() -> Self {
        Self {
            enabled: false,
            target_lufs: -14.0,
            current_gain: 1.0,
            short_term_energy: 0.0,
        }
    }

    #[inline(always)]
    pub fn process_stereo(&mut self, left: f32, right: f32) -> (f32, f32) {
        if !self.enabled {
            return (left, right);
        }

        // Instantaneous power
        let power = left * left + right * right;
        self.short_term_energy = 0.9995 * self.short_term_energy + 0.0005 * power;

        if self.short_term_energy > 1e-7 {
            let current_db = 10.0 * (self.short_term_energy * 0.5).log10();
            let error = self.target_lufs - current_db;
            let target_gain = 10.0f32.powf((error * 0.1).clamp(-6.0, 6.0) / 20.0);
            self.current_gain = 0.9999 * self.current_gain + 0.0001 * target_gain;
        }

        (left * self.current_gain, right * self.current_gain)
    }
}
