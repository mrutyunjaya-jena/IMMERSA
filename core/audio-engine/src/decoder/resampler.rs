/// Fast, high-quality cubic Hermite spline resampler for stereo audio
#[derive(Debug, Clone)]
pub struct StereoResampler {
    from_rate: f32,
    to_rate: f32,
    ratio: f32,
}

impl StereoResampler {
    pub fn new(from_rate: u32, to_rate: u32) -> Self {
        let from = from_rate.max(8000) as f32;
        let to = to_rate.max(8000) as f32;
        Self {
            from_rate: from,
            to_rate: to,
            ratio: from / to,
        }
    }

    /// Resample interleaved stereo buffer from source sample rate to destination sample rate
    pub fn resample(&self, input: &[f32]) -> Vec<f32> {
        if (self.from_rate - self.to_rate).abs() < 0.5 {
            return input.to_vec();
        }

        let in_frames = input.len() / 2;
        if in_frames < 4 {
            return input.to_vec();
        }

        let out_frames = ((in_frames as f32) / self.ratio).ceil() as usize;
        let mut output = Vec::with_capacity(out_frames * 2);

        for out_idx in 0..out_frames {
            let in_pos = out_idx as f32 * self.ratio;
            let idx = in_pos.floor() as usize;
            let frac = in_pos - in_pos.floor();

            if idx + 2 >= in_frames {
                break;
            }

            let idx_m1 = if idx == 0 { 0 } else { idx - 1 };
            let idx_0 = idx;
            let idx_p1 = idx + 1;
            let idx_p2 = (idx + 2).min(in_frames - 1);

            // Left channel Hermite interpolation
            let y0_l = input[idx_m1 * 2];
            let y1_l = input[idx_0 * 2];
            let y2_l = input[idx_p1 * 2];
            let y3_l = input[idx_p2 * 2];
            let out_l = cubic_hermite(y0_l, y1_l, y2_l, y3_l, frac);

            // Right channel Hermite interpolation
            let y0_r = input[idx_m1 * 2 + 1];
            let y1_r = input[idx_0 * 2 + 1];
            let y2_r = input[idx_p1 * 2 + 1];
            let y3_r = input[idx_p2 * 2 + 1];
            let out_r = cubic_hermite(y0_r, y1_r, y2_r, y3_r, frac);

            output.push(out_l);
            output.push(out_r);
        }

        output
    }
}

#[inline(always)]
fn cubic_hermite(y0: f32, y1: f32, y2: f32, y3: f32, t: f32) -> f32 {
    let c0 = y1;
    let c1 = 0.5 * (y2 - y0);
    let c2 = y0 - 2.5 * y1 + 2.0 * y2 - 0.5 * y3;
    let c3 = 0.5 * (y3 - y0) + 1.5 * (y1 - y2);
    ((c3 * t + c2) * t + c1) * t + c0
}
