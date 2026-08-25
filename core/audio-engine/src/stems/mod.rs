pub mod mixer;
pub mod spectral;

pub use mixer::{StemMixer, StemTrack, StemType};
pub use spectral::{FastSpectralSeparator, SpectralSeparationOutput, StemSeparator};

use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::Arc;
use std::thread;

pub struct SeparationTask {
    pub is_running: Arc<AtomicBool>,
    pub progress: Arc<std::sync::Mutex<f32>>,
}

impl SeparationTask {
    pub fn new() -> Self {
        Self {
            is_running: Arc::new(AtomicBool::new(false)),
            progress: Arc::new(std::sync::Mutex::new(0.0)),
        }
    }

    pub fn start_async<F>(
        &self,
        audio: Vec<f32>,
        sample_rate: f32,
        on_complete: F,
    ) where
        F: FnOnce(Result<SpectralSeparationOutput, String>) + Send + 'static,
    {
        let is_running = self.is_running.clone();
        let progress = self.progress.clone();

        is_running.store(true, Ordering::SeqCst);
        if let Ok(mut p) = progress.lock() {
            *p = 0.0;
        }

        thread::spawn(move || {
            let separator = FastSpectralSeparator::new();
            let p_clone = progress.clone();

            let cb = Box::new(move |p: f32| {
                if let Ok(mut lock) = p_clone.lock() {
                    *lock = p;
                }
            });

            let result = separator.separate(&audio, sample_rate, Some(cb));
            is_running.store(false, Ordering::SeqCst);
            if let Ok(mut p) = progress.lock() {
                *p = 1.0;
            }
            on_complete(result);
        });
    }

    pub fn get_progress(&self) -> f32 {
        if let Ok(p) = self.progress.lock() {
            *p
        } else {
            0.0
        }
    }

    pub fn is_active(&self) -> bool {
        self.is_running.load(Ordering::SeqCst)
    }
}
