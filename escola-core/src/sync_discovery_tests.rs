use super::*;

#[test]
fn instance_name_is_sanitized_and_bounded_to_63_bytes() {
    let long_name = "Computador Muito Comprido da Sala de Estudos da Família Inteira";
    let built = build_instance_name(&format!("{long_name}.local"), "abcdef123456");
    assert!(built.len() <= MAX_INSTANCE_NAME_BYTES);
    assert!(built.ends_with("[abcdef12]"));
    assert!(!built.contains('.'));
}

#[test]
fn selects_private_lan_ipv4_and_ignores_loopback_and_link_local() {
    let addrs = [
        Ipv4Addr::new(127, 0, 0, 1),
        Ipv4Addr::new(169, 254, 10, 5),
        Ipv4Addr::new(198, 51, 100, 7),
        Ipv4Addr::new(192, 168, 0, 15),
    ];
    assert_eq!(select_best_ipv4(addrs), Some(Ipv4Addr::new(192, 168, 0, 15)));
    assert_eq!(select_best_ipv4([Ipv4Addr::new(127, 0, 0, 1), Ipv4Addr::new(169, 254, 1, 2)]), None);
}

#[test]
fn parses_peer_and_ignores_self_or_incomplete_records() {
    let props = HashMap::from([
        ("device_id", "peer-2"),
        ("device_name", "Notebook"),
        ("fp", "abcd1234ef567890"),
    ]);
    let peer = parse_discovered_peer("peer-1", 47310, [Ipv4Addr::new(192, 168, 0, 22)], |k| props.get(k).copied()).unwrap();
    assert_eq!(peer.address, "192.168.0.22:47310");
    assert_eq!(peer.device_name, "Notebook");

    assert!(parse_discovered_peer("peer-2", 47310, [Ipv4Addr::new(192, 168, 0, 22)], |k| props.get(k).copied()).is_none());
    assert!(parse_discovered_peer("peer-1", 47310, [], |k| props.get(k).copied()).is_none());
}
