//! Regras pedagógicas canônicas (portadas do server.js legado): título da aluna,
//! desbloqueio de medalhas, parecer da Emma, valores padrão e geração de ids.

use serde_json::{json, Value};

pub const PAPER_STYLES: [&str; 4] = ["pergaminho", "caderno", "estrelado", "botanico"];
pub const INK_IDS: [&str; 7] = ["azul", "preto", "marrom", "verde", "roxo", "vermelho", "dourado"];
pub const FONT_IDS: [&str; 5] = ["patrick", "kalam", "schoolbell", "indie", "caveat"];
pub const STICKER_IDS: [&str; 10] = ["estrela", "coracao", "lupa", "tomate", "foguete", "folha", "microscopio", "atomo", "coruja", "coroa"];
pub const MAX_LETTER_STICKERS: usize = 6;
pub const MENTOR_CHARACTER_ID: &str = "professora_emma";
/// Resposta da aluna a "a minha hipótese estava certa?" no relatório.
pub const HYPOTHESIS_RESULTS: [&str; 3] = ["sim", "em_parte", "nao"];

fn sanitize_letter_sticker(item: &Value) -> Option<Value> {
    let id = item["id"].as_str().filter(|id| STICKER_IDS.contains(id))?;
    let round_tenth = |value: f64| (value * 10.0).round() / 10.0;
    let x = round_tenth(item["x"].as_f64()?.clamp(0.0, 100.0));
    let y = round_tenth(item["y"].as_f64()?.clamp(0.0, 100.0));
    let rot = round_tenth(item["rot"].as_f64().unwrap_or(0.0).clamp(-35.0, 35.0));
    Some(json!({ "id": id, "x": x, "y": y, "rot": rot }))
}

/// Adesivos colados na carta: só ids conhecidos, posição em % da folha, no máximo MAX_LETTER_STICKERS.
pub fn sanitize_letter_stickers(raw: &Value) -> Vec<Value> {
    raw.as_array().map(|items| items.iter().filter_map(sanitize_letter_sticker).take(MAX_LETTER_STICKERS).collect()).unwrap_or_default()
}

pub fn iso_timestamp_now() -> String {
    chrono::Utc::now().to_rfc3339_opts(chrono::SecondsFormat::Millis, true)
}

pub fn new_record_id(prefix: &str) -> String {
    let suffix = uuid::Uuid::new_v4().simple().to_string();
    format!("{prefix}-{}-{}", chrono::Utc::now().timestamp_millis(), &suffix[..6])
}

pub fn role_label_for(role: &str) -> Option<&'static str> {
    match role {
        "pesquisadora" => Some("Pesquisadora"),
        "pais" => Some("Pais & Responsáveis"),
        "admin" => Some("Administrador"),
        _ => None,
    }
}

pub fn default_avatar_for_role(role: &str) -> &'static str {
    match role {
        "admin" => "👩‍🏫",
        "pais" => "🏡",
        _ => "👩‍🔬",
    }
}

pub fn generate_emma_feedback(category: &str) -> &'static str {
    match category {
        "cozinha" => "Que investigação saborosa e inteligente! Parabéns por examinar os alimentos com os olhos de uma verdadeira botânica. Você descobriu um dos maiores segredos da cozinha científica! 🍅👩‍🍳",
        "espaco" => "Observação astronômica brilhante! A física da luz é fascinante e você compreendeu como a atmosfera da Terra interage com os raios solares. Continue olhando para as estrelas! 🔭✨",
        "natureza" => "Que olhar atento e carinhoso com os pequenos seres da natureza! As formigas são mestras da cooperação e do olfato, e sua explicação ficou impecável. 🐜🌿",
        "invencoes" => "Fantástica dedução científica! A anomalia da densidade do gelo é um dos milagres da física que protegem a vida em nosso planeta. Você pensa como uma grande inventora! 🧊🔬",
        _ => "Excelente trabalho investigativo! Você seguiu o método científico com muita curiosidade e dedicação. O laboratório da Escola da Emma tem muito orgulho da sua descoberta! 🌟🔬",
    }
}

