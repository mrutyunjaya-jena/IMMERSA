use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Compressor {
    pub enabled: bool,
    pub threshold_db: f32, // -60.0 to 0.0 dB
    pub ratio: f32,        // 1.0 to 20.0 (e.g. 4.0 = 4:1)
    pub attack_ms: f32,    // 0.1 to 200.0 ms
    pub release_ms: f32,   // 10.0 to 1000.0 ms
    pub knee_db: f32,      // 0.0 to 20.0 dB
    pub makeup_gain_db: f32, // 0.0 to 24.0 dB
    #[serde(skip)]
    sample_rate: f32,
    #[serde(skip)]
    envelope: f32,
    #[serde(skip)]
    gain_reduction_linear: f32,
}

impl Compressor {
    pub fn new(sample_rate: f32) -> Self {
        Self {
            enabled: false,
            threshold_db: -18.0,
            ratio: 3.5,
            attack_ms: 15.0,
            release_ms: 120.0,
            knee_db: 4.0,
            makeup_gain_db: 2.0,
            sample_rate: sample_rate.max(8000.0),
            envelope: -100.0,
            gain_reduction_linear: 1.0,
        }
    }

    pub fn set_sample_rate(&mut self, sample_rate: f32) {
        self.sample_rate = sample_rate.max(8000.0);
    }

    pub fn get_gain_reduction_db(&self) -> f32 {
        if self.gain_reduction_linear > 1e-6 {
            20.0 * self.gain_reduction_linear.log10()
        } else {
            -60.0
        }
    }

    #[inline(always)]
    pub fn process_stereo(&mut self, left: f32, right: f32) -> (f32, f32) {
        if !self.enabled {
            self.gain_reduction_linear = 1.0;
            return (left, right);
        }

        // Sidechain input: peak of left and right channels
        let input_peak = left.abs().max(right.abs()).max(1e-9);
        let input_db = 20.0 * input_peak.log10();

        // Calculate attack / release coefficients
        let attack_coeff = (-1.0 / (self.attack_ms * 0.001 * self.sample_rate)).exp();
        let release_coeff = (-1.0 / (self.release_ms * 0.001 * self.sample_rate)).exp();

        // Envelope detection
        if input_db > self.envelope {
            self.envelope = input_db + attack_coeff * (self.envelope - input_db);
        } else {
            self.envelope = input_db + release_coeff * (self.envelope - input_db);
        }

        // Soft-knee characteristic curve
        let half_knee = self.knee_db * 0.5;
        let diff = self.envelope - self.threshold_db;

        let target_gain_db = if half_knee > 0.0 && diff > -half_knee && diff < half_knee {
            // Within soft knee transition
            let x = diff + half_knee;
            let ratio_term = (1.0 / self.ratio) - 1.0;
            (ratio_term * (x * x)) / (4.0 * half_knee)
        } else if diff >= half_knee {
            // Above knee
            (self.threshold_db + diff / self.ratio) - self.envelope
        } else {
            // Below threshold
            0.0
        };

        // Linear gain multiplier + makeup gain
        let makeup_linear = 10.0f32.powf(self.makeup_gain_db / 20.0);
        let gr_linear = 10.0f32.powf(target_gain_db / 20.0);
        self.gain_reduction_linear = gr_linear;

        let total_gain = gr_linear * makeup_linear;
        (left * total_gain, right * total_gain)
    }
}
