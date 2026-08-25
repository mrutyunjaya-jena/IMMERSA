use crate::decoder::TrackMetadata;
use crate::dsp::eq::EqPreset;
use crate::engine::ImmersaEngine;
use crate::spatial::{OrbitDirection, OrbitPreset, SpatialMode};
use crate::stems::StemType;
use std::ffi::{CStr, CString};
use std::os::raw::c_char;

#[no_mangle]
pub extern "C" fn immersa_engine_create() -> *mut ImmersaEngine {
    let engine = Box::new(ImmersaEngine::new());
    Box::into_raw(engine)
}

#[no_mangle]
pub extern "C" fn immersa_engine_destroy(engine: *mut ImmersaEngine) {
    if !engine.is_null() {
        unsafe {
            let _ = Box::from_raw(engine);
        }
    }
}

#[no_mangle]
pub extern "C" fn immersa_load_file(
    engine: *mut ImmersaEngine,
    path: *const c_char,
) -> *mut c_char {
    if engine.is_null() || path.is_null() {
        return to_c_string("{\"error\": \"Null pointer\"}");
    }

    let c_str = unsafe { CStr::from_ptr(path) };
    let path_str = match c_str.to_str() {
        Ok(s) => s,
        Err(_) => return to_c_string("{\"error\": \"Invalid UTF-8 string\"}"),
    };

    let engine = unsafe { &mut *engine };
    match engine.load_file(path_str) {
        Ok(meta) => {
            let json = serde_json::to_string(&meta).unwrap_or_else(|_| "{}".to_string());
            to_c_string(&json)
        }
        Err(e) => {
            let json = serde_json::json!({ "error": e }).to_string();
            to_c_string(&json)
        }
    }
}

#[no_mangle]
pub extern "C" fn immersa_play(engine: *mut ImmersaEngine) {
    if !engine.is_null() {
        let engine = unsafe { &*engine };
        engine.play();
    }
}

#[no_mangle]
pub extern "C" fn immersa_pause(engine: *mut ImmersaEngine) {
    if !engine.is_null() {
        let engine = unsafe { &*engine };
        engine.pause();
    }
}

#[no_mangle]
pub extern "C" fn immersa_stop(engine: *mut ImmersaEngine) {
    if !engine.is_null() {
        let engine = unsafe { &*engine };
        engine.stop();
    }
}

#[no_mangle]
pub extern "C" fn immersa_seek(engine: *mut ImmersaEngine, seconds: f64) {
    if !engine.is_null() {
        let engine = unsafe { &*engine };
        engine.seek(seconds);
    }
}

#[no_mangle]
pub extern "C" fn immersa_set_volume(engine: *mut ImmersaEngine, volume: f32) {
    if !engine.is_null() {
        let engine = unsafe { &*engine };
        engine.set_volume(volume);
    }
}

#[no_mangle]
pub extern "C" fn immersa_set_hifi_mode(engine: *mut ImmersaEngine, enabled: bool) {
    if !engine.is_null() {
        let engine = unsafe { &*engine };
        engine.set_hifi_mode(enabled);
    }
}

#[no_mangle]
pub extern "C" fn immersa_set_spatial_mode(engine: *mut ImmersaEngine, mode_idx: i32) {
    if !engine.is_null() {
        let engine = unsafe { &*engine };
        let mode = match mode_idx {
            0 => SpatialMode::Off,
            1 => SpatialMode::Stereo,
            2 => SpatialMode::Wide,
            3 => SpatialMode::Spatial,
            4 => SpatialMode::Immersive,
            5 => SpatialMode::EightD,
            _ => SpatialMode::Off,
        };
        engine.set_spatial_mode(mode);
    }
}

#[no_mangle]
pub extern "C" fn immersa_set_8d_speed(engine: *mut ImmersaEngine, speed_hz: f32) {
    if !engine.is_null() {
        let engine = unsafe { &*engine };
        engine.set_8d_speed(speed_hz);
    }
}

#[no_mangle]
pub extern "C" fn immersa_set_8d_radius(engine: *mut ImmersaEngine, radius_m: f32) {
    if !engine.is_null() {
        let engine = unsafe { &*engine };
        engine.set_8d_radius(radius_m);
    }
}

#[no_mangle]
pub extern "C" fn immersa_set_8d_direction(engine: *mut ImmersaEngine, clockwise: bool) {
    if !engine.is_null() {
        let engine = unsafe { &*engine };
        let dir = if clockwise {
            OrbitDirection::Clockwise
        } else {
            OrbitDirection::CounterClockwise
        };
        engine.set_8d_direction(dir);
    }
}

#[no_mangle]
pub extern "C" fn immersa_set_8d_preset(engine: *mut ImmersaEngine, preset_idx: i32) {
    if !engine.is_null() {
        let engine = unsafe { &*engine };
        let preset = match preset_idx {
            0 => OrbitPreset::SlowOrbit,
            1 => OrbitPreset::FastOrbit,
            2 => OrbitPreset::WideOrbit,
            3 => OrbitPreset::CloseOrbit,
            4 => OrbitPreset::Cinematic,
            5 => OrbitPreset::Extreme,
            _ => OrbitPreset::Custom,
        };
        engine.set_8d_preset(preset);
    }
}

