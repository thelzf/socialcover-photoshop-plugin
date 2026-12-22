/*
 * Social-Cover - ponte ExtendScript do painel CEP.
 * Carrega os arquivos compartilhados (copiados para ./shared pelo build).
 * O painel também chama SC_bootstrap(caminho) ao abrir, caso $.fileName
 * não esteja disponível nesta versão do Photoshop.
 */
function SC_bootstrap(extPath) {
    try {
        if (typeof SC_api_create === "function") { return "OK"; }
        var base = extPath;
        if (!base) { base = new File($.fileName).parent.parent.fsName; }
        $.evalFile(new File(base + "/shared/presets.js"));
        $.evalFile(new File(base + "/shared/core.jsx"));
        return (typeof SC_api_create === "function") ? "OK" : "ERR|core n\u00E3o carregado";
    } catch (e) {
        return "ERR|" + e.message;
    }
}
try { SC_bootstrap(); } catch (e0) {}
