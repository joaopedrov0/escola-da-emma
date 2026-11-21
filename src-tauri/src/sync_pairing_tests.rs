use super::*;

fn pairing_info(device_id: &str, own: &str, peer: &str) -> LocalPairingInfo {
    LocalPairingInfo {
        device_id: device_id.into(),
        device_name: format!("Máquina {device_id}"),
        own_fingerprint: own.into(),
        peer_fingerprint: peer.into(),
    }
}

async fn run_pairing_pair(
    initiator_code: &str,
    initiator: LocalPairingInfo,
    responder_code: &str,
    responder: LocalPairingInfo,
) -> (Result<PairedPeer, String>, Result<PairedPeer, String>) {
    let (mut a, mut b) = tokio::io::duplex(1024);
    let responder_code = responder_code.to_string();
    let responder_task = tokio::spawn(async move { run_pairing_as_responder(&mut b, &responder_code, &responder).await });
    let initiator_result = run_pairing_as_initiator(&mut a, initiator_code, &initiator).await;
    (initiator_result, responder_task.await.unwrap())
}

#[tokio::test]
async fn same_code_pairs_both_machines_with_each_other() {
    let (from_pc, from_nb) = run_pairing_pair(
        "482913", pairing_info("pc", "fp-pc", "fp-nb"),
        "482913", pairing_info("nb", "fp-nb", "fp-pc"),
    ).await;
    let (peer_seen_by_pc, peer_seen_by_nb) = (from_pc.unwrap(), from_nb.unwrap());
    assert_eq!((peer_seen_by_pc.device_id.as_str(), peer_seen_by_pc.fingerprint.as_str()), ("nb", "fp-nb"));
    assert_eq!((peer_seen_by_nb.device_id.as_str(), peer_seen_by_nb.fingerprint.as_str()), ("pc", "fp-pc"));
    assert_eq!(peer_seen_by_pc.device_name, "Máquina nb");
}

#[tokio::test]
async fn wrong_code_fails_on_both_sides() {
    let (from_pc, from_nb) = run_pairing_pair(
        "111111", pairing_info("pc", "fp-pc", "fp-nb"),
        "222222", pairing_info("nb", "fp-nb", "fp-pc"),
    ).await;
    assert!(from_pc.unwrap_err().contains("incorreto"));
    assert!(from_nb.unwrap_err().contains("incorreto"));
}

#[tokio::test]
async fn interception_with_another_certificate_fails_even_with_the_right_code() {
    let (from_pc, from_nb) = run_pairing_pair(
        "482913", pairing_info("pc", "fp-pc", "fp-intermediario"),
        "482913", pairing_info("nb", "fp-nb", "fp-pc"),
    ).await;
    assert!(from_pc.is_err() && from_nb.is_err());
}

#[test]
fn generated_codes_have_six_digits_and_vary() {
    let codes: std::collections::BTreeSet<String> = (0..20).map(|_| generate_pairing_code()).collect();
    assert!(codes.iter().all(|code| is_valid_pairing_code(code)));
    assert!(codes.len() > 1);
    assert!(!is_valid_pairing_code("12a456") && !is_valid_pairing_code("12345"));
}
