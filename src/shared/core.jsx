/*
 * Social-Cover - núcleo ExtendScript.
 *
 * Cria a folha (documento) no tamanho escolhido. Usado pelo script do menu
 * Arquivo > Scripts (CS6 em diante) e pelo painel CEP (CC 2014 em diante).
 * ES3 puro: precisa rodar no ExtendScript do Photoshop CS6.
 */

/*
 * opts = {
 *   name:   "Capa do Facebook",
 *   w:      820,            largura em px
 *   h:      312,            altura em px
 *   safe:   [640, 312]      área segura centralizada (opcional)
 *   center: true            guias no centro da arte
 *   margins:true            guias de margem de segurança
 *   mode:   "RGB" | "CMYK"
 *   res:    72              resolução (ppi)
 *   fill:   "white" | "transparent"
 * }
 * Retorna o documento criado.
 */
function SC_createDocument(opts) {
    var w = Math.round(Number(opts.w));
    var h = Math.round(Number(opts.h));
    if (!(w > 0 && h > 0)) { throw new Error("Tamanho inv\u00E1lido."); }
    if (w > 300000 || h > 300000) { throw new Error("O tamanho m\u00E1ximo do Photoshop \u00E9 300.000 px."); }

    var res = Number(opts.res) > 0 ? Number(opts.res) : 72;
    var mode = (String(opts.mode).toUpperCase() === "CMYK") ? NewDocumentMode.CMYK : NewDocumentMode.RGB;
    var fill = (opts.fill === "transparent") ? DocumentFill.TRANSPARENT : DocumentFill.WHITE;
    var docName = (opts.name ? opts.name : "Social-Cover") + " " + w + "x" + h;

    var oldUnits = app.preferences.rulerUnits;
    var oldDialogs = app.displayDialogs;
    var doc;
    try {
        app.preferences.rulerUnits = Units.PIXELS;
        app.displayDialogs = DialogModes.NO;

        /* Cria em 72 ppi (1 px = 1 pt, sem ambiguidade nas guias)
           e só depois troca a resolução sem reamostrar. */
        doc = app.documents.add(w, h, 72, docName, mode, fill, 1);

        if (opts.center) {
            SC_addGuide(doc, "v", w / 2);
            SC_addGuide(doc, "h", h / 2);
        }
        if (opts.margins) {
            var r = SC_safeRect(w, h, opts.safe);
            SC_addGuide(doc, "v", r.left);
            SC_addGuide(doc, "v", r.right);
            SC_addGuide(doc, "h", r.top);
            SC_addGuide(doc, "h", r.bottom);
        }

        if (res !== 72) {
            doc.resizeImage(undefined, undefined, res, ResampleMethod.NONE);
        }

        try { runMenuItem(charIDToTypeID("FtOn")); } catch (eFit) { /* Ajustar na tela: opcional */ }
    } finally {
        app.preferences.rulerUnits = oldUnits;
        app.displayDialogs = oldDialogs;
    }
    return doc;
}

/* Área segura: usa a do formato, senão 5% de margem em volta. */
function SC_safeRect(w, h, safe) {
    var sw, sh;
    if (safe && safe.length === 2 && safe[0] > 0 && safe[1] > 0) {
        sw = Math.min(safe[0], w);
        sh = Math.min(safe[1], h);
        /* Se a área segura ocupa a arte inteira num eixo, aplica 5% nesse eixo. */
        var m = Math.round(Math.min(w, h) * 0.05);
        if (sw >= w) { sw = w - 2 * m; }
        if (sh >= h) { sh = h - 2 * m; }
    } else {
        var mm = Math.round(Math.min(w, h) * 0.05);
        sw = w - 2 * mm;
        sh = h - 2 * mm;
    }
    var left = Math.round((w - sw) / 2);
    var top = Math.round((h - sh) / 2);
    return { left: left, top: top, right: left + sw, bottom: top + sh };
}

function SC_addGuide(doc, dir, pos) {
    var d = (dir === "v") ? Direction.VERTICAL : Direction.HORIZONTAL;
    try {
        doc.guides.add(d, new UnitValue(pos, "px"));
    } catch (e) {
        /* Fallback via Action Manager (versões sem doc.guides no DOM). */
        var g = new ActionDescriptor();
        g.putUnitDouble(charIDToTypeID("Pstn"), charIDToTypeID("#Pxl"), pos);
        g.putEnumerated(charIDToTypeID("Ornt"), charIDToTypeID("Ornt"),
            charIDToTypeID(dir === "v" ? "Vrtc" : "Hrzn"));
        var desc = new ActionDescriptor();
        desc.putObject(charIDToTypeID("Nw  "), charIDToTypeID("Gd  "), g);
        executeAction(charIDToTypeID("Mk  "), desc, DialogModes.NO);
    }
}

/*
 * Ponte para o painel CEP. Recebe tipos simples e devolve uma string:
 *   "OK|<nome do documento>"  ou  "ERR|<mensagem>"
 * (ExtendScript do CS6 não tem JSON nativo.)
 */
function SC_api_create(name, w, h, safeW, safeH, center, margins, mode, res, fill) {
    try {
        var safe = (safeW > 0 && safeH > 0) ? [safeW, safeH] : null;
        var doc = SC_createDocument({
            name: name, w: w, h: h, safe: safe,
            center: !!center, margins: !!margins,
            mode: mode, res: res, fill: fill
        });
        return "OK|" + doc.name;
    } catch (e) {
        return "ERR|" + (e && e.message ? e.message : String(e));
    }
}

function SC_api_version() {
    return String(app.version);
}
