use std::time::{Duration, Instant};

#[derive(Debug)]
pub struct Banner {
    pub message: String,
    pub kind: BannerType,
    pub created_at: Instant,
}

#[derive(Debug)]
#[allow(dead_code)]
pub enum BannerType {
    Success,
    Error,
    Info,
}

impl Banner {
    pub fn new(message: &str, kind: BannerType) -> Self {
        Self {
            message: message.to_string(),
            kind,
            created_at: Instant::now(),
        }
    }
    pub fn is_visible(&self) -> bool {
        self.created_at.elapsed() < Duration::from_secs(2)
    }
}
