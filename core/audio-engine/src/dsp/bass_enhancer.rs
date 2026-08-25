use super::biquad::{BiquadCoefficients, BiquadFilter, FilterType};
use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct BassEnhancer {
    pub enabled: bool,
    pub amount: f32,       // 0.0 to 1.0 (mix intensity)
    pub cutoff_hz: f32,    // Sub-bass split frequency (e.g. 60.0 to 160.0 Hz)
    pub harmonics: f32,    // 0.0 to 1.0 (psychoacoustic harmonic synthesis)
    #[serde(skip)]
    low_pass: BiquadFilter,
    #[serde(skip)]
    band_pass: BiquadFilter,
    #[serde(skip)]
    sample_rate: f32,
}

impl BassEnhancer {
    pub fn new(sample_rate: f32) -> Self {
        let mut enhancer = Self {
            enabled: false,
            amount: 0.5,
            cutoff_hz: 100.0,
            harmonics: 0.4,
            low_pass: BiquadFilter::new(),
            band_pass: BiquadFilter::new(),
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

    pub fn set_cutoff(&mut self, cutoff_hz: f32) {
        self.cutoff_hz = cutoff_hz.clamp(40.0, 250.0);
        self.update_filters();
    }

    fn update_filters(&mut self) {
        let lp_coeffs = BiquadCoefficients::calculate(
            FilterType::LowPass,
            self.sample_rate,
            self.cutoff_hz,
            0.0,
            0.707,
        );
        self.low_pass.set_coefficients(lp_coeffs);

        // Bandpass tuned to 2nd & 3rd harmonic perception range (120 - 280 Hz)
        let bp_coeffs = BiquadCoefficients::calculate(
            FilterType::BandPass,
            self.sample_rate,
            self.cutoff_hz * 1.8,
            0.0,
            1.2,
        );
        self.band_pass.set_coefficients(bp_coeffs);
    }

    #[inline(always)]
    fn generate_harmonics(&self, sample: f32) -> f32 {
        // Non-linear polynomial saturation to generate 2nd and 3rd harmonics
        // f(x) = x + 0.5*x^2 - 0.2*x^3
        let x = sample.clamp(-1.5, 1.5);
        let h2 = x * x * 0.45; // 2nd harmonic (octave)
        let h3 = x * x * x * 0.15; // 3rd harmonic
        (h2 + h3) * self.harmonics
    }

    #[inline(always)]
    pub fn process_stereo(&mut self, left: f32, right: f32) -> (f32, f32) {
        if !self.enabled || self.amount <= 0.001 {
            return (left, right);
        }

        // Extract sub-bass
        let (sub_l, sub_r) = self.low_pass.process_stereo(left, right);

        // Synthesize psychoacoustic harmonics
        let harm_l = self.generate_harmonics(sub_l);
        let harm_r = self.generate_harmonics(sub_r);

        // Filter synthesized harmonics through ear-resonant bandpass
        let (shaped_l, shaped_r) = self.band_pass.process_stereo(harm_l, harm_r);

        let boost_factor = self.amount * 1.2;
        let enhanced_l = left + (sub_l * 0.5 + shaped_l) * boost_factor;
        let enhanced_r = right + (sub_r * 0.5 + shaped_r) * boost_factor;

        (enhanced_l, enhanced_r)
    }
}
