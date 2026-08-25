use super::biquad::{BiquadCoefficients, BiquadFilter, FilterType};
use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct StereoWidener {
    pub enabled: bool,
    pub width: f32,       // 0.0 = mono, 1.0 = normal stereo, 2.0 = ultra-wide
    pub bass_mono_cutoff: f32, // Cutoff below which bass is forced mono (prevents phase cancellation)
    #[serde(skip)]
    bass_filter: BiquadFilter,
    #[serde(skip)]
    sample_rate: f32,
}

impl StereoWidener {
    pub fn new(sample_rate: f32) -> Self {
        let mut widener = Self {
            enabled: false,
            width: 1.25,
            bass_mono_cutoff: 140.0,
            bass_filter: BiquadFilter::new(),
            sample_rate: sample_rate.max(8000.0),
        };
        widener.update_filters();
        widener
    }

    pub fn set_sample_rate(&mut self, sample_rate: f32) {
        self.sample_rate = sample_rate.max(8000.0);
        self.update_filters();
    }

    pub fn set_width(&mut self, width: f32) {
        self.width = width.clamp(0.0, 2.5);
    }

    fn update_filters(&mut self) {
        let coeffs = BiquadCoefficients::calculate(
            FilterType::LowPass,
            self.sample_rate,
            self.bass_mono_cutoff,
            0.0,
            0.707,
        );
        self.bass_filter.set_coefficients(coeffs);
    }

    #[inline(always)]
    pub fn process_stereo(&mut self, left: f32, right: f32) -> (f32, f32) {
        if !self.enabled || (self.width - 1.0).abs() < 0.001 {
            return (left, right);
        }

        // Mid-Side decomposition
        let mid = (left + right) * 0.5;
        let side = (left - right) * 0.5;

        // Isolate low frequencies to keep low bass centered (mono-safe)
        let (bass_l, bass_r) = self.bass_filter.process_stereo(left, right);
        let bass_mid = (bass_l + bass_r) * 0.5;

        // Scale the side channel by width factor
        let scaled_side = side * self.width;

        // Recombine mid and scaled side
        let wide_l = mid + scaled_side;
        let wide_r = mid - scaled_side;

        // Keep sub frequencies solid in the center
        let final_l = wide_l * 0.85 + bass_mid * 0.15;
        let final_r = wide_r * 0.85 + bass_mid * 0.15;

        (final_l, final_r)
    }
}