#[no_mangle]
pub extern "C" fn immersa_set_eq_band(
    engine: *mut ImmersaEngine,
    band_index: usize,
    gain_db: f32,
) {
    if !engine.is_null() {
        let engine = unsafe { &*engine };
        engine.set_eq_band(band_index, gain_db);
    }
}

#[no_mangle]
pub extern "C" fn immersa_set_eq_preset(engine: *mut ImmersaEngine, preset_idx: i32) {
    if !engine.is_null() {
        let engine = unsafe { &*engine };
        let preset = match preset_idx {
            0 => EqPreset::Flat,
            1 => EqPreset::BassBoost,
            2 => EqPreset::Vocal,
            3 => EqPreset::Rock,
            4 => EqPreset::Pop,
            5 => EqPreset::Classical,
            6 => EqPreset::EDM,
            7 => EqPreset::HipHop,
            8 => EqPreset::Cinema,
            9 => EqPreset::Gaming,
            10 => EqPreset::Audiophile,
            _ => EqPreset::Custom,
        };
        engine.set_eq_preset(preset);
    }
}

#[no_mangle]
pub extern "C" fn immersa_set_bass_enhancer(
    engine: *mut ImmersaEngine,
    enabled: bool,
    amount: f32,
) {
    if !engine.is_null() {
        let engine = unsafe { &*engine };
        if let Ok(mut dsp) = engine.dsp_pipeline.lock() {
            dsp.bass_enhancer.enabled = enabled;
            dsp.bass_enhancer.set_amount(amount);
        }
    }
}

#[no_mangle]
pub extern "C" fn immersa_set_treble_enhancer(
    engine: *mut ImmersaEngine,
    enabled: bool,
    amount: f32,
) {
    if !engine.is_null() {
        let engine = unsafe { &*engine };
        if let Ok(mut dsp) = engine.dsp_pipeline.lock() {
            dsp.treble_enhancer.enabled = enabled;
            dsp.treble_enhancer.set_amount(amount);
        }
    }
}

#[no_mangle]
pub extern "C" fn immersa_set_stereo_widener(
    engine: *mut ImmersaEngine,
    enabled: bool,
    width: f32,
) {
    if !engine.is_null() {
        let engine = unsafe { &*engine };
        if let Ok(mut dsp) = engine.dsp_pipeline.lock() {
            dsp.stereo_widener.enabled = enabled;
            dsp.stereo_widener.set_width(width);
        }
    }
}

#[no_mangle]
pub extern "C" fn immersa_set_compressor(
    engine: *mut ImmersaEngine,
    enabled: bool,
    threshold_db: f32,
    ratio: f32,
) {
    if !engine.is_null() {
        let engine = unsafe { &*engine };
        if let Ok(mut dsp) = engine.dsp_pipeline.lock() {
            dsp.compressor.enabled = enabled;
            dsp.compressor.threshold_db = threshold_db;
            dsp.compressor.ratio = ratio;
        }
    }
}

#[no_mangle]
pub extern "C" fn immersa_set_limiter(
    engine: *mut ImmersaEngine,
    enabled: bool,
    ceiling_db: f32,
) {
    if !engine.is_null() {
        let engine = unsafe { &*engine };
        if let Ok(mut dsp) = engine.dsp_pipeline.lock() {
            dsp.limiter.enabled = enabled;
            dsp.limiter.ceiling_db = ceiling_db;
        }
    }
}

#[no_mangle]
pub extern "C" fn immersa_set_reverb(
    engine: *mut ImmersaEngine,
    enabled: bool,
    room_size: f32,
    wet: f32,
) {
    if !engine.is_null() {
        let engine = unsafe { &*engine };
        if let Ok(mut spatial) = engine.spatial_engine.lock() {
            spatial.reverb.enabled = enabled;
            spatial.reverb.set_room_size(room_size);
            spatial.reverb.wet_mix = wet;
        }
    }
}

#[no_mangle]
pub extern "C" fn immersa_separate_stems(engine: *mut ImmersaEngine) -> bool {
    if !engine.is_null() {
        let engine = unsafe { &*engine };
        engine.separate_stems_async(|_| {});
        true
    } else {
        false
    }
}

#[no_mangle]
pub extern "C" fn immersa_get_separation_progress(engine: *mut ImmersaEngine) -> f32 {
    if !engine.is_null() {
        let engine = unsafe { &*engine };
        engine.separation_task.get_progress()
    } else {
        0.0
    }
}

