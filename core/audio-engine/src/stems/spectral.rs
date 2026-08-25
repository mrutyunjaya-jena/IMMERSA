use rustfft::{num_complex::Complex, FftPlanner};
use std::f32::consts::PI;

const FFT_SIZE: usize = 2048;
const HOP_SIZE: usize = 512;

pub struct SpectralSeparationOutput {
    pub vocals: Vec<f32>,
    pub drums: Vec<f32>,
    pub bass: Vec<f32>,
    pub other: Vec<f32>,
}

/// Modular AI / DSP Stem Separator Interface
pub trait StemSeparator: Send + Sync {
    fn separate(
        &self,
        audio: &[f32],
        sample_rate: f32,
        progress_cb: Option<Box<dyn Fn(f32) + Send>>,
    ) -> Result<SpectralSeparationOutput, String>;
}

/// Native Ultra-Fast Spectral Separation Engine
pub struct FastSpectralSeparator {
    fft_size: usize,
    hop_size: usize,
}

impl FastSpectralSeparator {
    pub fn new() -> Self {
        Self {
            fft_size: FFT_SIZE,
            hop_size: HOP_SIZE,
        }
    }
}

impl StemSeparator for FastSpectralSeparator {
    fn separate(
        &self,
        audio: &[f32],
        sample_rate: f32,
        progress_cb: Option<Box<dyn Fn(f32) + Send>>,
    ) -> Result<SpectralSeparationOutput, String> {
        let total_samples = audio.len();
        if total_samples < self.fft_size * 2 {
            return Err("Audio buffer too short for separation".to_string());
        }

        let num_frames = total_samples / 2;
        let mut vocals = vec![0.0f32; total_samples];
        let mut drums = vec![0.0f32; total_samples];
        let mut bass = vec![0.0f32; total_samples];
        let mut other = vec![0.0f32; total_samples];

        let mut planner = FftPlanner::new();
        let fft_forward = planner.plan_fft_forward(self.fft_size);
        let fft_inverse = planner.plan_fft_inverse(self.fft_size);

        // Precompute Hann window
        let mut window = vec![0.0f32; self.fft_size];
        for i in 0..self.fft_size {
            window[i] = 0.5 * (1.0 - (2.0 * PI * i as f32 / (self.fft_size as f32 - 1.0)).cos());
        }

        let total_hops = (num_frames.saturating_sub(self.fft_size)) / self.hop_size + 1;
        let bin_hz = sample_rate / self.fft_size as f32;

        let mut buf_l = vec![Complex::new(0.0f32, 0.0f32); self.fft_size];
        let mut buf_r = vec![Complex::new(0.0f32, 0.0f32); self.fft_size];

        let mut voc_l = vec![Complex::new(0.0f32, 0.0f32); self.fft_size];
        let mut voc_r = vec![Complex::new(0.0f32, 0.0f32); self.fft_size];
        let mut drm_l = vec![Complex::new(0.0f32, 0.0f32); self.fft_size];
        let mut drm_r = vec![Complex::new(0.0f32, 0.0f32); self.fft_size];
        let mut bas_l = vec![Complex::new(0.0f32, 0.0f32); self.fft_size];
        let mut bas_r = vec![Complex::new(0.0f32, 0.0f32); self.fft_size];
        let mut oth_l = vec![Complex::new(0.0f32, 0.0f32); self.fft_size];
        let mut oth_r = vec![Complex::new(0.0f32, 0.0f32); self.fft_size];

        let norm = 1.0 / (self.fft_size as f32 * 1.5);

        for hop_idx in 0..total_hops {
            let start_frame = hop_idx * self.hop_size;
            if start_frame + self.fft_size > num_frames {
                break;
            }

            // Fill windowed frames
            for i in 0..self.fft_size {
                let sample_idx = (start_frame + i) * 2;
                let w = window[i];
                buf_l[i] = Complex::new(audio[sample_idx] * w, 0.0);
                buf_r[i] = Complex::new(audio[sample_idx + 1] * w, 0.0);
            }

            fft_forward.process(&mut buf_l);
            fft_forward.process(&mut buf_r);

            // Spectral Masking
            for k in 0..self.fft_size {
                let freq = k as f32 * bin_hz;
                let c_l = buf_l[k];
                let c_r = buf_r[k];

                let _mag_l = (c_l.re * c_l.re + c_l.im * c_l.im).sqrt();
                let _mag_r = (c_r.re * c_r.re + c_r.im * c_r.im).sqrt();
                let mag_mid = ((c_l.re + c_r.re).powi(2) + (c_l.im + c_r.im).powi(2)).sqrt() * 0.5;
                let mag_side = ((c_l.re - c_r.re).powi(2) + (c_l.im - c_r.im).powi(2)).sqrt() * 0.5;

                // Center-channel panning ratio (1.0 = pure center/mono, 0.0 = pure wide stereo)
                let center_ratio = if (mag_mid + mag_side) > 1e-6 {
                    (mag_mid / (mag_mid + mag_side)).powi(2)
                } else {
                    0.5
                };

                // Frequency band heuristics:
                // 1. Bass: < 220 Hz
                let is_bass = if freq <= 220.0 {
                    1.0
                } else if freq <= 320.0 {
                    (320.0 - freq) / 100.0
                } else {
                    0.0
                };

                // 2. Vocals: 250 Hz - 4500 Hz with high center correlation
                let is_vocal_freq = if freq >= 200.0 && freq <= 4500.0 {
                    let band_weight = if freq >= 400.0 && freq <= 2800.0 { 1.0 } else { 0.7 };
                    band_weight * center_ratio.clamp(0.0, 1.0)
                } else {
                    0.05 * center_ratio
                };

                // 3. Drums: Transient & high/mid percussive energy (>4500 Hz or low side correlation)
                let is_drum = if freq > 4500.0 && center_ratio > 0.4 {
                    0.6
                } else if is_bass > 0.5 && center_ratio > 0.6 {
                    0.4
                } else {
                    0.15
                };

                // Soft mask normalization
                let sum_weights = (is_vocal_freq + is_bass + is_drum + 0.3).max(1e-6);
                let w_voc = (is_vocal_freq / sum_weights).clamp(0.0, 1.0);
                let w_bas = (is_bass / sum_weights).clamp(0.0, 1.0);
                let w_drm = (is_drum / sum_weights).clamp(0.0, 1.0);
                let w_oth = (1.0 - (w_voc + w_bas + w_drm)).clamp(0.0, 1.0);

                voc_l[k] = c_l * w_voc;
                voc_r[k] = c_r * w_voc;
                drm_l[k] = c_l * w_drm;
                drm_r[k] = c_r * w_drm;
                bas_l[k] = c_l * w_bas;
                bas_r[k] = c_r * w_bas;
                oth_l[k] = c_l * w_oth;
                oth_r[k] = c_r * w_oth;
            }

            // Inverse FFT
            fft_inverse.process(&mut voc_l);
            fft_inverse.process(&mut voc_r);
            fft_inverse.process(&mut drm_l);
            fft_inverse.process(&mut drm_r);
            fft_inverse.process(&mut bas_l);
            fft_inverse.process(&mut bas_r);
            fft_inverse.process(&mut oth_l);
            fft_inverse.process(&mut oth_r);

            // Overlap-Add to output buffers
            for i in 0..self.fft_size {
                let sample_idx = (start_frame + i) * 2;
                let w = window[i] * norm;

                vocals[sample_idx] += voc_l[i].re * w;
                vocals[sample_idx + 1] += voc_r[i].re * w;

                drums[sample_idx] += drm_l[i].re * w;
                drums[sample_idx + 1] += drm_r[i].re * w;

                bass[sample_idx] += bas_l[i].re * w;
                bass[sample_idx + 1] += bas_r[i].re * w;

                other[sample_idx] += oth_l[i].re * w;
                other[sample_idx + 1] += oth_r[i].re * w;
            }

            if hop_idx % 25 == 0 {
                if let Some(ref cb) = progress_cb {
                    let p = (hop_idx as f32 / total_hops as f32).clamp(0.0, 1.0);
                    cb(p);
                }
            }
        }

        if let Some(ref cb) = progress_cb {
            cb(1.0);
        }

        Ok(SpectralSeparationOutput {
            vocals,
            drums,
            bass,
            other,
        })
    }
}
