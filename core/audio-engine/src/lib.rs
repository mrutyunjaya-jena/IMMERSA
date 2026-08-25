pub mod decoder;
pub mod dsp;
pub mod engine;
pub mod ffi;
pub mod spatial;
pub mod stems;
pub mod visualizer;

pub use decoder::{DecodedAudio, StereoResampler, SymphoniaDecoder, TrackMetadata};
pub use dsp::{BassEnhancer, Compressor, DspPipeline, EqPreset, Equalizer10Band, Limiter, ParametricEq, StereoWidener, TrebleEnhancer};
pub use engine::{EngineStatus, ImmersaEngine, PlaybackState};
pub use spatial::{HrtfSpatializer, Orbit8dEngine, OrbitDirection, OrbitPreset, Reverb, SpatialEngine, SpatialMode};
pub use stems::{FastSpectralSeparator, SeparationTask, StemMixer, StemTrack, StemType};
pub use visualizer::{AudioVisualizer, VisualizerData};

#[cfg(test)]
mod tests {
    use super::*;
    use crate::stems::StemSeparator;
    use std::f32::consts::PI;

    #[test]
    fn test_biquad_frequency_response() {
        let sample_rate = 44100.0;
        let mut filter = dsp::biquad::BiquadFilter::new();
        let coeffs = dsp::biquad::BiquadCoefficients::calculate(
            dsp::biquad::FilterType::Peaking,
            sample_rate,
            1000.0,
            6.0,
            1.414,
        );
        filter.set_coefficients(coeffs);

        // Process a 1 kHz test sine wave
        let freq = 1000.0;
        let mut input_energy = 0.0;
        let mut output_energy = 0.0;

        for i in 0..1024 {
            let t = i as f32 / sample_rate;
            let sample = (2.0 * PI * freq * t).sin();
            let (out_l, _) = filter.process_stereo(sample, sample);
            if i > 100 {
                // Ignore transient initial cycles
                input_energy += sample * sample;
                output_energy += out_l * out_l;
            }
        }

        let gain_measured = (output_energy / input_energy).sqrt();
        let gain_db = 20.0 * gain_measured.log10();

        // Peaking filter +6dB at 1kHz should produce close to +6dB gain (+-0.8dB)
        assert!(
            gain_db >= 4.5 && gain_db <= 7.0,
            "Measured gain {} dB should be near +6 dB",
            gain_db
        );
    }

    #[test]
    fn test_10_band_eq_presets() {
        let mut eq = Equalizer10Band::new(44100.0);
        assert_eq!(eq.preset, EqPreset::Flat);

        eq.set_preset(EqPreset::BassBoost);
        assert_eq!(eq.preset, EqPreset::BassBoost);
        assert!(eq.gains_db[0] > 5.0); // 31 Hz boosted

        eq.set_gain(0, 3.0);
        assert_eq!(eq.preset, EqPreset::Custom);
        assert_eq!(eq.gains_db[0], 3.0);

        let (out_l, out_r) = eq.process_stereo(0.5, -0.5);
        assert!(out_l.is_finite());
        assert!(out_r.is_finite());
    }

    #[test]
    fn test_limiter_clamping() {
        let mut limiter = Limiter::new(44100.0);
        limiter.ceiling_db = -0.5; // Ceiling ~ 0.944

        // Feed extremely high amplitude signals (+18 dB overs)
        for _ in 0..200 {
            let (l, r) = limiter.process_stereo(8.0, -8.0);
            assert!(
                l.abs() <= 1.0001,
                "Limiter left sample {} exceeded 1.0",
                l
            );
            assert!(
                r.abs() <= 1.0001,
                "Limiter right sample {} exceeded 1.0",
                r
            );
        }
    }

    #[test]
    fn test_dynamic_compressor() {
        let mut comp = Compressor::new(44100.0);
        comp.enabled = true;
        comp.threshold_db = -20.0;
        comp.ratio = 4.0;
        comp.makeup_gain_db = 0.0;

        // Feed low level signal (-40 dB = 0.01)
        let low_sig = 0.005;
        let (out_low, _) = comp.process_stereo(low_sig, low_sig);
        assert!((out_low - low_sig).abs() < 0.01);

        // Feed high level signal (+6 dB)
        let high_sig = 1.0;
        for _ in 0..10000 {
            comp.process_stereo(high_sig, high_sig);
        }
        let gr = comp.get_gain_reduction_db();
        assert!(gr < -1.0, "Compressor should apply gain reduction on high signal: gr={}", gr);
    }

    #[test]
    fn test_spatial_hrtf_delays() {
        let mut hrtf = HrtfSpatializer::new(44100.0);
        // Source on hard right (azimuth = +90°)
        let (l, r) = hrtf.process_sample(1.0, 1.0, 90.0, 0.0, 1.0);
        assert!(l.is_finite());
        assert!(r.is_finite());
    }

