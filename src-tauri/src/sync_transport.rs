//! Transporte TLS 1.3 mútuo entre as máquinas da casa. Sem autoridade certificadora: cada lado
//! aceita só certificados cuja impressão digital SHA-256 foi fixada no pareamento (pinning).
//! O modo `AnyForPairing` aceita qualquer certificado e só é usado durante o pareamento por código.

use crate::sync_identity::{certificate_fingerprint, DeviceIdentity};
use rustls::client::danger::{HandshakeSignatureValid, ServerCertVerified, ServerCertVerifier};
use rustls::crypto::{ring as ring_provider, verify_tls12_signature, verify_tls13_signature, WebPkiSupportedAlgorithms};
use rustls::pki_types::{CertificateDer, PrivateKeyDer, PrivatePkcs8KeyDer, ServerName, UnixTime};
use rustls::server::danger::{ClientCertVerified, ClientCertVerifier};
use rustls::{ClientConfig, DigitallySignedStruct, DistinguishedName, Error as TlsError, ServerConfig, SignatureScheme};
use std::collections::BTreeSet;
use std::sync::Arc;
use std::time::Duration;
use tokio::net::TcpStream;
use tokio_rustls::{client, server, TlsAcceptor, TlsConnector};

pub const SYNC_TCP_PORT: u16 = 47310;
const TLS_SERVER_NAME: &str = "escola-da-emma.local";
const CONNECT_TIMEOUT: Duration = Duration::from_secs(8);

#[derive(Debug, Clone)]
pub enum PeerTrust {
    Pinned(BTreeSet<String>),
    AnyForPairing,
}

#[derive(Debug)]
struct PinnedCertificateVerifier {
    trust: PeerTrust,
    algorithms: WebPkiSupportedAlgorithms,
}

impl PinnedCertificateVerifier {
    fn new(trust: PeerTrust) -> Self {
        PinnedCertificateVerifier { trust, algorithms: ring_provider::default_provider().signature_verification_algorithms }
    }

    fn check_pinned_certificate(&self, cert: &CertificateDer<'_>) -> Result<(), TlsError> {
        match &self.trust {
            PeerTrust::AnyForPairing => Ok(()),
            PeerTrust::Pinned(trusted) if trusted.contains(&certificate_fingerprint(cert)) => Ok(()),
            PeerTrust::Pinned(_) => Err(TlsError::General("certificado de máquina não pareada".into())),
        }
    }
}

impl ServerCertVerifier for PinnedCertificateVerifier {
    fn verify_server_cert(
        &self,
        end_entity: &CertificateDer<'_>,
        _intermediates: &[CertificateDer<'_>],
        _server_name: &ServerName<'_>,
        _ocsp_response: &[u8],
        _now: UnixTime,
    ) -> Result<ServerCertVerified, TlsError> {
        self.check_pinned_certificate(end_entity).map(|_| ServerCertVerified::assertion())
    }

    fn verify_tls12_signature(&self, message: &[u8], cert: &CertificateDer<'_>, dss: &DigitallySignedStruct) -> Result<HandshakeSignatureValid, TlsError> {
        verify_tls12_signature(message, cert, dss, &self.algorithms)
    }

    fn verify_tls13_signature(&self, message: &[u8], cert: &CertificateDer<'_>, dss: &DigitallySignedStruct) -> Result<HandshakeSignatureValid, TlsError> {
        verify_tls13_signature(message, cert, dss, &self.algorithms)
    }

    fn supported_verify_schemes(&self) -> Vec<SignatureScheme> {
        self.algorithms.supported_schemes()
    }
}

impl ClientCertVerifier for PinnedCertificateVerifier {
    fn root_hint_subjects(&self) -> &[DistinguishedName] {
        &[]
    }

    fn verify_client_cert(&self, end_entity: &CertificateDer<'_>, _intermediates: &[CertificateDer<'_>], _now: UnixTime) -> Result<ClientCertVerified, TlsError> {
        self.check_pinned_certificate(end_entity).map(|_| ClientCertVerified::assertion())
    }

