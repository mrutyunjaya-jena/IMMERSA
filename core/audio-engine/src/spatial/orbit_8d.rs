use serde::{Deserialize, Serialize};
use std::f32::consts::PI;

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum OrbitDirection {
    Clockwise,
    CounterClockwise,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum OrbitPreset {
    SlowOrbit,
    FastOrbit,
    WideOrbit,
    CloseOrbit,
    Cinematic,
    Extreme,
    Custom,
}

impl OrbitPreset {
    pub fn config(&self) -> (f32, f32, f32, f32, f32) {
        // (speed_hz, radius_m, depth, room_reverb, intensity)
        match self {
            OrbitPreset::SlowOrbit => (0.08, 2.2, 0.4, 0.35, 0.8),
            OrbitPreset::FastOrbit => (0.35, 1.6, 0.3, 0.20, 0.9),
            OrbitPreset::WideOrbit => (0.12, 3.8, 0.7, 0.45, 0.95),
            OrbitPreset::CloseOrbit => (0.22, 0.9, 0.2, 0.15, 0.85),
            OrbitPreset::Cinematic => (0.05, 4.5, 0.8, 0.55, 1.0),
            OrbitPreset::Extreme => (0.65, 2.8, 0.6, 0.40, 1.0),
            OrbitPreset::Custom => (0.15, 2.0, 0.5, 0.30, 0.8),
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Orbit8dEngine {
    pub enabled: bool,
    pub speed_hz: f32,       // Revolutions per second (e.g. 0.05 to 1.5 Hz)
    pub direction: OrbitDirection,
    pub radius_m: f32,       // Orbit radius in meters (0.5m to 5.0m)
    pub depth: f32,          // Front/back elliptical eccentricity (0.0 to 1.0)
    pub elevation_swing_deg: f32, // Vertical oscillation range (-45° to +45°)
    pub intensity: f32,      // 0.0 to 1.0 overall wet intensity
    pub preset: OrbitPreset,
    #[serde(skip)]
    current_angle_rad: f32,
    #[serde(skip)]
    elevation_phase_rad: f32,
    #[serde(skip)]
    sample_rate: f32,
}

impl Orbit8dEngine {
    pub fn new(sample_rate: f32) -> Self {
        let mut engine = Self {
            enabled: false,
            speed_hz: 0.12,
            direction: OrbitDirection::Clockwise,
            radius_m: 2.2,
            depth: 0.45,
            elevation_swing_deg: 20.0,
            intensity: 0.85,
            preset: OrbitPreset::SlowOrbit,
            current_angle_rad: 0.0,
            elevation_phase_rad: 0.0,
            sample_rate: sample_rate.max(8000.0),
        };
        engine.apply_preset(OrbitPreset::SlowOrbit);
        engine
    }

    pub fn set_sample_rate(&mut self, sample_rate: f32) {
        self.sample_rate = sample_rate.max(8000.0);
    }

    pub fn apply_preset(&mut self, preset: OrbitPreset) {
        self.preset = preset;
        if preset != OrbitPreset::Custom {
            let (spd, rad, dep, _rev, int) = preset.config();
            self.speed_hz = spd;
            self.radius_m = rad;
            self.depth = dep;
            self.intensity = int;
        }
    }

    pub fn set_speed(&mut self, speed_hz: f32) {
        self.speed_hz = speed_hz.clamp(0.01, 3.0);
        self.preset = OrbitPreset::Custom;
    }

    pub fn set_radius(&mut self, radius_m: f32) {
        self.radius_m = radius_m.clamp(0.4, 8.0);
        self.preset = OrbitPreset::Custom;
    }

    pub fn set_direction(&mut self, direction: OrbitDirection) {
        self.direction = direction;
    }

    pub fn set_intensity(&mut self, intensity: f32) {
        self.intensity = intensity.clamp(0.0, 1.0);
    }

    /// Advance orbit by one audio sample and return current (azimuth_deg, elevation_deg, distance_m)
    #[inline(always)]
    pub fn advance_sample(&mut self) -> (f32, f32, f32) {
        let delta_angle = (2.0 * PI * self.speed_hz) / self.sample_rate;
        let dir_sign = match self.direction {
            OrbitDirection::Clockwise => 1.0,
            OrbitDirection::CounterClockwise => -1.0,
        };

        self.current_angle_rad = (self.current_angle_rad + dir_sign * delta_angle) % (2.0 * PI);
        if self.current_angle_rad < 0.0 {
            self.current_angle_rad += 2.0 * PI;
        }

        // Secondary vertical sinusoidal oscillation
        self.elevation_phase_rad = (self.elevation_phase_rad + delta_angle * 1.6) % (2.0 * PI);

        // Calculate 3D position in spherical coordinates
        let azimuth_deg = self.current_angle_rad.to_degrees() - 180.0; // [-180°, +180°]
        let elevation_deg = self.elevation_phase_rad.sin() * self.elevation_swing_deg;

        // Elliptical front/back depth variation
        let depth_factor = 1.0 + self.depth * self.current_angle_rad.cos();
        let distance_m = (self.radius_m * depth_factor).max(0.3);

        (azimuth_deg, elevation_deg, distance_m)
    }

    pub fn get_current_state(&self) -> (f32, f32, f32) {
        let azimuth_deg = self.current_angle_rad.to_degrees() - 180.0;
        let elevation_deg = self.elevation_phase_rad.sin() * self.elevation_swing_deg;
        let depth_factor = 1.0 + self.depth * self.current_angle_rad.cos();
        let distance_m = (self.radius_m * depth_factor).max(0.3);
        (azimuth_deg, elevation_deg, distance_m)
    }
}
