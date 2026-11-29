//! Informações do aplicativo (versão, licença, créditos) e atualização automática assinada via GitHub Releases.

use serde_json::{json, Value};
use std::sync::atomic::{AtomicU64, Ordering};
use tauri::{AppHandle, Emitter};
use tauri_plugin_updater::UpdaterExt;

const EMBEDDED_CREDITS_MARKDOWN: &str = include_str!("../../CREDITS.md");
const UPDATE_PROGRESS_EVENT: &str = "update-download-progress";

fn format_update_error(context: &str, err: impl std::fmt::Display) -> String {
    format!("{context}: {err}")
}

#[tauri::command]
pub fn get_app_info(app: AppHandle) -> Value {
    json!({
        "version": app.package_info().version.to_string(),
        "license": "MIT",
        "creditsMarkdown": EMBEDDED_CREDITS_MARKDOWN
    })
}

#[tauri::command]
pub async fn check_app_update(app: AppHandle) -> Result<Value, String> {
    let current = app.package_info().version.to_string();
    let updater = app
        .updater()
        .map_err(|e| format_update_error("atualizador indisponível", e))?;
    let update = updater
        .check()
        .await
        .map_err(|e| format_update_error("não foi possível verificar atualizações (verifique a internet)", e))?;
    match update {
        Some(found) => Ok(json!({
            "available": true,
            "currentVersion": current,
            "version": found.version,
            "date": found.date.map(|d| d.to_string()),
            "notes": found.body
        })),
        None => Ok(json!({
            "available": false,
            "currentVersion": current
        })),
    }
}

#[tauri::command]
pub async fn install_app_update(app: AppHandle) -> Result<(), String> {
    let updater = app
        .updater()
        .map_err(|e| format_update_error("atualizador indisponível", e))?;
    let update = updater
        .check()
        .await
        .map_err(|e| format_update_error("não foi possível consultar a atualização", e))?
        .ok_or_else(|| "o aplicativo já está na versão mais recente".to_string())?;
    let downloaded = AtomicU64::new(0);
    let progress_app = app.clone();
    update
        .download_and_install(
            move |chunk_length, content_length| {
                let total_now = downloaded.fetch_add(chunk_length as u64, Ordering::Relaxed) + chunk_length as u64;
                let _ = progress_app.emit(UPDATE_PROGRESS_EVENT, json!({ "downloaded": total_now, "total": content_length }));
            },
            || {},
        )
        .await
        .map_err(|e| format_update_error("falha ao baixar ou instalar a atualização", e))?;
    app.restart();
}