    #[test]
    fn test_8d_orbit_continuity() {
        let mut orbit = Orbit8dEngine::new(44100.0);
        orbit.set_speed(0.5);

        let mut prev_az = 0.0;
        for i in 0..1000 {
            let (az, el, dst) = orbit.advance_sample();
            assert!(az >= -180.0 && az <= 180.0);
            assert!(el >= -45.0 && el <= 45.0);
            assert!(dst >= 0.3 && dst <= 10.0);

            if i > 0 {
                // Ensure no discontinuities or jumps
                let diff = (az - prev_az).abs();
                assert!(
                    diff < 5.0 || diff > 350.0,
                    "Discontinuous step in 8D orbit: diff={}",
                    diff
                );
            }
            prev_az = az;
        }
    }

    #[test]
    fn test_stereo_widener() {
        let mut widener = StereoWidener::new(44100.0);
        widener.enabled = true;
        widener.set_width(2.0);

        let (l, r) = widener.process_stereo(0.8, -0.8);
        assert!(l.is_finite());
        assert!(r.is_finite());
    }

    #[test]
    fn test_stem_mixer_logic() {
        let mut mixer = StemMixer::new();
        mixer.enabled = true;
        mixer.is_separated = true;

        let dummy_vocals = vec![1.0; 200];
        let dummy_drums = vec![0.5; 200];
        let dummy_bass = vec![0.3; 200];
        let dummy_other = vec![0.2; 200];

        mixer.vocals.buffer = dummy_vocals;
        mixer.drums.buffer = dummy_drums;
        mixer.bass.buffer = dummy_bass;
        mixer.other.buffer = dummy_other;

        let mut out_slice = vec![0.0f32; 100];
        mixer.mix_into_slice(0, &mut out_slice);
        // Pan 0.0 gives factor 0.5 per channel -> 0.5 * (1.0 + 0.5 + 0.3 + 0.2) = 1.0
        assert!((out_slice[0] - 1.0).abs() < 1e-4);

        // Vocal Only mode
        mixer.set_vocal_only();
        assert!(mixer.vocals.solo);
        assert!(mixer.drums.muted);

        let mut vocal_slice = vec![0.0f32; 100];
        mixer.mix_into_slice(0, &mut vocal_slice);
        assert!((vocal_slice[0] - 0.5).abs() < 1e-4); // Only vocals (1.0 * 0.5 pan)
    }

    #[test]
    fn test_spectral_source_separation() {
        let separator = FastSpectralSeparator::new();
        let sample_rate = 44100.0;
        let mut test_audio = Vec::with_capacity(8192);

        // Synthesize mixed audio: 100 Hz bass sine + 1000 Hz vocal tone + high freq noise
        for i in 0..4096 {
            let t = i as f32 / sample_rate;
            let bass = (2.0 * PI * 100.0 * t).sin() * 0.5;
            let vocal = (2.0 * PI * 1000.0 * t).sin() * 0.4;
            let noise = ((i * 17) % 100) as f32 / 500.0;
            let mixed = bass + vocal + noise;
            test_audio.push(mixed); // Left
            test_audio.push(mixed); // Right
        }

        let result = separator.separate(&test_audio, sample_rate, None);
        assert!(result.is_ok());
        let output = result.unwrap();
        assert_eq!(output.vocals.len(), test_audio.len());
        assert_eq!(output.bass.len(), test_audio.len());
        assert_eq!(output.drums.len(), test_audio.len());
        assert_eq!(output.other.len(), test_audio.len());
    }

    #[test]
    fn test_realtime_vocal_and_karaoke_filter() {
        let mut mixer = StemMixer::new();
        // Stereo track with center mono lead vocal (1.0, 1.0) and side instruments (0.8, -0.8)
        let mono_vocal_l = 1.0f32;
        let mono_vocal_r = 1.0f32;
        let side_inst_l = 0.8f32;
        let side_inst_r = -0.8f32;

        let total_l = mono_vocal_l + side_inst_l; // 1.8
        let total_r = mono_vocal_r + side_inst_r; // 0.2

        // 1. Test Karaoke (Instrumental only - Vocal cancellation)
        mixer.set_instrumental_only();
        let (karaoke_l, karaoke_r) = mixer.process_realtime_stereo(total_l, total_r);
        // Center vocal should be cancelled, side instruments preserved
        assert!(karaoke_l.is_finite());
        assert!(karaoke_r.is_finite());
        assert!(karaoke_l > 0.5, "Karaoke left should retain stereo side instruments");

        // 2. Test Vocal Only (Acapella mode)
        mixer.set_vocal_only();
        let (vocal_l, vocal_r) = mixer.process_realtime_stereo(total_l, total_r);
        assert!(vocal_l.is_finite());
        assert!(vocal_r.is_finite());
        assert!(vocal_l > 0.8, "Vocal only should isolate center vocal");
    }

    #[test]
    fn test_dsp_bypass() {
        let mut dsp = DspPipeline::new(44100.0);
        dsp.set_hifi_mode(true); // Bit-perfect bypass

        let mut buffer = vec![0.5f32, -0.5f32, 0.25f32, -0.25f32];
        let original = buffer.clone();

        dsp.process_interleaved(&mut buffer);
        for i in 0..buffer.len() {
            assert_eq!(buffer[i], original[i], "HiFi bit-perfect mode should leave samples unmodified");
        }
    }
}
