use super::biquad::{BiquadCoefficients, BiquadFilter, FilterType};
use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct TrebleEnhancer {
    pub enabled: bool,
    pub amount: f32,       // 0.0 to 1.0 (clarity & air intensity)
    pub cutoff_hz: f32,    // Air frequency threshold (e.g. 5000.0 to 12000.0 Hz)
    pub brilliance: f32,   // High-harmonic sheen (0.0 to 1.0)
    #[serde(skip)]
    high_pass: BiquadFilter,
    #[serde(skip)]
    high_shelf: BiquadFilter,
    #[serde(skip)]
    sample_rate: f32,
}

impl TrebleEnhancer {
    pub fn new(sample_rate: f32) -> Self {
        let mut enhancer = Self {
            enabled: false,
            amount: 0.4,
            cutoff_hz: 6500.0,
            brilliance: 0.5,
            high_pass: BiquadFilter::new(),
            high_shelf: BiquadFilter::new(),
            sample_rate: sample_rate.max(8000.0),
        };
        enhancer.update_filters();
        enhancer
    }

    pub fn set_sample_rate(&mut self, sample_rate: f32) {
        self.sample_rate = sample_rate.max(8000.0);
        self.update_filters();
    }

    pub fn set_amount(&mut self, amount: f32) {
        self.amount = amount.clamp(0.0, 1.0);
    }

    fn update_filters(&mut self) {
        let hp_coeffs = BiquadCoefficients::calculate(
            FilterType::HighPass,
            self.sample_rate,
            self.cutoff_hz,
            0.0,
            0.707,
        );
        self.high_pass.set_coefficients(hp_coeffs);

        let hs_coeffs = BiquadCoefficients::calculate(
            FilterType::HighShelf,
            self.sample_rate,
            12000.0,
            4.0 * self.brilliance,
            0.707,
        );
        self.high_shelf.set_coefficients(hs_coeffs);
    }

    #[inline(always)]
    fn air_saturate(&self, sample: f32) -> f32 {
        // Asymmetrical soft saturation to add air shimmer
        let x = sample.clamp(-1.0, 1.0);
        if x > 0.0 {
            x - 0.2 * x * x
        } else {
            x + 0.1 * x * x
        }
    }

    #[inline(always)]
    pub fn process_stereo(&mut self, left: f32, right: f32) -> (f32, f32) {
        if !self.enabled || self.amount <= 0.001 {
            return (left, right);
        }

        // Extract high frequencies
        let (high_l, high_r) = self.high_pass.process_stereo(left, right);

        // Add subtle harmonic sparkle
        let air_l = self.air_saturate(high_l);
        let air_r = self.air_saturate(high_r);

        let (sheen_l, sheen_r) = self.high_shelf.process_stereo(air_l, air_r);

        let mix = self.amount * 0.7;
        (left + sheen_l * mix, right + sheen_r * mix)
    }
}
