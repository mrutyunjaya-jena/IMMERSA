use super::biquad::{BiquadCoefficients, BiquadFilter, FilterType};
use serde::{Deserialize, Serialize};

pub const ISO_10_BAND_FREQUENCIES: [f32; 10] = [
    31.25, 62.5, 125.0, 250.0, 500.0, 1000.0, 2000.0, 4000.0, 8000.0, 16000.0,
];

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum EqPreset {
    Flat,
    BassBoost,
    Vocal,
    Rock,
    Pop,
    Classical,
    EDM,
    HipHop,
    Cinema,
    Gaming,
    Audiophile,
    Custom,
}

impl EqPreset {
    pub fn gains(&self) -> [f32; 10] {
        match self {
            EqPreset::Flat => [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
            EqPreset::BassBoost => [6.5, 6.0, 4.5, 2.0, 0.0, 0.0, 0.0, 0.5, 1.5, 2.5],
            EqPreset::Vocal => [-2.0, -1.5, -1.0, 1.0, 3.0, 4.0, 3.5, 2.0, 0.5, -1.0],
            EqPreset::Rock => [4.5, 3.0, 1.5, 0.0, -1.0, -0.5, 1.5, 3.0, 4.0, 4.5],
            EqPreset::Pop => [-1.5, -1.0, 1.0, 2.5, 3.5, 3.0, 1.5, 0.5, 1.5, 2.0],
            EqPreset::Classical => [4.0, 3.0, 2.0, 1.0, -1.0, -1.0, 0.0, 1.5, 2.5, 3.5],
            EqPreset::EDM => [6.0, 5.0, 2.0, 0.0, -1.5, 1.0, 2.0, 3.0, 4.5, 5.0],
            EqPreset::HipHop => [6.5, 5.5, 3.0, 1.0, -0.5, 0.0, 1.0, 2.0, 3.5, 4.0],
            EqPreset::Cinema => [4.0, 2.5, 0.5, -1.0, -0.5, 1.0, 2.0, 3.5, 4.0, 4.5],
            EqPreset::Gaming => [5.0, 4.0, 1.0, 0.0, 1.5, 3.0, 3.5, 4.0, 4.5, 5.0],
            EqPreset::Audiophile => [0.5, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.5, 1.0],
            EqPreset::Custom => [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Equalizer10Band {
    pub enabled: bool,
    pub gains_db: [f32; 10],
    pub preset: EqPreset,
    #[serde(skip)]
    pub filters: Vec<BiquadFilter>,
    #[serde(skip)]
    sample_rate: f32,
}

impl Equalizer10Band {
    pub fn new(sample_rate: f32) -> Self {
        let mut filters = Vec::with_capacity(10);
        for &freq in &ISO_10_BAND_FREQUENCIES {
            let mut filter = BiquadFilter::new();
            let coeffs = BiquadCoefficients::calculate(
                FilterType::Peaking,
                sample_rate,
                freq,
                0.0,
                1.414, // Bandwidth ~ 1 octave
            );
            filter.set_coefficients(coeffs);
            filters.push(filter);
        }

        Self {
            enabled: true,
            gains_db: [0.0; 10],
            preset: EqPreset::Flat,
            filters,
            sample_rate,
        }
    }

    pub fn set_sample_rate(&mut self, sample_rate: f32) {
        if (self.sample_rate - sample_rate).abs() > 1.0 {
            self.sample_rate = sample_rate;
            self.update_all_coefficients();
        }
    }

    pub fn set_gain(&mut self, band_index: usize, gain_db: f32) {
        if band_index < 10 {
            let clamped = gain_db.clamp(-24.0, 24.0);
            self.gains_db[band_index] = clamped;
            self.preset = EqPreset::Custom;
            self.update_band_coefficients(band_index);
        }
    }

    pub fn set_preset(&mut self, preset: EqPreset) {
        self.preset = preset;
        if preset != EqPreset::Custom {
            self.gains_db = preset.gains();
            self.update_all_coefficients();
        }
    }

    pub fn set_gains(&mut self, gains: [f32; 10]) {
        for (i, &g) in gains.iter().enumerate() {
            self.gains_db[i] = g.clamp(-24.0, 24.0);
        }
        self.preset = EqPreset::Custom;
        self.update_all_coefficients();
    }

    pub fn set_enabled(&mut self, enabled: bool) {
        self.enabled = enabled;
        if !enabled {
            for f in &mut self.filters {
                f.reset();
            }
        }
    }

    fn update_band_coefficients(&mut self, index: usize) {
        let freq = ISO_10_BAND_FREQUENCIES[index];
        let gain = self.gains_db[index];
        let coeffs = BiquadCoefficients::calculate(
            FilterType::Peaking,
            self.sample_rate,
            freq,
            gain,
            1.414,
        );
        self.filters[index].set_coefficients(coeffs);
    }

    fn update_all_coefficients(&mut self) {
        for i in 0..10 {
            self.update_band_coefficients(i);
        }
    }

    #[inline(always)]
    pub fn process_stereo(&mut self, mut left: f32, mut right: f32) -> (f32, f32) {
        if !self.enabled {
            return (left, right);
        }

        for filter in &mut self.filters {
            let (l, r) = filter.process_stereo(left, right);
            left = l;
            right = r;
        }

        (left, right)
    }
}
