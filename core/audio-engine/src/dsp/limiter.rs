use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Limiter {
    pub enabled: bool,
    pub ceiling_db: f32, // e.g. -0.1 dBFS
    pub release_ms: f32, // e.g. 50.0 ms
    #[serde(skip)]
    sample_rate: f32,
    #[serde(skip)]
    gain: f32,
}

impl Limiter {
    pub fn new(sample_rate: f32) -> Self {
        Self {
            enabled: true,
            ceiling_db: -0.1,
            release_ms: 50.0,
            sample_rate: sample_rate.max(8000.0),
            gain: 1.0,
        }
    }

    pub fn set_sample_rate(&mut self, sample_rate: f32) {
        self.sample_rate = sample_rate.max(8000.0);
    }

    /// Smooth hyperbolic tangent soft-clipper to prevent digital overs
    #[inline(always)]
    fn soft_clip(&self, sample: f32, ceiling: f32) -> f32 {
        if sample.abs() <= ceiling * 0.8 {
            sample
        } else {
            // Cubic soft saturation approaching ceiling
            let sign = if sample >= 0.0 { 1.0 } else { -1.0 };
            let abs = sample.abs();
            let knee = ceiling * 0.8;
            let ratio = (abs - knee) / (ceiling * 2.0);
            let compressed = knee + (ceiling - knee) * (ratio / (1.0 + ratio.abs()));
            sign * compressed.min(ceiling)
        }
    }

    #[inline(always)]
    pub fn process_stereo(&mut self, left: f32, right: f32) -> (f32, f32) {
        if !self.enabled {
            return (left, right);
        }

        let ceiling_linear = 10.0f32.powf(self.ceiling_db / 20.0);
        let peak = left.abs().max(right.abs());

        // Fast peak attack, smooth exponential release
        let target_gain = if peak > ceiling_linear && peak > 1e-6 {
            ceiling_linear / peak
        } else {
            1.0
        };

        if target_gain < self.gain {
            // Instant attack
            self.gain = target_gain;
        } else {
            // Smooth release
            let release_coeff = (-1.0 / (self.release_ms * 0.001 * self.sample_rate)).exp();
            self.gain = target_gain + release_coeff * (self.gain - target_gain);
        }

        let limited_l = left * self.gain;
        let limited_r = right * self.gain;

        // Apply final soft-clip safety ceiling
        (
            self.soft_clip(limited_l, ceiling_linear),
            self.soft_clip(limited_r, ceiling_linear),
        )
    }
}