pub fn student_title_for_report_count(report_count: usize) -> &'static str {
    match report_count {
        0 => "Detetive Curiosa da Escola da Emma",
        1 => "Investigadora Júnior da Professora Emma",
        2 => "Exploradora de Mistérios",
        _ => "Cientista Chefe do Laboratório da Emma",
    }
}

pub fn badges_earned_by_report(category: &str, has_audio: bool, has_image: bool, report_count: usize) -> Vec<&'static str> {
    let mut earned = vec!["primeira_descoberta"];
    match category {
        "cozinha" => earned.push("botanica_cozinha"),
        "espaco" => earned.push("astronoma_curiosa"),
        "natureza" => earned.push("amiga_natureza"),
        _ => {}
    }
    if has_audio {
        earned.push("cientista_voz");
    }
    if has_image {
        earned.push("ilustradora_cientifica");
    }
    if report_count >= 3 {
        earned.push("enciclopedista");
    }
    earned
}

pub fn default_sentence_starters(mission_title: &str, mentor_name: &str) -> Value {
    json!([
        format!("{mentor_name}, sobre \"{mission_title}\", eu descobri que..."),
        "O que mais chamou minha atenção durante a observação foi...",
        "Antes eu pensava que era de um jeito, mas vi que...",
        "A prova de que isso acontece é que..."
    ])
}

/// A cena curta de uma missão sem roteiro: o parceiro traz a pergunta e a mentora (`mentor`: id e
/// nome) dá a dica.
pub fn build_default_mission_roteiro(partner_id: &str, mentor: (&str, &str), title: &str, dica: &str) -> Value {
    let (mentor_id, mentor_name) = mentor;
    json!([
        { "id": 1, "speaker": partner_id, "expressao_esquerda": "neutra", "expressao_direita": "curioso",
          "text": format!("{mentor_name}! Olhe só essa questão curiosa: \"{title}\"!"), "proximo": 2 },
        { "id": 2, "speaker": mentor_id, "expressao_esquerda": "investigadora", "expressao_direita": "curioso",
          "text": "Que excelente pergunta! Antes de colocar a mão na massa, o que você acha dessa questão, jovem cientista?",
          "escolhas": [
            { "texto": "💡 Eu acho que já tenho uma pista!", "proximo": 3, "preencherHipotese": "Minha hipótese inicial é que isso acontece porque..." },
            { "texto": "🔍 Estou super curiosa para investigar!", "proximo": 3, "preencherHipotese": "Quero observar bem de perto para descobrir se..." }
          ] },
        { "id": 3, "speaker": mentor_id, "expressao_esquerda": "comemorando", "expressao_direita": "feliz",
          "text": format!("Dica de ouro: {dica} Quando estiver tudo pronto, entregue seu relatório para a Enciclopédia!"), "isFinal": true }
    ])
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn title_progresses_with_report_count() {
        assert_eq!(student_title_for_report_count(0), "Detetive Curiosa da Escola da Emma");
        assert_eq!(student_title_for_report_count(2), "Exploradora de Mistérios");
        assert_eq!(student_title_for_report_count(7), "Cientista Chefe do Laboratório da Emma");
    }

    #[test]
    fn badges_follow_category_media_and_volume() {
        assert_eq!(badges_earned_by_report("invencoes", false, false, 1), vec!["primeira_descoberta"]);
        let all = badges_earned_by_report("cozinha", true, true, 3);
        for id in ["botanica_cozinha", "cientista_voz", "ilustradora_cientifica", "enciclopedista"] {
            assert!(all.contains(&id), "{id}");
        }
    }

    #[test]
    fn record_ids_are_unique_even_in_the_same_millisecond() {
        assert_ne!(new_record_id("carta"), new_record_id("carta"));
        assert!(new_record_id("carta").starts_with("carta-"));
    }
}
