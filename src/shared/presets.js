/*
 * Social-Cover - lista de formatos (fonte única de verdade).
 *
 * Este arquivo é carregado tanto pelo ExtendScript (Photoshop CS6 em diante)
 * quanto pelo painel HTML (CEP). Por isso ele precisa ser ES3 puro:
 * sem let/const, sem arrow functions, sem vírgula sobrando no fim de arrays.
 *
 * Campos:
 *   id       identificador único
 *   network  rede social (usada para o ícone/cor no painel)
 *   name     nome exibido
 *   w, h     largura e altura em pixels
 *   safe     [largura, altura] da área segura centralizada (opcional)
 *   main     true = aparece na lista principal do painel
 */
var SC_NETWORKS = {
    facebook:  { label: "Facebook",    color: "#1877F2", glyph: "f" },
    instagram: { label: "Instagram",   color: "#E1306C", glyph: "IG" },
    whatsapp:  { label: "WhatsApp",    color: "#25D366", glyph: "W" },
    youtube:   { label: "YouTube",     color: "#FF0000", glyph: "\u25B6" },
    tiktok:    { label: "TikTok",      color: "#111111", glyph: "\u266A" },
    x:         { label: "X (Twitter)", color: "#000000", glyph: "X" },
    linkedin:  { label: "LinkedIn",    color: "#0A66C2", glyph: "in" },
    pinterest: { label: "Pinterest",   color: "#E60023", glyph: "P" },
    twitch:    { label: "Twitch",      color: "#9146FF", glyph: "T" },
    custom:    { label: "Personalizado", color: "#3A3A3A", glyph: "+" }
};

var SC_PRESETS = [
    { id: "fb-cover",      network: "facebook",  name: "Capa do Facebook",            w: 820,  h: 312,  safe: [640, 312], main: true },
    { id: "ig-cover",      network: "instagram", name: "Capa do Instagram",           w: 1080, h: 608,  main: true },
    { id: "wa-profile",    network: "whatsapp",  name: "Perfil do WhatsApp",          w: 640,  h: 640,  safe: [452, 452], main: true },
    { id: "yt-cover",      network: "youtube",   name: "Capa do YouTube",             w: 2560, h: 1440, safe: [1546, 423], main: true },
    { id: "tt-cover",      network: "tiktok",    name: "Capa do TikTok",              w: 1080, h: 1920, safe: [1080, 1420], main: true },
    { id: "x-cover",       network: "x",         name: "Capa do X (Twitter)",         w: 1500, h: 500,  safe: [1260, 360], main: true },

    { id: "fb-post",       network: "facebook",  name: "Post do Facebook",            w: 1200, h: 630 },
    { id: "fb-story",      network: "facebook",  name: "Stories do Facebook",         w: 1080, h: 1920, safe: [1080, 1420] },
    { id: "fb-event",      network: "facebook",  name: "Capa de Evento do Facebook",  w: 1920, h: 1005 },
    { id: "ig-square",     network: "instagram", name: "Post Quadrado do Instagram",  w: 1080, h: 1080 },
    { id: "ig-portrait",   network: "instagram", name: "Post Retrato do Instagram",   w: 1080, h: 1350 },
    { id: "ig-story",      network: "instagram", name: "Stories / Reels do Instagram", w: 1080, h: 1920, safe: [1080, 1420] },
    { id: "wa-status",     network: "whatsapp",  name: "Status do WhatsApp",          w: 1080, h: 1920, safe: [1080, 1420] },
    { id: "yt-thumb",      network: "youtube",   name: "Miniatura do YouTube",        w: 1280, h: 720 },
    { id: "tt-profile",    network: "tiktok",    name: "Perfil do TikTok",            w: 200,  h: 200 },
    { id: "x-post",        network: "x",         name: "Post do X (Twitter)",         w: 1600, h: 900 },
    { id: "li-cover",      network: "linkedin",  name: "Capa do LinkedIn",            w: 1584, h: 396,  safe: [1184, 396] },
    { id: "li-post",       network: "linkedin",  name: "Post do LinkedIn",            w: 1200, h: 627 },
    { id: "pin-pin",       network: "pinterest", name: "Pin do Pinterest",            w: 1000, h: 1500 },
    { id: "tw-banner",     network: "twitch",    name: "Banner do Twitch",            w: 1200, h: 480 }
];

/* Busca um formato pelo id. Retorna null se não existir. */
function SC_findPreset(id) {
    for (var i = 0; i < SC_PRESETS.length; i++) {
        if (SC_PRESETS[i].id === id) { return SC_PRESETS[i]; }
    }
    return null;
}

/* "820 × 312 px" */
function SC_sizeLabel(w, h) {
    return w + " \u00D7 " + h + " px";
}
