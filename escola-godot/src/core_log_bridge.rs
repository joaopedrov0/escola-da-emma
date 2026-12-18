//! Guarda os avisos do núcleo (macros `log::warn!` etc.) numa fila, porque as threads do
//! tokio não podem chamar o Godot. O nó `EscolaCore` esvazia a fila a cada quadro.

use std::sync::{Mutex, OnceLock};

const MAX_QUEUED_LOG_LINES: usize = 200;

static QUEUED_LOG_LINES: Mutex<Vec<String>> = Mutex::new(Vec::new());
static CORE_LOGGER: CoreLogQueue = CoreLogQueue;
static LOGGER_INSTALLED: OnceLock<()> = OnceLock::new();

struct CoreLogQueue;

impl log::Log for CoreLogQueue {
    fn enabled(&self, metadata: &log::Metadata) -> bool {
        metadata.level() <= log::Level::Info
    }

    fn log(&self, record: &log::Record) {
        if self.enabled(record.metadata()) {
            push_core_log_line(format!("[{}] {}", record.level(), record.args()));
        }
    }

    fn flush(&self) {}
}

/// Instala a fila como logger do processo (só na primeira chamada).
pub fn install_core_log_queue() {
    LOGGER_INSTALLED.get_or_init(|| {
        if log::set_logger(&CORE_LOGGER).is_ok() {
            log::set_max_level(log::LevelFilter::Info);
        }
    });
}

pub fn push_core_log_line(line: String) {
    let mut queue = QUEUED_LOG_LINES.lock().unwrap_or_else(|e| e.into_inner());
    if queue.len() >= MAX_QUEUED_LOG_LINES {
        queue.remove(0);
    }
    queue.push(line);
}

pub fn drain_core_log_lines() -> Vec<String> {
    std::mem::take(&mut *QUEUED_LOG_LINES.lock().unwrap_or_else(|e| e.into_inner()))
}
