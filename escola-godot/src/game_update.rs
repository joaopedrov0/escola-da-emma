//! Atualização do jogo: a versão deste jogo, a comparação com a do release e a conferência da
//! assinatura do .zip baixado, com a mesma chave pública (minisign) que o app dos pais usa para se
//! atualizar. Nada é trocado no computador sem a assinatura conferir.

use minisign_verify::{PublicKey, Signature};
use std::path::Path;

/// Versão deste jogo (a mesma do app dos pais em cada release; o release.yml confere).
pub const GAME_VERSION: &str = env!("CARGO_PKG_VERSION");

/// Chave pública das atualizações: a linha da chave do `pubkey` em `src-tauri/tauri.conf.json`.
const GAME_UPDATE_PUBLIC_KEY: &str = "RWQX6hkeCE9Ej2IRFewpcSZBUaaLn7XEagS5ORLDYR2ZSqE9tMFj8cRC";

/// Chave usada na conferência. Só a biblioteca de debug (editor e testes) aceita trocar pela
/// variável `ESCOLA_UPDATE_TEST_KEY`; o jogo exportado usa a de release e sempre a chave fixa.
pub fn update_public_key() -> String {
    if cfg!(debug_assertions) {
        if let Ok(test_key) = std::env::var("ESCOLA_UPDATE_TEST_KEY") {
            return test_key;
        }
    }
    GAME_UPDATE_PUBLIC_KEY.to_string()
}

/// `signature_text` é o arquivo de assinatura do minisign (já sem o base64 do `.sig` do Tauri).
pub fn verify_signed_bytes(bytes: &[u8], signature_text: &str, public_key: &str) -> Result<(), String> {
    let key = PublicKey::from_base64(public_key).map_err(|err| format!("chave de atualização inválida: {err}"))?;
    let signature = Signature::decode(signature_text).map_err(|err| format!("assinatura ilegível: {err}"))?;
    key.verify(bytes, &signature, true).map_err(|_| "a assinatura da atualização não confere".to_string())
}

pub fn verify_signed_file(path: &Path, signature_text: &str, public_key: &str) -> Result<(), String> {
    let bytes = std::fs::read(path).map_err(|err| format!("não deu para ler a atualização: {err}"))?;
    verify_signed_bytes(&bytes, signature_text, public_key)
}

/// `candidate` é mais nova que `current`? Versões "x.y.z" só com números; o resto não conta como nova.
pub fn is_newer_version(candidate: &str, current: &str) -> bool {
    match (parse_version(candidate), parse_version(current)) {
        (Some(new), Some(old)) => new > old,
        _ => false,
    }
}

fn parse_version(text: &str) -> Option<Vec<u64>> {
    let parts: Option<Vec<u64>> = text.trim().trim_start_matches('v').split('.').map(|part| part.parse().ok()).collect();
    parts.filter(|numbers| numbers.len() == 3)
}

#[cfg(test)]
mod tests {
    use super::*;

    // Chave e assinatura de TESTE (feitas só para este teste; a chave privada não existe mais).
    const TEST_PUBLIC_KEY: &str = "RWTl9zZiHAstu1YKLa6mdbH2z+YYCGeuT8XxGzB7VReIScF00I5zi7i4";
    const TEST_SIGNATURE: &str = "untrusted comment: assinatura de teste\nRUTl9zZiHAstu1KKSyhL3kH8LRD8mMNoZq8wuxM8oVBaIPKQuNaRXR//dhce2O398pJ2YFdqHmAP7yA6W1BGBKPahCOQnbdHuA4=\ntrusted comment: teste\nUuetXSH/+/KhP1IefaA1wWZGT0HzTxISc4XArgxakggb3Ov1bucJ5xJzonhiM5Vvn/rV1aRtlE0BUYgrB0o7BA==";
    const SIGNED_BYTES: &[u8] = b"conteudo de teste";

    #[test]
    fn signed_bytes_pass_and_changed_bytes_or_other_key_fail() {
        assert_eq!(verify_signed_bytes(SIGNED_BYTES, TEST_SIGNATURE, TEST_PUBLIC_KEY), Ok(()));
        assert!(verify_signed_bytes(b"conteudo de teste!", TEST_SIGNATURE, TEST_PUBLIC_KEY).is_err());
        assert!(verify_signed_bytes(SIGNED_BYTES, TEST_SIGNATURE, GAME_UPDATE_PUBLIC_KEY).is_err());
        assert!(verify_signed_bytes(SIGNED_BYTES, "lixo", TEST_PUBLIC_KEY).is_err());
    }

    #[test]
    fn release_key_is_readable() {
        assert!(PublicKey::from_base64(GAME_UPDATE_PUBLIC_KEY).is_ok());
    }

    #[test]
    fn newer_version_compares_numbers() {
        assert!(is_newer_version("0.3.10", "0.3.9"));
        assert!(is_newer_version("v1.0.0", "0.9.9"));
        assert!(!is_newer_version("0.3.1", "0.3.1"));
        assert!(!is_newer_version("0.3.0", "0.3.1"));
        assert!(!is_newer_version("0.4.0-beta", "0.3.1"));
        assert!(!is_newer_version("", "0.3.1"));
    }
}
