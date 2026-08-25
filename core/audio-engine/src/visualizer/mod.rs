use rustfft::{num_complex::Complex, FftPlanner};
use serde::{Deserialize, Serialize};
use std::f32::consts::PI;
use std::sync::{Arc, Mutex};

pub const NUM_SPECTRUM_BINS: usize = 64;
pub const WAVEFORM_SAMPLES: usize = 256;
const FFT_SIZE: usize = 1024;

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct VisualizerData {
    pub spectrum: Vec<f32>,     // 64 log-spaced normalized magnitude bins [0.0, 1.0]
    pub waveform: Vec<f32>,     // 256 normalized waveform points [-1.0, 1.0]
    pub peak_l: f32,            // Instant peak left [0.0, 1.0]
    pub peak_r: f32,            // Instant peak right [0.0, 1.0]
    pub rms_l: f32,             // RMS level left
    pub rms_r: f32,             // RMS level right
    pub orbit_azimuth_deg: f32, // Live 8D orbit angle
    pub orbit_distance_m: f32,  // Live 8D distance
}

impl VisualizerData {
    pub fn empty() -> Self {
        Self {
            spectrum: vec![0.0; NUM_SPECTRUM_BINS],
            waveform: vec![0.0; WAVEFORM_SAMPLES],
            peak_l: 0.0,
            peak_r: 0.0,
            rms_l: 0.0,
            rms_r: 0.0,
            orbit_azimuth_deg: 0.0,
            orbit_distance_m: 1.5,
        }
    }
}

pub struct AudioVisualizer {
    fft_buffer: Vec<f32>,
    fft_window: Vec<f32>,
    smoothed_spectrum: Vec<f32>,
    waveform_snapshot: Vec<f32>,
    latest_data: Arc<Mutex<VisualizerData>>,
    sample_rate: f32,
    log_bin_indices: Vec<(usize, usize)>,
}

impl AudioVisualizer {
    pub fn new(sample_rate: f32) -> Self {
        let sr = sample_rate.max(8000.0);
        let mut window = vec![0.0f32; FFT_SIZE];
        for i in 0..FFT_SIZE {
            window[i] = 0.5 * (1.0 - (2.0 * PI * i as f32 / (FFT_SIZE as f32 - 1.0)).cos());
        }

        let mut analyzer = Self {
            fft_buffer: Vec::with_capacity(FFT_SIZE * 2),
            fft_window: window,
            smoothed_spectrum: vec![0.0; NUM_SPECTRUM_BINS],
            waveform_snapshot: vec![0.0; WAVEFORM_SAMPLES],
            latest_data: Arc::new(Mutex::new(VisualizerData::empty())),
            sample_rate: sr,
            log_bin_indices: Vec::new(),
        };

        analyzer.compute_log_bins();
        analyzer
    }

    pub fn get_data_handle(&self) -> Arc<Mutex<VisualizerData>> {
        self.latest_data.clone()
    }

    fn compute_log_bins(&mut self) {
        self.log_bin_indices.clear();
        let min_freq = 20.0f32;
        let max_freq = (self.sample_rate * 0.5).min(20000.0);
        let bin_res = self.sample_rate / FFT_SIZE as f32;

        for i in 0..NUM_SPECTRUM_BINS {
            let f_low = min_freq * (max_freq / min_freq).powf(i as f32 / NUM_SPECTRUM_BINS as f32);
            let f_high = min_freq * (max_freq / min_freq).powf((i + 1) as f32 / NUM_SPECTRUM_BINS as f32);

            let k_start = ((f_low / bin_res).floor() as usize).clamp(1, FFT_SIZE / 2 - 2);
            let k_end = ((f_high / bin_res).ceil() as usize).clamp(k_start + 1, FFT_SIZE / 2 - 1);

            self.log_bin_indices.push((k_start, k_end));
        }
    }

    #[inline]
    pub fn push_samples(
        &mut self,
        interleaved_buffer: &[f32],
        orbit_azimuth: f32,
        orbit_dist: f32,
    ) {
        let num_frames = interleaved_buffer.len() / 2;
        if num_frames == 0 {
            return;
        }

        let mut peak_l = 0.0f32;
        let mut peak_r = 0.0f32;
        let mut sum_sq_l = 0.0f32;
        let mut sum_sq_r = 0.0f32;

        for i in 0..num_frames {
            let l = interleaved_buffer[i * 2];
            let r = interleaved_buffer[i * 2 + 1];

            peak_l = peak_l.max(l.abs());
            peak_r = peak_r.max(r.abs());
            sum_sq_l += l * l;
            sum_sq_r += r * r;

            let mono = (l + r) * 0.5;
            self.fft_buffer.push(mono);
        }

        let rms_l = (sum_sq_l / num_frames as f32).sqrt();
        let rms_r = (sum_sq_r / num_frames as f32).sqrt();

        // Waveform downsample snapshot
        let step = (num_frames / WAVEFORM_SAMPLES).max(1);
        for i in 0..WAVEFORM_SAMPLES {
            let idx = (i * step).min(num_frames - 1);
            self.waveform_snapshot[i] = (interleaved_buffer[idx * 2] + interleaved_buffer[idx * 2 + 1]) * 0.5;
        }

        // Compute FFT when enough samples are available
        if self.fft_buffer.len() >= FFT_SIZE {
            let start = self.fft_buffer.len() - FFT_SIZE;
            let mut complex_buf = Vec::with_capacity(FFT_SIZE);

            for i in 0..FFT_SIZE {
                let sample = self.fft_buffer[start + i];
                let w = self.fft_window[i];
                complex_buf.push(Complex::new(sample * w, 0.0));
            }

            let mut planner = FftPlanner::new();
            let fft = planner.plan_fft_forward(FFT_SIZE);
            fft.process(&mut complex_buf);

            // Compute magnitude for each log bin
            for (bin_idx, &(k_start, k_end)) in self.log_bin_indices.iter().enumerate() {
                let mut max_mag = 0.0f32;
                for k in k_start..k_end {
                    let c = complex_buf[k];
                    let mag = (c.re * c.re + c.im * c.im).sqrt();
                    max_mag = max_mag.max(mag);
                }

                // Convert to dB scale with normalization
                let mag_db = (20.0 * (max_mag / (FFT_SIZE as f32 * 0.5)).max(1e-5).log10() + 60.0) / 60.0;
                let target = mag_db.clamp(0.0, 1.0);

                // Smooth exponential falloff
                if target > self.smoothed_spectrum[bin_idx] {
                    self.smoothed_spectrum[bin_idx] = target;
                } else {
                    self.smoothed_spectrum[bin_idx] = 0.85 * self.smoothed_spectrum[bin_idx] + 0.15 * target;
                }
            }

            // Keep buffer bounded
            self.fft_buffer.drain(0..start);
        }

        // Publish to shared handle
        if let Ok(mut data) = self.latest_data.try_lock() {
            data.spectrum.copy_from_slice(&self.smoothed_spectrum);
            data.waveform.copy_from_slice(&self.waveform_snapshot);
            data.peak_l = peak_l;
            data.peak_r = peak_r;
            data.rms_l = rms_l;
            data.rms_r = rms_r;
            data.orbit_azimuth_deg = orbit_azimuth;
            data.orbit_distance_m = orbit_dist;
        }
    }
}
