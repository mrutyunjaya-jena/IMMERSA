use std::f32::consts::PI;

const SPEED_OF_SOUND: f32 = 343.0; // m/s
const HEAD_RADIUS: f32 = 0.0875;   // ~8.75 cm average human head radius
const MAX_DELAY_SAMPLES: usize = 256;

#[derive(Debug, Clone)]
pub struct HrtfSpatializer {
    sample_rate: f32,
    // Fractional delay lines for left and right ears
    delay_line_l: Vec<f32>,
    delay_line_r: Vec<f32>,
    delay_idx_l: usize,
    delay_idx_r: usize,
    // Head shadow low-pass filter states
    shadow_state_l: f32,
    shadow_state_r: f32,
    // Pinna elevation filter states
    pinna_state_l: f32,
    pinna_state_r: f32,
}

impl Default for HrtfSpatializer {
    fn default() -> Self {
        Self::new(44100.0)
    }
}

impl HrtfSpatializer {
    pub fn new(sample_rate: f32) -> Self {
        let sr = sample_rate.max(8000.0);
        Self {
            sample_rate: sr,
            delay_line_l: vec![0.0; MAX_DELAY_SAMPLES],
            delay_line_r: vec![0.0; MAX_DELAY_SAMPLES],
            delay_idx_l: 0,
            delay_idx_r: 0,
            shadow_state_l: 0.0,
            shadow_state_r: 0.0,
            pinna_state_l: 0.0,
            pinna_state_r: 0.0,
        }
    }

    pub fn set_sample_rate(&mut self, sample_rate: f32) {
        self.sample_rate = sample_rate.max(8000.0);
        self.delay_line_l.fill(0.0);
        self.delay_line_r.fill(0.0);
        self.shadow_state_l = 0.0;
        self.shadow_state_r = 0.0;
        self.pinna_state_l = 0.0;
        self.pinna_state_r = 0.0;
    }

    pub fn reset(&mut self) {
        self.delay_line_l.fill(0.0);
        self.delay_line_r.fill(0.0);
        self.shadow_state_l = 0.0;
        self.shadow_state_r = 0.0;
        self.pinna_state_l = 0.0;
        self.pinna_state_r = 0.0;
    }

    /// Calculate binaural output given azimuth (-180° to +180°), elevation (-90° to +90°), and distance (meters)
    #[inline(always)]
    pub fn process_sample(
        &mut self,
        input_l: f32,
        input_r: f32,
        azimuth_deg: f32,
        elevation_deg: f32,
        distance_m: f32,
    ) -> (f32, f32) {
        let mono_input = (input_l + input_r) * 0.5;

        let az_rad = azimuth_deg.to_radians();
        let el_rad = elevation_deg.to_radians();
        let dist = distance_m.max(0.2);

        // Distance attenuation (1/r law with soft saturation)
        let dist_gain = 1.0 / (1.0 + (dist - 1.0) * 0.45);
        let attenuated = mono_input * dist_gain;

        // Woodworth formula for Interaural Time Difference (ITD)
        // ITD = (r/c) * (theta + sin(theta))
        let sin_az = az_rad.sin();
        let abs_sin_az = sin_az.abs();
        let itd_seconds = (HEAD_RADIUS / SPEED_OF_SOUND) * (abs_sin_az + abs_sin_az.asin());
        let delay_samples = (itd_seconds * self.sample_rate).clamp(0.0, (MAX_DELAY_SAMPLES - 2) as f32);

        // Determine ipsilateral vs contralateral ear
        let (delay_l, delay_r, shadow_factor_l, shadow_factor_r) = if az_rad >= 0.0 {
            // Sound is on the RIGHT: Right is ipsilateral (0 delay), Left is contralateral (delayed)
            let shadow = (az_rad / PI).clamp(0.0, 1.0);
            (delay_samples, 0.0f32, shadow, 0.0f32)
        } else {
            // Sound is on the LEFT: Left is ipsilateral (0 delay), Right is contralateral (delayed)
            let shadow = (-az_rad / PI).clamp(0.0, 1.0);
            (0.0f32, delay_samples, 0.0f32, shadow)
        };

        // Write to delay lines
        self.delay_line_l[self.delay_idx_l] = attenuated;
        self.delay_line_r[self.delay_idx_r] = attenuated;

        // Read from delay lines with linear interpolation
        let delayed_l = self.read_delay(&self.delay_line_l, self.delay_idx_l, delay_l);
        let delayed_r = self.read_delay(&self.delay_line_r, self.delay_idx_r, delay_r);

        self.delay_idx_l = (self.delay_idx_l + 1) % MAX_DELAY_SAMPLES;
        self.delay_idx_r = (self.delay_idx_r + 1) % MAX_DELAY_SAMPLES;

        // Apply Head Shadow low-pass filter to contralateral ear
        let shadowed_l = self.apply_head_shadow(delayed_l, shadow_factor_l, 0);
        let shadowed_r = self.apply_head_shadow(delayed_r, shadow_factor_r, 1);

        // Apply Pinna Spectral Notch for elevation cues
        let elevated_l = self.apply_pinna_notch(shadowed_l, el_rad, 0);
        let elevated_r = self.apply_pinna_notch(shadowed_r, el_rad, 1);

        // Interaural Level Difference (ILD) volume pan
        let pan_r = 0.5 * (1.0 + sin_az);
        let pan_l = 1.0 - pan_r;
        let ild_l = (pan_l * 2.0).clamp(0.3, 1.4);
        let ild_r = (pan_r * 2.0).clamp(0.3, 1.4);

        (elevated_l * ild_l, elevated_r * ild_r)
    }

    #[inline(always)]
    fn read_delay(&self, buffer: &[f32], current_idx: usize, delay: f32) -> f32 {
        let delay_int = delay.floor() as usize;
        let delay_frac = delay - delay.floor();

        let idx0 = (current_idx + MAX_DELAY_SAMPLES - delay_int) % MAX_DELAY_SAMPLES;
        let idx1 = (idx0 + MAX_DELAY_SAMPLES - 1) % MAX_DELAY_SAMPLES;

        buffer[idx0] * (1.0 - delay_frac) + buffer[idx1] * delay_frac
    }

    #[inline(always)]
    fn apply_head_shadow(&mut self, input: f32, shadow_amount: f32, channel: usize) -> f32 {
        if shadow_amount <= 0.001 {
            return input;
        }

        // Head shadow cutoff drops from 12 kHz down to 2.2 kHz on opposite side
        let alpha = 0.15 + 0.65 * (1.0 - shadow_amount);
        let state = if channel == 0 {
            &mut self.shadow_state_l
        } else {
            &mut self.shadow_state_r
        };

        *state = *state + alpha * (input - *state);
        let direct = input * (1.0 - shadow_amount * 0.4);
        let filtered = *state * (shadow_amount * 0.4);
        direct + filtered
    }

    #[inline(always)]
    fn apply_pinna_notch(&mut self, input: f32, elevation_rad: f32, channel: usize) -> f32 {
        // High frequency pinna spectral shaping for vertical elevation perception
        let el_factor = (elevation_rad.sin() * 0.5 + 0.5).clamp(0.0, 1.0);
        let state = if channel == 0 {
            &mut self.pinna_state_l
        } else {
            &mut self.pinna_state_r
        };

        let alpha = 0.5 + el_factor * 0.35;
        *state = *state + alpha * (input - *state);
        input * 0.85 + *state * 0.15
    }
}
