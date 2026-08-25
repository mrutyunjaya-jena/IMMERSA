use crate::decoder::{SymphoniaDecoder, TrackMetadata};
use crate::dsp::{DspPipeline, EqPreset};
use crate::spatial::{OrbitDirection, OrbitPreset, SpatialEngine, SpatialMode};
use crate::stems::{SeparationTask, StemMixer};
use crate::visualizer::{AudioVisualizer, VisualizerData};
use cpal::traits::{DeviceTrait, HostTrait, StreamTrait};
use cpal::{SampleFormat, Stream, StreamConfig};
use serde::{Deserialize, Serialize};
use std::f32::consts::PI;
use std::sync::atomic::{AtomicBool, AtomicUsize, Ordering};
use std::sync::{Arc, Mutex};

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum PlaybackState {
    Stopped,
    Playing,
    Paused,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct EngineStatus {
    pub state: PlaybackState,
    pub position_seconds: f64,
    pub duration_seconds: f64,
    pub sample_rate: u32,
    pub channels: u32,
    pub buffer_size: u32,
    pub output_device: String,
    pub volume: f32,
    pub hifi_mode: bool,
    pub dsp_active: bool,
    pub eq_active: bool,
    pub spatial_mode: SpatialMode,
    pub is_separated: bool,
    pub is_vocal_only: bool,
    pub is_instrumental_only: bool,
    pub current_track: Option<TrackMetadata>,
}

pub struct ImmersaEngine {
    state: Arc<Mutex<PlaybackState>>,
    position_frames: Arc<AtomicUsize>,
    total_frames: Arc<AtomicUsize>,
    audio_buffer: Arc<Mutex<Vec<f32>>>,
    current_metadata: Arc<Mutex<Option<TrackMetadata>>>,
    pub dsp_pipeline: Arc<Mutex<DspPipeline>>,
    pub spatial_engine: Arc<Mutex<SpatialEngine>>,
    pub stem_mixer: Arc<Mutex<StemMixer>>,
    pub visualizer: Arc<Mutex<AudioVisualizer>>,
    pub visualizer_data: Arc<Mutex<VisualizerData>>,
    pub separation_task: SeparationTask,
    target_sample_rate: u32,
    device_name: Arc<Mutex<String>>,
    _cpal_stream: Option<Stream>,
    is_device_active: Arc<AtomicBool>,
}

impl ImmersaEngine {
    pub fn new() -> Self {
        let sample_rate = 44100;
        let dsp = Arc::new(Mutex::new(DspPipeline::new(sample_rate as f32)));
        let spatial = Arc::new(Mutex::new(SpatialEngine::new(sample_rate as f32)));
        let stems = Arc::new(Mutex::new(StemMixer::new()));
        let viz = AudioVisualizer::new(sample_rate as f32);
        let viz_data = viz.get_data_handle();
        let viz_arc = Arc::new(Mutex::new(viz));

        let mut engine = Self {
            state: Arc::new(Mutex::new(PlaybackState::Stopped)),
            position_frames: Arc::new(AtomicUsize::new(0)),
            total_frames: Arc::new(AtomicUsize::new(0)),
            audio_buffer: Arc::new(Mutex::new(Vec::new())),
            current_metadata: Arc::new(Mutex::new(None)),
            dsp_pipeline: dsp,
            spatial_engine: spatial,
            stem_mixer: stems,
            visualizer: viz_arc,
            visualizer_data: viz_data,
            separation_task: SeparationTask::new(),
            target_sample_rate: sample_rate,
            device_name: Arc::new(Mutex::new("Default Output".to_string())),
            _cpal_stream: None,
            is_device_active: Arc::new(AtomicBool::new(false)),
        };

        engine.init_audio_device();
        engine
    }

    fn init_audio_device(&mut self) {
        let host = cpal::default_host();
        let device = match host.default_output_device() {
            Some(d) => d,
            None => {
                eprintln!("[IMMERSA] No default audio output device found");
                return;
            }
        };

        if let Ok(name) = device.name() {
            if let Ok(mut dev_name) = self.device_name.lock() {
                *dev_name = name;
            }
        }

        let default_config = match device.default_output_config() {
            Ok(c) => c,
            Err(e) => {
                eprintln!("[IMMERSA] Failed to get default output config: {}", e);
                return;
            }
        };

        let sample_rate = default_config.sample_rate().0;
        self.target_sample_rate = sample_rate;

        if let Ok(mut dsp) = self.dsp_pipeline.lock() {
            dsp.set_sample_rate(sample_rate as f32);
        }
        if let Ok(mut spatial) = self.spatial_engine.lock() {
            spatial.set_sample_rate(sample_rate as f32);
        }

        let state_clone = self.state.clone();
        let pos_clone = self.position_frames.clone();
        let total_clone = self.total_frames.clone();
        let buf_clone = self.audio_buffer.clone();
        let dsp_clone = self.dsp_pipeline.clone();
        let spatial_clone = self.spatial_engine.clone();
        let stem_clone = self.stem_mixer.clone();
        let viz_clone = self.visualizer.clone();

        let config: StreamConfig = default_config.clone().into();
        let channels = config.channels as usize;

        let err_fn = |err| eprintln!("[IMMERSA Audio Thread Error] {}", err);

        let stream_result = match default_config.sample_format() {
            SampleFormat::F32 => device.build_output_stream(
                &config,
                move |data: &mut [f32], _: &cpal::OutputCallbackInfo| {
                    Self::audio_callback_f32(
                        data,
                        channels,
                        &state_clone,
                        &pos_clone,
                        &total_clone,
                        &buf_clone,
                        &dsp_clone,
                        &spatial_clone,
                        &stem_clone,
                        &viz_clone,
                    );
                },
                err_fn,
                None,
            ),
            SampleFormat::I16 => device.build_output_stream(
                &config,
                move |data: &mut [i16], _: &cpal::OutputCallbackInfo| {
                    let mut float_buf = vec![0.0f32; data.len()];
                    Self::audio_callback_f32(
                        &mut float_buf,
                        channels,
                        &state_clone,
                        &pos_clone,
                        &total_clone,
                        &buf_clone,
                        &dsp_clone,
                        &spatial_clone,
                        &stem_clone,
                        &viz_clone,
                    );
                    for (i, sample) in float_buf.iter().enumerate() {
                        data[i] = (sample * 32767.0).clamp(-32768.0, 32767.0) as i16;
                    }
                },
                err_fn,
                None,
            ),
            SampleFormat::U16 => device.build_output_stream(
                &config,
                move |data: &mut [u16], _: &cpal::OutputCallbackInfo| {
                    let mut float_buf = vec![0.0f32; data.len()];
                    Self::audio_callback_f32(
                        &mut float_buf,
                        channels,
                        &state_clone,
                        &pos_clone,
                        &total_clone,
                        &buf_clone,
                        &dsp_clone,
                        &spatial_clone,
                        &stem_clone,
                        &viz_clone,
                    );
                    for (i, sample) in float_buf.iter().enumerate() {
                        let s = (sample * 32767.0).clamp(-32768.0, 32767.0);
                        data[i] = (s + 32768.0) as u16;
                    }
                },
                err_fn,
                None,
            ),
            _ => Err(cpal::BuildStreamError::StreamConfigNotSupported),
        };

        match stream_result {
            Ok(stream) => {
                let _ = stream.play();
                self._cpal_stream = Some(stream);
                self.is_device_active.store(true, Ordering::SeqCst);
            }
            Err(e) => {
                eprintln!("[IMMERSA] Could not initialize real-time audio stream: {}", e);
            }
        }
    }

    fn audio_callback_f32(
        data: &mut [f32],
        _channels: usize,
        state: &Arc<Mutex<PlaybackState>>,
        position: &Arc<AtomicUsize>,
        total_frames: &Arc<AtomicUsize>,
        audio_buffer: &Arc<Mutex<Vec<f32>>>,
        dsp: &Arc<Mutex<DspPipeline>>,
        spatial: &Arc<Mutex<SpatialEngine>>,
        stems: &Arc<Mutex<StemMixer>>,
        visualizer: &Arc<Mutex<AudioVisualizer>>,
    ) {
        data.fill(0.0);

        let current_state = if let Ok(s) = state.try_lock() {
            *s
        } else {
            return;
        };

        if current_state != PlaybackState::Playing {
            return;
        }

        let num_output_frames = data.len() / 2;
        let cur_pos = position.load(Ordering::Relaxed);
        let total = total_frames.load(Ordering::Relaxed);

        if cur_pos >= total || total == 0 {
            if let Ok(mut s) = state.try_lock() {
                *s = PlaybackState::Stopped;
            }
            return;
        }

        let mut frames_to_read = num_output_frames;
        if cur_pos + frames_to_read > total {
            frames_to_read = total - cur_pos;
        }

        let mut rendered = false;

        // Try mixing separated stems first if enabled
        if let Ok(stem_lock) = stems.try_lock() {
            if stem_lock.enabled && stem_lock.is_separated {
                rendered = stem_lock.mix_into_slice(cur_pos, &mut data[0..frames_to_read * 2]);
            }
        }

        // Otherwise copy from master decoded buffer
        if !rendered {
            if let Ok(buf) = audio_buffer.try_lock() {
                let start_idx = cur_pos * 2;
                let end_idx = start_idx + frames_to_read * 2;
                if end_idx <= buf.len() {
                    data[0..frames_to_read * 2].copy_from_slice(&buf[start_idx..end_idx]);
                }
            }

            // Apply real-time center-channel vocal extraction or cancellation
            if let Ok(stem_lock) = stems.try_lock() {
                if stem_lock.enabled {
                    for i in 0..frames_to_read {
                        let in_l = data[i * 2];
                        let in_r = data[i * 2 + 1];
                        let (out_l, out_r) = stem_lock.process_realtime_stereo(in_l, in_r);
                        data[i * 2] = out_l;
                        data[i * 2 + 1] = out_r;
                    }
                }
            }
        }

        // Apply Real-Time DSP Pipeline (10-Band EQ, Bass/Treble, Compressor, Widener, Limiter)
        if let Ok(mut dsp_proc) = dsp.try_lock() {
            dsp_proc.process_interleaved(&mut data[0..frames_to_read * 2]);
        }

        // Apply Immersive Spatial & 8D Engine (HRTF, ITD/ILD, 8D Orbit, Reverb)
        let mut orbit_az = 0.0f32;
        let mut orbit_dst = 1.5f32;
        if let Ok(mut spatial_proc) = spatial.try_lock() {
            let (az, _el, dst) = spatial_proc.orbit_8d.get_current_state();
            orbit_az = az;
            orbit_dst = dst;
            spatial_proc.process_interleaved(&mut data[0..frames_to_read * 2]);
        }

        // Feed Audio Visualizer Stream
        if let Ok(mut viz) = visualizer.try_lock() {
            viz.push_samples(&data[0..frames_to_read * 2], orbit_az, orbit_dst);
        }

        // Advance playback position
        position.store(cur_pos + frames_to_read, Ordering::Relaxed);
    }

    pub fn load_file(&mut self, path: &str) -> Result<TrackMetadata, String> {
        let decoded = SymphoniaDecoder::decode_file(path, self.target_sample_rate)?;

        if let Ok(mut buf) = self.audio_buffer.lock() {
            *buf = decoded.samples;
        }

        let num_frames = (decoded.duration_seconds * decoded.sample_rate as f64) as usize;
        self.total_frames.store(num_frames, Ordering::SeqCst);
        self.position_frames.store(0, Ordering::SeqCst);

        if let Ok(mut st) = self.stem_mixer.lock() {
            st.is_separated = false;
            st.enabled = false;
        }

        if let Ok(mut cur) = self.current_metadata.lock() {
            *cur = Some(decoded.metadata.clone());
        }

        Ok(decoded.metadata)
    }

    /// Generate an internal DSP diagnostic test tone for verification
    pub fn generate_test_tone(&self, tone_type: i32, frequency_hz: f32, duration_sec: f32) {
        let sr = self.target_sample_rate.max(44100);
        let num_frames = (duration_sec * sr as f32) as usize;
        let mut samples = vec![0.0f32; num_frames * 2];

        let freq = frequency_hz.clamp(20.0, 20000.0);

        for i in 0..num_frames {
            let t = i as f32 / sr as f32;
            let (l, r) = match tone_type {
                // 0: Pure Sine Wave
                0 => {
                    let s = (2.0 * PI * freq * t).sin() * 0.7;
                    (s, s)
                }
                // 1: Stereo Sweep (Left to Right)
                1 => {
                    let s = (2.0 * PI * freq * t).sin() * 0.7;
                    let pan = (t / duration_sec).clamp(0.0, 1.0);
                    (s * (1.0 - pan), s * pan)
                }
                // 2: Multi-tone Chord (Bass + Mid + Treble)
                2 => {
                    let s_bass = (2.0 * PI * 80.0 * t).sin() * 0.35;
                    let s_mid = (2.0 * PI * 1000.0 * t).sin() * 0.30;
                    let s_treb = (2.0 * PI * 8000.0 * t).sin() * 0.25;
                    let s = s_bass + s_mid + s_treb;
                    (s, s)
                }
                // 3: Overdriven Signal (+6dB) to test Limiter Soft-Clipping
                3 => {
                    let s = (2.0 * PI * freq * t).sin() * 2.0;
                    (s, s)
                }
                _ => {
                    let s = (2.0 * PI * 440.0 * t).sin() * 0.7;
                    (s, s)
                }
            };

            samples[i * 2] = l;
            samples[i * 2 + 1] = r;
        }

        if let Ok(mut buf) = self.audio_buffer.lock() {
            *buf = samples;
        }

        self.total_frames.store(num_frames, Ordering::SeqCst);
        self.position_frames.store(0, Ordering::SeqCst);
        self.play();
    }

    pub fn play(&self) {
        if let Ok(mut s) = self.state.lock() {
            *s = PlaybackState::Playing;
        }
    }

    pub fn pause(&self) {
        if let Ok(mut s) = self.state.lock() {
            *s = PlaybackState::Paused;
        }
    }

    pub fn stop(&self) {
        if let Ok(mut s) = self.state.lock() {
            *s = PlaybackState::Stopped;
        }
        self.position_frames.store(0, Ordering::SeqCst);
    }

    pub fn seek(&self, seconds: f64) {
        let total = self.total_frames.load(Ordering::SeqCst);
        let target_frame = (seconds * self.target_sample_rate as f64) as usize;
        let clamped = target_frame.min(total);
        self.position_frames.store(clamped, Ordering::SeqCst);
    }

    pub fn set_volume(&self, volume: f32) {
        if let Ok(mut dsp) = self.dsp_pipeline.lock() {
            dsp.set_master_volume(volume);
        }
    }

    pub fn set_hifi_mode(&self, enabled: bool) {
        if let Ok(mut dsp) = self.dsp_pipeline.lock() {
            dsp.set_hifi_mode(enabled);
        }
        if let Ok(mut spatial) = self.spatial_engine.lock() {
            if enabled {
                spatial.set_mode(SpatialMode::Off);
            }
        }
    }

    pub fn set_spatial_mode(&self, mode: SpatialMode) {
        if let Ok(mut spatial) = self.spatial_engine.lock() {
            spatial.set_mode(mode);
        }
    }

    pub fn set_8d_speed(&self, speed_hz: f32) {
        if let Ok(mut spatial) = self.spatial_engine.lock() {
            spatial.orbit_8d.set_speed(speed_hz);
        }
    }

    pub fn set_8d_radius(&self, radius_m: f32) {
        if let Ok(mut spatial) = self.spatial_engine.lock() {
            spatial.orbit_8d.set_radius(radius_m);
        }
    }

    pub fn set_8d_direction(&self, dir: OrbitDirection) {
        if let Ok(mut spatial) = self.spatial_engine.lock() {
            spatial.orbit_8d.set_direction(dir);
        }
    }

    pub fn set_8d_preset(&self, preset: OrbitPreset) {
        if let Ok(mut spatial) = self.spatial_engine.lock() {
            spatial.orbit_8d.apply_preset(preset);
        }
    }

    pub fn set_eq_band(&self, band_index: usize, gain_db: f32) {
        if let Ok(mut dsp) = self.dsp_pipeline.lock() {
            dsp.eq_10_band.set_gain(band_index, gain_db);
        }
    }

    pub fn set_eq_preset(&self, preset: EqPreset) {
        if let Ok(mut dsp) = self.dsp_pipeline.lock() {
            dsp.eq_10_band.set_preset(preset);
        }
    }

    pub fn separate_stems_async<F>(&self, on_complete: F)
    where
        F: FnOnce(Result<(), String>) + Send + 'static,
    {
        let raw_samples = match self.audio_buffer.lock() {
            Ok(b) => b.clone(),
            Err(_) => {
                on_complete(Err("Failed to lock audio buffer".to_string()));
                return;
            }
        };

        if raw_samples.is_empty() {
            on_complete(Err("No audio loaded to separate".to_string()));
            return;
        }

        let stem_mixer_clone = self.stem_mixer.clone();
        let sr = self.target_sample_rate as f32;

        self.separation_task.start_async(raw_samples, sr, move |res| match res {
            Ok(output) => {
                if let Ok(mut mixer) = stem_mixer_clone.lock() {
                    mixer.vocals.buffer = output.vocals;
                    mixer.drums.buffer = output.drums;
                    mixer.bass.buffer = output.bass;
                    mixer.other.buffer = output.other;
                    mixer.is_separated = true;
                    mixer.enabled = true;
                    mixer.reset_mix();
                }
                on_complete(Ok(()));
            }
            Err(e) => on_complete(Err(e)),
        });
    }

    pub fn get_status(&self) -> EngineStatus {
        let state = self.state.lock().map(|s| *s).unwrap_or(PlaybackState::Stopped);
        let pos_frames = self.position_frames.load(Ordering::Relaxed);
        let total = self.total_frames.load(Ordering::Relaxed);
        let pos_sec = if self.target_sample_rate > 0 {
            pos_frames as f64 / self.target_sample_rate as f64
        } else {
            0.0
        };
        let dur_sec = if self.target_sample_rate > 0 {
            total as f64 / self.target_sample_rate as f64
        } else {
            0.0
        };

        let (vol, hifi) = self
            .dsp_pipeline
            .lock()
            .map(|d| (d.master_gain, d.hifi_mode))
            .unwrap_or((1.0, false));

        let sp_mode = self
            .spatial_engine
            .lock()
            .map(|s| s.mode)
            .unwrap_or(SpatialMode::Off);

        let (sep, voc_only, inst_only) = self
            .stem_mixer
            .lock()
            .map(|s| (s.is_separated, s.is_vocal_only, s.is_instrumental_only))
            .unwrap_or((false, false, false));

        let cur_meta = self.current_metadata.lock().ok().and_then(|m| m.clone());
        let dev_name = self.device_name.lock().map(|d| d.clone()).unwrap_or("Default".to_string());

        EngineStatus {
            state,
            position_seconds: pos_sec,
            duration_seconds: dur_sec,
            sample_rate: self.target_sample_rate,
            channels: 2,
            buffer_size: 512,
            output_device: dev_name,
            volume: vol,
            hifi_mode: hifi,
            dsp_active: !hifi,
            eq_active: !hifi,
            spatial_mode: sp_mode,
            is_separated: sep,
            is_vocal_only: voc_only,
            is_instrumental_only: inst_only,
            current_track: cur_meta,
        }
    }

    pub fn get_visualizer_data(&self) -> VisualizerData {
        self.visualizer_data
            .lock()
            .map(|d| d.clone())
            .unwrap_or_else(|_| VisualizerData::empty())
    }
}