#[no_mangle]
pub extern "C" fn immersa_set_stem_volume(
    engine: *mut ImmersaEngine,
    stem_idx: i32,
    volume: f32,
) {
    if !engine.is_null() {
        let engine = unsafe { &*engine };
        let stem_type = match stem_idx {
            0 => StemType::Vocals,
            1 => StemType::Drums,
            2 => StemType::Bass,
            3 => StemType::Other,
            _ => return,
        };
        if let Ok(mut mixer) = engine.stem_mixer.lock() {
            if let Some(s) = mixer.get_stem_mut(stem_type) {
                s.volume = volume.clamp(0.0, 2.0);
            }
        }
    }
}

#[no_mangle]
pub extern "C" fn immersa_set_stem_mute(
    engine: *mut ImmersaEngine,
    stem_idx: i32,
    muted: bool,
) {
    if !engine.is_null() {
        let engine = unsafe { &*engine };
        let stem_type = match stem_idx {
            0 => StemType::Vocals,
            1 => StemType::Drums,
            2 => StemType::Bass,
            3 => StemType::Other,
            _ => return,
        };
        if let Ok(mut mixer) = engine.stem_mixer.lock() {
            if let Some(s) = mixer.get_stem_mut(stem_type) {
                s.muted = muted;
            }
        }
    }
}

#[no_mangle]
pub extern "C" fn immersa_set_stem_solo(
    engine: *mut ImmersaEngine,
    stem_idx: i32,
    solo: bool,
) {
    if !engine.is_null() {
        let engine = unsafe { &*engine };
        let stem_type = match stem_idx {
            0 => StemType::Vocals,
            1 => StemType::Drums,
            2 => StemType::Bass,
            3 => StemType::Other,
            _ => return,
        };
        if let Ok(mut mixer) = engine.stem_mixer.lock() {
            if let Some(s) = mixer.get_stem_mut(stem_type) {
                s.solo = solo;
            }
        }
    }
}

#[no_mangle]
pub extern "C" fn immersa_set_vocal_only(engine: *mut ImmersaEngine) {
    if !engine.is_null() {
        let engine = unsafe { &*engine };
        if let Ok(mut mixer) = engine.stem_mixer.lock() {
            mixer.set_vocal_only();
        }
    }
}

#[no_mangle]
pub extern "C" fn immersa_set_instrumental_only(engine: *mut ImmersaEngine) {
    if !engine.is_null() {
        let engine = unsafe { &*engine };
        if let Ok(mut mixer) = engine.stem_mixer.lock() {
            mixer.set_instrumental_only();
        }
    }
}

#[no_mangle]
pub extern "C" fn immersa_reset_stem_mix(engine: *mut ImmersaEngine) {
    if !engine.is_null() {
        let engine = unsafe { &*engine };
        if let Ok(mut mixer) = engine.stem_mixer.lock() {
            mixer.reset_mix();
        }
    }
}

#[no_mangle]
pub extern "C" fn immersa_get_status_json(engine: *mut ImmersaEngine) -> *mut c_char {
    if engine.is_null() {
        return to_c_string("{\"error\": \"Null engine\"}");
    }
    let engine = unsafe { &*engine };
    let status = engine.get_status();
    let json = serde_json::to_string(&status).unwrap_or_else(|_| "{}".to_string());
    to_c_string(&json)
}

#[no_mangle]
pub extern "C" fn immersa_get_visualizer_json(engine: *mut ImmersaEngine) -> *mut c_char {
    if engine.is_null() {
        return to_c_string("{\"error\": \"Null engine\"}");
    }
    let engine = unsafe { &*engine };
    let viz = engine.get_visualizer_data();
    let json = serde_json::to_string(&viz).unwrap_or_else(|_| "{}".to_string());
    to_c_string(&json)
}

#[no_mangle]
pub extern "C" fn immersa_generate_test_tone(
    engine: *mut ImmersaEngine,
    tone_type: i32,
    frequency_hz: f32,
    duration_sec: f32,
) {
    if !engine.is_null() {
        let engine = unsafe { &*engine };
        engine.generate_test_tone(tone_type, frequency_hz, duration_sec);
    }
}

#[no_mangle]
pub extern "C" fn immersa_read_metadata_json(path: *const c_char) -> *mut c_char {
    if path.is_null() {
        return to_c_string("{\"error\": \"Null path\"}");
    }
    let c_str = unsafe { CStr::from_ptr(path) };
    let path_str = match c_str.to_str() {
        Ok(s) => s,
        Err(_) => return to_c_string("{\"error\": \"Invalid UTF-8\"}"),
    };

    match TrackMetadata::read_from_file(path_str) {
        Ok(meta) => {
            let json = serde_json::to_string(&meta).unwrap_or_else(|_| "{}".to_string());
            to_c_string(&json)
        }
        Err(e) => {
            let json = serde_json::json!({ "error": e }).to_string();
            to_c_string(&json)
        }
    }
}

#[no_mangle]
pub extern "C" fn immersa_free_string(s: *mut c_char) {
    if !s.is_null() {
        unsafe {
            let _ = CString::from_raw(s);
        }
    }
}

fn to_c_string(s: &str) -> *mut c_char {
    CString::new(s).unwrap_or_default().into_raw()
}