    fn verify_tls12_signature(&self, message: &[u8], cert: &CertificateDer<'_>, dss: &DigitallySignedStruct) -> Result<HandshakeSignatureValid, TlsError> {
        verify_tls12_signature(message, cert, dss, &self.algorithms)
    }

    fn verify_tls13_signature(&self, message: &[u8], cert: &CertificateDer<'_>, dss: &DigitallySignedStruct) -> Result<HandshakeSignatureValid, TlsError> {
        verify_tls13_signature(message, cert, dss, &self.algorithms)
    }

    fn supported_verify_schemes(&self) -> Vec<SignatureScheme> {
        self.algorithms.supported_schemes()
    }
}

fn identity_certificate_chain(identity: &DeviceIdentity) -> (Vec<CertificateDer<'static>>, PrivateKeyDer<'static>) {
    let chain = vec![CertificateDer::from(identity.cert_der.clone())];
    let key = PrivateKeyDer::Pkcs8(PrivatePkcs8KeyDer::from(identity.key_der.clone()));
    (chain, key)
}

fn tls_config_error(err: TlsError) -> String {
    format!("configuração TLS inválida: {err}")
}

pub fn build_sync_server_config(identity: &DeviceIdentity, trust: PeerTrust) -> Result<Arc<ServerConfig>, String> {
    let (chain, key) = identity_certificate_chain(identity);
    let config = ServerConfig::builder_with_provider(Arc::new(ring_provider::default_provider()))
        .with_protocol_versions(&[&rustls::version::TLS13])
        .map_err(tls_config_error)?
        .with_client_cert_verifier(Arc::new(PinnedCertificateVerifier::new(trust)))
        .with_single_cert(chain, key)
        .map_err(tls_config_error)?;
    Ok(Arc::new(config))
}

pub fn build_sync_client_config(identity: &DeviceIdentity, trust: PeerTrust) -> Result<Arc<ClientConfig>, String> {
    let (chain, key) = identity_certificate_chain(identity);
    let config = ClientConfig::builder_with_provider(Arc::new(ring_provider::default_provider()))
        .with_protocol_versions(&[&rustls::version::TLS13])
        .map_err(tls_config_error)?
        .dangerous()
        .with_custom_certificate_verifier(Arc::new(PinnedCertificateVerifier::new(trust)))
        .with_client_auth_cert(chain, key)
        .map_err(tls_config_error)?;
    Ok(Arc::new(config))
}

fn peer_fingerprint_of(certificates: Option<&[CertificateDer<'_>]>) -> Result<String, String> {
    certificates
        .and_then(|certs| certs.first())
        .map(|cert| certificate_fingerprint(cert))
        .ok_or_else(|| "a outra máquina não apresentou certificado".to_string())
}

pub async fn connect_sync_peer(address: &str, config: Arc<ClientConfig>) -> Result<(client::TlsStream<TcpStream>, String), String> {
    let tcp = tokio::time::timeout(CONNECT_TIMEOUT, TcpStream::connect(address))
        .await
        .map_err(|_| format!("tempo esgotado ao conectar em {address}"))?
        .map_err(|e| format!("não foi possível conectar em {address}: {e}"))?;
    let server_name = ServerName::try_from(TLS_SERVER_NAME).map_err(|e| e.to_string())?;
    let tls = TlsConnector::from(config)
        .connect(server_name, tcp)
        .await
        .map_err(|e| format!("conexão segura recusada: {e}"))?;
    let fingerprint = peer_fingerprint_of(tls.get_ref().1.peer_certificates())?;
    Ok((tls, fingerprint))
}

pub async fn accept_sync_peer(tcp: TcpStream, config: Arc<ServerConfig>) -> Result<(server::TlsStream<TcpStream>, String), String> {
    let tls = TlsAcceptor::from(config).accept(tcp).await.map_err(|e| format!("conexão segura recusada: {e}"))?;
    let fingerprint = peer_fingerprint_of(tls.get_ref().1.peer_certificates())?;
    Ok((tls, fingerprint))
}

#[cfg(test)]
#[path = "sync_transport_tests.rs"]
mod tests;
