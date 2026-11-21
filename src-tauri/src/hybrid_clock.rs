//! Relógio lógico híbrido (HLC) para ordenar escritas entre máquinas.
//! Formato textual ordenável lexicograficamente: "<millis 13 dígitos>-<contador 5 dígitos>-<device_id>".

use std::time::{SystemTime, UNIX_EPOCH};

pub struct HybridClock {
    last_millis: u64,
    last_counter: u32,
    device_id: String,
}

pub fn current_unix_millis() -> u64 {
    SystemTime::now().duration_since(UNIX_EPOCH).map(|d| d.as_millis() as u64).unwrap_or(0)
}

pub fn parse_hybrid_timestamp(value: &str) -> Option<(u64, u32)> {
    let mut parts = value.splitn(3, '-');
    let millis = parts.next()?.parse().ok()?;
    let counter = parts.next()?.parse().ok()?;
    Some((millis, counter))
}

impl HybridClock {
    pub fn new(device_id: &str) -> Self {
        HybridClock { last_millis: 0, last_counter: 0, device_id: device_id.to_string() }
    }

    pub fn tick_hybrid_timestamp(&mut self, now_millis: u64) -> String {
        if now_millis > self.last_millis {
            self.last_millis = now_millis;
            self.last_counter = 0;
        } else {
            self.last_counter += 1;
        }
        format!("{:013}-{:05}-{}", self.last_millis, self.last_counter, self.device_id)
    }

    pub fn observe_hybrid_timestamp(&mut self, remote: &str) {
        let Some((millis, counter)) = parse_hybrid_timestamp(remote) else { return };
        if millis > self.last_millis || (millis == self.last_millis && counter > self.last_counter) {
            self.last_millis = millis;
            self.last_counter = counter;
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn stays_monotonic_when_wall_clock_goes_backwards() {
        let mut clock = HybridClock::new("pc");
        let first = clock.tick_hybrid_timestamp(2_000);
        let second = clock.tick_hybrid_timestamp(1_000);
        let third = clock.tick_hybrid_timestamp(2_000);
        assert!(first < second && second < third, "{first} {second} {third}");
    }

    #[test]
    fn jumps_past_a_remote_timestamp_from_the_future() {
        let mut local = HybridClock::new("notebook");
        let remote = HybridClock::new("pc").tick_hybrid_timestamp(9_000);
        local.observe_hybrid_timestamp(&remote);
        assert!(local.tick_hybrid_timestamp(1_000) > remote);
    }

    #[test]
    fn same_instant_on_two_devices_is_still_totally_ordered() {
        let a = HybridClock::new("aaa").tick_hybrid_timestamp(5_000);
        let b = HybridClock::new("bbb").tick_hybrid_timestamp(5_000);
        assert_ne!(a, b);
        assert!(a < b);
    }

    #[test]
    fn ignores_malformed_remote_timestamps() {
        let mut clock = HybridClock::new("pc");
        clock.observe_hybrid_timestamp("lixo");
        assert!(clock.tick_hybrid_timestamp(10).starts_with("0000000000010-00000-"));
    }
}
