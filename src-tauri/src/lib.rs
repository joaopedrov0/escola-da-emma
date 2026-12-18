mod account_letter_actions;
mod category_actions;
mod character_letter_actions;
mod character_pack;
mod character_pack_commands;
mod character_pack_sync;
mod hybrid_clock;
mod legacy_import;
mod media_store;
mod record_store;
mod school_actions;
mod school_commands;
mod school_rules;
mod school_state;
mod sync_commands;
mod sync_discovery;
mod sync_identity;
mod sync_pairing;
mod sync_protocol;
mod sync_service;
mod sync_transport;
mod updater_commands;

use std::sync::{Arc, Mutex};
use tauri::{Emitter, Manager};

const RECORD_STORE_FILE_NAME: &str = "escola.sqlite3";
const SCHOOL_DATA_CHANGED_EVENT: &str = "school-data-changed";

pub struct RecordStoreState(pub Arc<Mutex<record_store::RecordStore>>);

fn open_app_record_store(app: &tauri::App) -> Result<record_store::RecordStore, Box<dyn std::error::Error>> {
  let data_dir = app.path().app_data_dir()?;
  std::fs::create_dir_all(&data_dir)?;
  let mut store = record_store::RecordStore::open_record_store(&data_dir.join(RECORD_STORE_FILE_NAME))?;
  school_state::seed_store_if_empty(&mut store)?;
  let characters_dir = character_pack_commands::resolve_characters_root(app.handle())?;
  character_pack_sync::reconcile_character_packs_on_startup(&mut store, &characters_dir)?;
  Ok(store)
}

fn build_sync_service(app: &tauri::App, store: Arc<Mutex<record_store::RecordStore>>) -> Result<Arc<sync_service::SyncService>, Box<dyn std::error::Error>> {
  let (identity, device_id, device_name) = {
    let locked = store.lock().map_err(|_| "banco local indisponível")?;
    (
      sync_identity::load_or_create_device_identity(&locked)?,
      locked.device_id().to_string(),
      sync_identity::resolve_local_device_name(&locked)?,
    )
  };
  let fp_preview = identity.fingerprint[..sync_commands::FINGERPRINT_PREVIEW_CHARS].to_string();
  let uploads_dir = school_commands::resolve_uploads_dir(app.handle())?;
  let characters_dir = character_pack_commands::resolve_characters_root(app.handle())?;
  let handle = app.handle().clone();
  let notifier: sync_service::SchoolDataChangedNotifier = Arc::new(move || {
    let _ = handle.emit(SCHOOL_DATA_CHANGED_EVENT, ());
  });
  let discovery = sync_discovery::LanDiscovery::start(device_id, device_name, fp_preview, sync_transport::SYNC_TCP_PORT);
  let ctx = sync_protocol::SyncContext { store, uploads_dir, characters_dir };
  Ok(Arc::new(sync_service::SyncService::new(ctx, identity, notifier).with_discovery(discovery)))
}

async fn start_background_sync(service: Arc<sync_service::SyncService>) {
  tauri::async_runtime::spawn(sync_service::run_periodic_sync_loop(service.clone()));
  let bind_address = format!("0.0.0.0:{}", sync_transport::SYNC_TCP_PORT);
  match sync_service::bind_sync_listener(&bind_address).await {
    Ok(listener) => sync_service::serve_sync_listener(service, listener).await,
    Err(err) => log::error!("{err}"),
  }
}

fn build_local_asset_response(asset: Option<(Vec<u8>, &'static str)>) -> tauri::http::Response<Vec<u8>> {
  match asset {
    Some((bytes, mime)) => tauri::http::Response::builder()
      .status(200)
      .header("Content-Type", mime)
      .header("Cache-Control", "no-cache")
      .body(bytes),
    None => tauri::http::Response::builder().status(404).body(Vec::new()),
  }
  .expect("resposta HTTP estática sempre válida")
}

fn find_upload_asset(app: &tauri::AppHandle, request_path: &str) -> Option<(Vec<u8>, &'static str)> {
  let uploads_dir = school_commands::resolve_uploads_dir(app).ok()?;
  media_store::read_upload_asset(&uploads_dir, request_path)
}

#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn run() {
  tauri::Builder::default()
    .plugin(tauri_plugin_dialog::init())
    .plugin(tauri_plugin_updater::Builder::new().build())
    .register_uri_scheme_protocol("characters", |context, request| {
      build_local_asset_response(character_pack_commands::find_character_asset(context.app_handle(), request.uri().path()))
    })
    .register_uri_scheme_protocol("uploads", |context, request| {
      build_local_asset_response(find_upload_asset(context.app_handle(), request.uri().path()))
    })
    .invoke_handler(tauri::generate_handler![
      character_pack_commands::import_character_pack,
      character_pack_commands::list_character_packs,
      character_pack_commands::delete_character_pack,
      school_commands::get_school_state,
      school_commands::update_student,
      school_commands::create_report,
      school_commands::add_stamp,
      school_commands::add_emma_feedback,
      school_commands::create_question,
      school_commands::create_mission,
      school_commands::login_account,
      school_commands::create_account,
      school_commands::update_account,
      school_commands::create_letter,
      school_commands::reply_letter,
      school_commands::open_paint,
      school_commands::create_category,
      school_commands::create_character_letter,
      school_commands::save_character_letter_profile,
      school_commands::import_legacy_database,
      sync_commands::get_sync_overview,
      sync_commands::open_sync_pairing,
      sync_commands::close_sync_pairing,
      sync_commands::pair_sync_device,
      sync_commands::sync_now,
      sync_commands::forget_sync_peer,
      sync_commands::rename_sync_device,
      updater_commands::get_app_info,
      updater_commands::check_app_update,
      updater_commands::install_app_update
    ])
    .setup(|app| {
      if cfg!(debug_assertions) {
        app.handle().plugin(
          tauri_plugin_log::Builder::default()
            .level(log::LevelFilter::Info)
            .build(),
        )?;
      }
      let store = Arc::new(Mutex::new(open_app_record_store(app)?));
      let service = build_sync_service(app, store.clone())?;
      app.manage(RecordStoreState(store));
      app.manage(service.clone());
      tauri::async_runtime::spawn(start_background_sync(service));
      Ok(())
    })
    .run(tauri::generate_context!())
    .expect("error while building tauri application");
}
