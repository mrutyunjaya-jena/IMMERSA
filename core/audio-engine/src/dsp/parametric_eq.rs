use super::biquad::{BiquadCoefficients, BiquadFilter, FilterType};
use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ParametricBand {
    pub enabled: bool,
    pub filter_type: FilterTypeSerialize,
    pub frequency: f32,
    pub gain_db: f32,
    pub q: f32,
    #[serde(skip)]
    pub filter: BiquadFilter,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum FilterTypeSerialize {
    Peaking,
    LowShelf,
    HighShelf,
    LowPass,
    HighPass,
    BandPass,
    Notch,
}

impl From<FilterTypeSerialize> for FilterType {
    fn from(f: FilterTypeSerialize) -> Self {
        match f {
            FilterTypeSerialize::Peaking => FilterType::Peaking,
            FilterTypeSerialize::LowShelf => FilterType::LowShelf,
            FilterTypeSerialize::HighShelf => FilterType::HighShelf,
            FilterTypeSerialize::LowPass => FilterType::LowPass,
            FilterTypeSerialize::HighPass => FilterType::HighPass,
            FilterTypeSerialize::BandPass => FilterType::BandPass,
            FilterTypeSerialize::Notch => FilterType::Notch,
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ParametricEq {
    pub enabled: bool,
    pub bands: Vec<ParametricBand>,
    #[serde(skip)]
    sample_rate: f32,
}

impl ParametricEq {
    pub fn new(sample_rate: f32) -> Self {
        let mut eq = Self {
            enabled: true,
            bands: Vec::new(),
            sample_rate,
        };

        // Initialize with default 5-band master curve
        eq.add_band(FilterTypeSerialize::HighPass, 30.0, 0.0, 0.707);
        eq.add_band(FilterTypeSerialize::LowShelf, 100.0, 0.0, 0.707);
        eq.add_band(FilterTypeSerialize::Peaking, 1000.0, 0.0, 1.414);
        eq.add_band(FilterTypeSerialize::HighShelf, 10000.0, 0.0, 0.707);
        eq.add_band(FilterTypeSerialize::LowPass, 20000.0, 0.0, 0.707);

        eq
    }

    pub fn set_sample_rate(&mut self, sample_rate: f32) {
        if (self.sample_rate - sample_rate).abs() > 1.0 {
            self.sample_rate = sample_rate;
            self.update_all_bands();
        }
    }

    pub fn add_band(
        &mut self,
        filter_type: FilterTypeSerialize,
        frequency: f32,
        gain_db: f32,
        q: f32,
    ) {
        let mut filter = BiquadFilter::new();
        let coeffs = BiquadCoefficients::calculate(
            filter_type.into(),
            self.sample_rate,
            frequency,
            gain_db,
            q,
        );
        filter.set_coefficients(coeffs);

        self.bands.push(ParametricBand {
            enabled: true,
            filter_type,
            frequency,
            gain_db,
            q,
            filter,
        });
    }

    pub fn update_band(
        &mut self,
        index: usize,
        filter_type: FilterTypeSerialize,
        frequency: f32,
        gain_db: f32,
        q: f32,
    ) {
        if let Some(band) = self.bands.get_mut(index) {
            band.filter_type = filter_type;
            band.frequency = frequency.clamp(20.0, 22000.0);
            band.gain_db = gain_db.clamp(-24.0, 24.0);
            band.q = q.clamp(0.1, 10.0);
            let coeffs = BiquadCoefficients::calculate(
                band.filter_type.into(),
                self.sample_rate,
                band.frequency,
                band.gain_db,
                band.q,
            );
            band.filter.set_coefficients(coeffs);
        }
    }

    pub fn update_all_bands(&mut self) {
        for band in &mut self.bands {
            let coeffs = BiquadCoefficients::calculate(
                band.filter_type.into(),
                self.sample_rate,
                band.frequency,
                band.gain_db,
                band.q,
            );
            band.filter.set_coefficients(coeffs);
        }
    }

    #[inline(always)]
    pub fn process_stereo(&mut self, mut left: f32, mut right: f32) -> (f32, f32) {
        if !self.enabled {
            return (left, right);
        }

        for band in &mut self.bands {
            if band.enabled {
                let (l, r) = band.filter.process_stereo(left, right);
                left = l;
                right = r;
            }
        }

        (left, right)
    }
}
