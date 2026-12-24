//! Armazenamento local em SQLite: tabela única `records` (um documento JSON por linha),
//! sincronizável por "última escrita vence" usando relógio lógico híbrido.
//! Tabela `local_meta` guarda dados desta máquina que nunca sincronizam (ex.: device_id).

use crate::hybrid_clock::{current_unix_millis, HybridClock};
use rusqlite::{params, Connection, OptionalExtension};
use serde::{Deserialize, Serialize};
use serde_json::Value;
use std::path::Path;

const SCHEMA_MIGRATIONS: [&str; 1] = ["
    CREATE TABLE records (
        collection TEXT NOT NULL,
        id         TEXT NOT NULL,
        body       TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        device_id  TEXT NOT NULL,
        deleted    INTEGER NOT NULL DEFAULT 0,
        PRIMARY KEY (collection, id)
    );
    CREATE INDEX idx_records_updated_at ON records(updated_at);
    CREATE TABLE local_meta (key TEXT PRIMARY KEY, value TEXT NOT NULL);
"];

pub const RECORD_SCHEMA_VERSION: u32 = SCHEMA_MIGRATIONS.len() as u32;
pub const BASELINE_RECORD_TIMESTAMP: &str = "0000000000000-00000-seed";
const BASELINE_DEVICE_ID: &str = "seed";

const UPSERT_IF_NEWER_SQL: &str = "
    INSERT INTO records (collection, id, body, updated_at, device_id, deleted)
    VALUES (?1, ?2, ?3, ?4, ?5, ?6)
    ON CONFLICT(collection, id) DO UPDATE SET
        body = excluded.body, updated_at = excluded.updated_at,
        device_id = excluded.device_id, deleted = excluded.deleted
    WHERE excluded.updated_at > records.updated_at";

#[derive(Serialize, Deserialize, Clone, Debug, PartialEq)]
#[serde(rename_all = "camelCase")]
pub struct StoredRecord {
    pub collection: String,
    pub id: String,
    pub body: Value,
    pub updated_at: String,
    pub device_id: String,
    pub deleted: bool,
}

pub struct RecordStore {
    conn: Connection,
    clock: HybridClock,
    device_id: String,
}

fn db_error(err: rusqlite::Error) -> String {
    format!("erro no banco local: {err}")
}

pub fn is_valid_collection_name(name: &str) -> bool {
    (2..=40).contains(&name.len()) && name.chars().all(|c| c.is_ascii_lowercase() || c == '_')
}

fn is_valid_record_id(id: &str) -> bool {
    !id.is_empty() && id.chars().count() <= 120 && !id.chars().any(char::is_control)
}

fn validate_record_key(collection: &str, id: &str) -> Result<(), String> {
    if !is_valid_collection_name(collection) {
        return Err(format!("coleção inválida: {collection}"));
    }
    if !is_valid_record_id(id) {
        return Err("id de registro inválido".into());
    }
    Ok(())
}

fn apply_schema_migrations(conn: &Connection) -> Result<(), String> {
    let current: i64 = conn.pragma_query_value(None, "user_version", |row| row.get(0)).map_err(db_error)?;
    for (index, migration) in SCHEMA_MIGRATIONS.iter().enumerate().skip(current.max(0) as usize) {
        conn.execute_batch(migration).map_err(db_error)?;
        conn.pragma_update(None, "user_version", (index + 1) as i64).map_err(db_error)?;
    }
    Ok(())
}

fn load_or_create_device_id(conn: &Connection) -> Result<String, String> {
    let existing: Option<String> = conn
        .query_row("SELECT value FROM local_meta WHERE key = 'device_id'", [], |row| row.get(0))
        .optional()
        .map_err(db_error)?;
    if let Some(id) = existing {
        return Ok(id);
    }
    let created = uuid::Uuid::new_v4().simple().to_string();
    conn.execute("INSERT INTO local_meta (key, value) VALUES ('device_id', ?1)", params![created]).map_err(db_error)?;
    Ok(created)
}

fn row_to_stored_record(row: &rusqlite::Row) -> rusqlite::Result<StoredRecord> {
    let body_text: String = row.get(2)?;
    Ok(StoredRecord {
        collection: row.get(0)?,
        id: row.get(1)?,
        body: serde_json::from_str(&body_text).unwrap_or(Value::Null),
        updated_at: row.get(3)?,
        device_id: row.get(4)?,
        deleted: row.get::<_, i64>(5)? != 0,
    })
}

impl RecordStore {
    pub fn open_record_store(path: &Path) -> Result<Self, String> {
        let conn = Connection::open(path).map_err(db_error)?;
        conn.pragma_update(None, "journal_mode", "WAL").map_err(db_error)?;
        Self::initialize_record_store(conn)
    }

    pub fn open_in_memory_record_store() -> Result<Self, String> {
        Self::initialize_record_store(Connection::open_in_memory().map_err(db_error)?)
    }

    fn initialize_record_store(conn: Connection) -> Result<Self, String> {
        apply_schema_migrations(&conn)?;
        let device_id = load_or_create_device_id(&conn)?;
        let mut clock = HybridClock::new(&device_id);
        let newest: Option<String> =
            conn.query_row("SELECT MAX(updated_at) FROM records", [], |row| row.get(0)).map_err(db_error)?;
        if let Some(stamp) = newest {
            clock.observe_hybrid_timestamp(&stamp);
        }
        Ok(RecordStore { conn, clock, device_id })
    }

    pub fn device_id(&self) -> &str {
        &self.device_id
    }

    fn build_local_record(&mut self, collection: &str, id: &str, body: Value, deleted: bool) -> StoredRecord {
        StoredRecord {
            collection: collection.to_string(),
            id: id.to_string(),
            body,
            updated_at: self.clock.tick_hybrid_timestamp(current_unix_millis()),
            device_id: self.device_id.clone(),
            deleted,
        }
    }

    fn upsert_if_newer(conn: &Connection, record: &StoredRecord) -> Result<bool, String> {
        let changed = conn
            .execute(
                UPSERT_IF_NEWER_SQL,
                params![record.collection, record.id, record.body.to_string(), record.updated_at, record.device_id, record.deleted as i64],
            )
            .map_err(db_error)?;
        Ok(changed > 0)
    }

    pub fn put_record(&mut self, collection: &str, id: &str, body: Value) -> Result<StoredRecord, String> {
        validate_record_key(collection, id)?;
        if !body.is_object() {
            return Err("o corpo do registro precisa ser um objeto JSON".into());
        }
        let record = self.build_local_record(collection, id, body, false);
        Self::upsert_if_newer(&self.conn, &record)?;
        Ok(record)
    }

    fn validate_record_items(items: &[(String, String, Value)]) -> Result<(), String> {
        for (collection, id, body) in items {
            validate_record_key(collection, id)?;
            if !body.is_object() {
                return Err(format!("corpo inválido em {collection}/{id}"));
            }
        }
        Ok(())
    }

    fn write_records_in_transaction(&mut self, records: &[StoredRecord]) -> Result<usize, String> {
        let tx = self.conn.transaction().map_err(db_error)?;
        for record in records {
            Self::upsert_if_newer(&tx, record)?;
        }
        tx.commit().map_err(db_error)?;
        Ok(records.len())
    }

    pub fn put_records_atomically(&mut self, items: Vec<(String, String, Value)>) -> Result<usize, String> {
        Self::validate_record_items(&items)?;
        let records: Vec<StoredRecord> =
            items.into_iter().map(|(c, i, b)| self.build_local_record(&c, &i, b, false)).collect();
        self.write_records_in_transaction(&records)
    }

    /// Conteúdo inicial de uma instalação nova: carimbo mínimo fixo, para que qualquer dado real
    /// (desta ou de outra máquina) sempre vença o seed no sync, mesmo que o seed seja gravado depois.
    pub fn put_baseline_records(&mut self, items: Vec<(String, String, Value)>) -> Result<usize, String> {
        Self::validate_record_items(&items)?;
        let records: Vec<StoredRecord> = items
            .into_iter()
            .map(|(collection, id, body)| StoredRecord {
                collection,
                id,
                body,
                updated_at: BASELINE_RECORD_TIMESTAMP.to_string(),
                device_id: BASELINE_DEVICE_ID.to_string(),
                deleted: false,
            })
            .collect();
        self.write_records_in_transaction(&records)
    }

    pub fn delete_record(&mut self, collection: &str, id: &str) -> Result<bool, String> {
        validate_record_key(collection, id)?;
        if self.get_record(collection, id)?.is_none() {
            return Ok(false);
        }
        let tombstone = self.build_local_record(collection, id, Value::Object(Default::default()), true);
        Self::upsert_if_newer(&self.conn, &tombstone)
    }

    pub fn get_record(&self, collection: &str, id: &str) -> Result<Option<Value>, String> {
        let body: Option<String> = self
            .conn
            .query_row(
                "SELECT body FROM records WHERE collection = ?1 AND id = ?2 AND deleted = 0",
                params![collection, id],
                |row| row.get(0),
            )
            .optional()
            .map_err(db_error)?;
        Ok(body.and_then(|text| serde_json::from_str(&text).ok()))
    }

    pub fn list_records(&self, collection: &str) -> Result<Vec<Value>, String> {
        let mut stmt = self
            .conn
            .prepare("SELECT body FROM records WHERE collection = ?1 AND deleted = 0 ORDER BY rowid")
            .map_err(db_error)?;
        let rows = stmt.query_map(params![collection], |row| row.get::<_, String>(0)).map_err(db_error)?;
        Ok(rows.flatten().filter_map(|text| serde_json::from_str(&text).ok()).collect())
    }

    /// Id e carimbo de cada registro vivo da coleção (para apagar o que é mais velho que um recomeço).
    pub fn list_live_record_stamps(&self, collection: &str) -> Result<Vec<(String, String)>, String> {
        let mut stmt = self
            .conn
            .prepare("SELECT id, updated_at FROM records WHERE collection = ?1 AND deleted = 0 ORDER BY rowid")
            .map_err(db_error)?;
        let rows = stmt.query_map(params![collection], |row| Ok((row.get(0)?, row.get(1)?))).map_err(db_error)?;
        rows.collect::<rusqlite::Result<Vec<_>>>().map_err(db_error)
    }

    pub fn records_changed_since(&self, since: Option<&str>) -> Result<Vec<StoredRecord>, String> {
        let mut stmt = self
            .conn
            .prepare(
                "SELECT collection, id, body, updated_at, device_id, deleted FROM records
                 WHERE updated_at > ?1 ORDER BY updated_at",
            )
            .map_err(db_error)?;
        let rows = stmt.query_map(params![since.unwrap_or("")], row_to_stored_record).map_err(db_error)?;
        rows.collect::<rusqlite::Result<Vec<_>>>().map_err(db_error)
    }

    pub fn apply_remote_record(&mut self, record: &StoredRecord) -> Result<bool, String> {
        validate_record_key(&record.collection, &record.id)?;
        self.clock.observe_hybrid_timestamp(&record.updated_at);
        Self::upsert_if_newer(&self.conn, record)
    }

    pub fn read_local_meta(&self, key: &str) -> Result<Option<String>, String> {
        self.conn
            .query_row("SELECT value FROM local_meta WHERE key = ?1", params![key], |row| row.get(0))
            .optional()
            .map_err(db_error)
    }

    pub fn write_local_meta(&self, key: &str, value: &str) -> Result<(), String> {
        self.conn
            .execute(
                "INSERT INTO local_meta (key, value) VALUES (?1, ?2) ON CONFLICT(key) DO UPDATE SET value = excluded.value",
                params![key, value],
            )
            .map(|_| ())
            .map_err(db_error)
    }

    pub fn count_live_records(&self) -> Result<usize, String> {
        self.conn
            .query_row("SELECT COUNT(*) FROM records WHERE deleted = 0", [], |row| row.get::<_, i64>(0))
            .map(|count| count as usize)
            .map_err(db_error)
    }
}

#[cfg(test)]
#[path = "record_store_tests.rs"]
mod tests;
