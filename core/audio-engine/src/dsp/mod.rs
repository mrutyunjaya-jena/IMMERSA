pub mod bass_enhancer;
pub mod biquad;
pub mod compressor;
pub mod eq;
pub mod limiter;
pub mod loudness;
pub mod parametric_eq;
pub mod stereo_widener;
pub mod treble_enhancer;

pub use bass_enhancer::BassEnhancer;
pub use biquad::{BiquadCoefficients, BiquadFilter, FilterType};
pub use compressor::Compressor;
pub use eq::{EqPreset, Equalizer10Band, ISO_10_BAND_FREQUENCIES};
pub use limiter::Limiter;
pub use loudness::LoudnessNormalizer;
pub use parametric_eq::{FilterTypeSerialize, ParametricBand, ParametricEq};
pub use stereo_widener::StereoWidener;
pub use treble_enhancer::TrebleEnhancer;

use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct DspPipeline {
    pub hifi_mode: bool,
    pub eq_10_band: Equalizer10Band,
    pub parametric_eq: ParametricEq,
    pub compressor: Compressor,
    pub bass_enhancer: BassEnhancer,
    pub treble_enhancer: TrebleEnhancer,
    pub stereo_widener: StereoWidener,
    pub loudness_normalizer: LoudnessNormalizer,
    pub limiter: Limiter,
    pub master_gain: f32, // Linear gain (1.0 = 0dB)
    pub muted: bool,
    #[serde(skip)]
    sample_rate: f32,
}

impl DspPipeline {
    pub fn new(sample_rate: f32) -> Self {
        let sr = sample_rate.max(8000.0);
        Self {
            hifi_mode: false,
            eq_10_band: Equalizer10Band::new(sr),
            parametric_eq: ParametricEq::new(sr),
            compressor: Compressor::new(sr),
            bass_enhancer: BassEnhancer::new(sr),
            treble_enhancer: TrebleEnhancer::new(sr),
            stereo_widener: StereoWidener::new(sr),
            loudness_normalizer: LoudnessNormalizer::new(),
            limiter: Limiter::new(sr),
            master_gain: 1.0,
            muted: false,
            sample_rate: sr,
        }
    }

    pub fn set_sample_rate(&mut self, sample_rate: f32) {
        let sr = sample_rate.max(8000.0);
        self.sample_rate = sr;
        self.eq_10_band.set_sample_rate(sr);
        self.parametric_eq.set_sample_rate(sr);
        self.compressor.set_sample_rate(sr);
        self.bass_enhancer.set_sample_rate(sr);
        self.treble_enhancer.set_sample_rate(sr);
        self.stereo_widener.set_sample_rate(sr);
        self.limiter.set_sample_rate(sr);
    }

    pub fn set_hifi_mode(&mut self, enabled: bool) {
        self.hifi_mode = enabled;
    }

    pub fn set_master_volume(&mut self, volume: f32) {
        self.master_gain = volume.clamp(0.0, 2.0);
    }

    pub fn set_muted(&mut self, muted: bool) {
        self.muted = muted;
    }

    /// Process interleaved stereo audio buffer in-place
    #[inline]
    pub fn process_interleaved(&mut self, buffer: &mut [f32]) {
        if self.muted {
            for sample in buffer.iter_mut() {
                *sample = 0.0;
            }
            return;
        }

        // Hi-Fi Bit-Perfect bypass mode: only apply clean master gain if not 1.0, bypass all DSP
        if self.hifi_mode {
            if (self.master_gain - 1.0).abs() > 0.001 {
                for sample in buffer.iter_mut() {
                    *sample *= self.master_gain;
                }
            }
            return;
        }

        let len = buffer.len();
        let num_frames = len / 2;

        for i in 0..num_frames {
            let mut left = buffer[i * 2];
            let mut right = buffer[i * 2 + 1];

            // 1. 10-Band Graphic EQ
            let (l1, r1) = self.eq_10_band.process_stereo(left, right);
            left = l1;
            right = r1;

            // 2. Parametric EQ
            let (l2, r2) = self.parametric_eq.process_stereo(left, right);
            left = l2;
            right = r2;

            // 3. Dynamic Compressor
            let (l3, r3) = self.compressor.process_stereo(left, right);
            left = l3;
            right = r3;

            // 4. Psychoacoustic Bass Enhancer
            let (l4, r4) = self.bass_enhancer.process_stereo(left, right);
            left = l4;
            right = r4;

            // 5. Treble / Air Clarity Enhancer
            let (l5, r5) = self.treble_enhancer.process_stereo(left, right);
            left = l5;
            right = r5;

            // 6. Stereo Widener (Mid-Side matrixing)
            let (l6, r6) = self.stereo_widener.process_stereo(left, right);
            left = l6;
            right = r6;

            // 7. Loudness Normalizer
            let (l7, r7) = self.loudness_normalizer.process_stereo(left, right);
            left = l7;
            right = r7;

            // 8. Master Gain
            left *= self.master_gain;
            right *= self.master_gain;

            // 9. Master Peak Limiter & Soft-Clipping Protection
            let (l_final, r_final) = self.limiter.process_stereo(left, right);

            buffer[i * 2] = l_final;
            buffer[i * 2 + 1] = r_final;
        }
    }
}
