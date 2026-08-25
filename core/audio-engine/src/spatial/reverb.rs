use serde::{Deserialize, Serialize};

const NUM_COMBS: usize = 4;
const NUM_ALLPASS: usize = 2;

// Tuned delay lengths in samples at 44.1 kHz (prime numbers for dense diffusion)
const COMB_DELAYS_44K: [usize; NUM_COMBS] = [1116, 1188, 1277, 1356];
const ALLPASS_DELAYS_44K: [usize; NUM_ALLPASS] = [556, 441];

#[derive(Debug, Clone)]
struct CombFilter {
    buffer: Vec<f32>,
    idx: usize,
    feedback: f32,
    damp_state: f32,
    damp: f32,
}

impl CombFilter {
    fn new(delay_samples: usize) -> Self {
        Self {
            buffer: vec![0.0; delay_samples.max(1)],
            idx: 0,
            feedback: 0.75,
            damp_state: 0.0,
            damp: 0.25,
        }
    }

    #[inline(always)]
    fn process(&mut self, input: f32) -> f32 {
        let output = self.buffer[self.idx];
        self.damp_state = output * (1.0 - self.damp) + self.damp_state * self.damp;
        self.buffer[self.idx] = input + self.damp_state * self.feedback;
        self.idx = (self.idx + 1) % self.buffer.len();
        output
    }

    fn set_damping(&mut self, damp: f32) {
        self.damp = damp.clamp(0.0, 0.95);
    }

    fn set_feedback(&mut self, feedback: f32) {
        self.feedback = feedback.clamp(0.0, 0.98);
    }
}

#[derive(Debug, Clone)]
struct AllpassFilter {
    buffer: Vec<f32>,
    idx: usize,
    feedback: f32,
}

impl AllpassFilter {
    fn new(delay_samples: usize) -> Self {
        Self {
            buffer: vec![0.0; delay_samples.max(1)],
            idx: 0,
            feedback: 0.5,
        }
    }

    #[inline(always)]
    fn process(&mut self, input: f32) -> f32 {
        let buf_out = self.buffer[self.idx];
        let new_buf = input + buf_out * self.feedback;
        let output = -input + new_buf;
        self.buffer[self.idx] = new_buf;
        self.idx = (self.idx + 1) % self.buffer.len();
        output
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Reverb {
    pub enabled: bool,
    pub room_size: f32, // 0.0 to 1.0
    pub damping: f32,   // 0.0 to 1.0
    pub wet_mix: f32,   // 0.0 to 1.0
    pub dry_mix: f32,   // 0.0 to 1.0
    pub width: f32,     // 0.0 to 1.0 (stereo spread)
    #[serde(skip)]
    sample_rate: f32,
    #[serde(skip)]
    combs_l: Vec<CombFilter>,
    #[serde(skip)]
    combs_r: Vec<CombFilter>,
    #[serde(skip)]
    allpasses_l: Vec<AllpassFilter>,
    #[serde(skip)]
    allpasses_r: Vec<AllpassFilter>,
}

impl Reverb {
    pub fn new(sample_rate: f32) -> Self {
        let mut rev = Self {
            enabled: false,
            room_size: 0.5,
            damping: 0.4,
            wet_mix: 0.25,
            dry_mix: 1.0,
            width: 0.9,
            sample_rate: sample_rate.max(8000.0),
            combs_l: Vec::new(),
            combs_r: Vec::new(),
            allpasses_l: Vec::new(),
            allpasses_r: Vec::new(),
        };
        rev.init_filters();
        rev
    }

    pub fn set_sample_rate(&mut self, sample_rate: f32) {
        self.sample_rate = sample_rate.max(8000.0);
        self.init_filters();
    }

    pub fn set_room_size(&mut self, size: f32) {
        self.room_size = size.clamp(0.0, 1.0);
        self.update_params();
    }

    pub fn set_damping(&mut self, damping: f32) {
        self.damping = damping.clamp(0.0, 1.0);
        self.update_params();
    }

    fn init_filters(&mut self) {
        let scale = self.sample_rate / 44100.0;
        self.combs_l.clear();
        self.combs_r.clear();
        self.allpasses_l.clear();
        self.allpasses_r.clear();

        for i in 0..NUM_COMBS {
            let delay_l = ((COMB_DELAYS_44K[i] as f32) * scale).round() as usize;
            // Spread right comb slightly for natural stereo decorrelation
            let delay_r = (((COMB_DELAYS_44K[i] + 23) as f32) * scale).round() as usize;
            self.combs_l.push(CombFilter::new(delay_l));
            self.combs_r.push(CombFilter::new(delay_r));
        }

        for i in 0..NUM_ALLPASS {
            let delay_l = ((ALLPASS_DELAYS_44K[i] as f32) * scale).round() as usize;
            let delay_r = (((ALLPASS_DELAYS_44K[i] + 17) as f32) * scale).round() as usize;
            self.allpasses_l.push(AllpassFilter::new(delay_l));
            self.allpasses_r.push(AllpassFilter::new(delay_r));
        }

        self.update_params();
    }

    fn update_params(&mut self) {
        let fb = 0.7 + self.room_size * 0.26;
        let damp = self.damping * 0.45;

        for c in &mut self.combs_l {
            c.set_feedback(fb);
            c.set_damping(damp);
        }
        for c in &mut self.combs_r {
            c.set_feedback(fb);
            c.set_damping(damp);
        }
    }

    #[inline(always)]
    pub fn process_stereo(&mut self, left: f32, right: f32) -> (f32, f32) {
        if !self.enabled || self.wet_mix <= 0.001 {
            return (left * self.dry_mix, right * self.dry_mix);
        }

        let input_mix = (left + right) * 0.015;

        let mut out_l = 0.0;
        let mut out_r = 0.0;

        for c in &mut self.combs_l {
            out_l += c.process(input_mix);
        }
        for c in &mut self.combs_r {
            out_r += c.process(input_mix);
        }

        for a in &mut self.allpasses_l {
            out_l = a.process(out_l);
        }
        for a in &mut self.allpasses_r {
            out_r = a.process(out_r);
        }

        // Stereo spreading
        let wet1 = self.wet_mix * (self.width * 0.5 + 0.5);
        let wet2 = self.wet_mix * ((1.0 - self.width) * 0.5);

        let final_l = left * self.dry_mix + out_l * wet1 + out_r * wet2;
        let final_r = right * self.dry_mix + out_r * wet1 + out_l * wet2;

        (final_l, final_r)
    }
}
