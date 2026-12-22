/*
<javascriptresource>
<name>Social-Cover...</name>
<about>Social-Cover: crie capas e artes para redes sociais com o tamanho certo.</about>
<enableinfo>true</enableinfo>
</javascriptresource>
*/

/*
 * Social-Cover - Arquivo > Scripts > Social-Cover...
 * Funciona no Photoshop CS6 e em todas as versões CC (2013 até as atuais).
 */

#target photoshop
#include "Social-Cover/presets.js"
#include "Social-Cover/core.jsx"

var SC_PREFS_KEY = "socialcover-prefs-v1";

function SC_loadPrefs() {
    var p = { center: true, margins: true, mode: 0, res: 0, fill: 0, last: 0 };
    try {
        var d = app.getCustomOptions(SC_PREFS_KEY);
        p.center  = d.getBoolean(stringIDToTypeID("center"));
        p.margins = d.getBoolean(stringIDToTypeID("margins"));
        p.mode    = d.getInteger(stringIDToTypeID("mode"));
        p.res     = d.getInteger(stringIDToTypeID("res"));
        p.fill    = d.getInteger(stringIDToTypeID("fill"));
        p.last    = d.getInteger(stringIDToTypeID("last"));
    } catch (e) { /* primeira execução */ }
    return p;
}

function SC_savePrefs(p) {
    try {
        var d = new ActionDescriptor();
        d.putBoolean(stringIDToTypeID("center"), p.center);
        d.putBoolean(stringIDToTypeID("margins"), p.margins);
        d.putInteger(stringIDToTypeID("mode"), p.mode);
        d.putInteger(stringIDToTypeID("res"), p.res);
        d.putInteger(stringIDToTypeID("fill"), p.fill);
        d.putInteger(stringIDToTypeID("last"), p.last);
        app.putCustomOptions(SC_PREFS_KEY, d, true);
    } catch (e) { /* não é crítico */ }
}

function SC_showDialog(prefs) {
    var RES = [72, 150, 300];
    var customIndex = SC_PRESETS.length;
    var updating = false;

    var dlg = new Window("dialog", "Social-Cover");
    dlg.orientation = "column";
    dlg.alignChildren = "fill";
    dlg.spacing = 10;
    dlg.margins = 16;

    /* Cabeçalho */
    var head = dlg.add("group");
    head.orientation = "column";
    head.alignChildren = "left";
    head.spacing = 2;
    var title = head.add("statictext", undefined, "Social-Cover");
    try { title.graphics.font = ScriptUI.newFont("dialog", "BOLD", 20); } catch (e1) {}
    head.add("statictext", undefined, "Crie capas e artes para redes sociais com o tamanho certo!");

    /* Lista de formatos */
    var list = dlg.add("listbox", undefined, []);
    list.preferredSize = [440, 300];
    for (var i = 0; i < SC_PRESETS.length; i++) {
        var p = SC_PRESETS[i];
        list.add("item", SC_NETWORKS[p.network].label + "  \u2014  " + p.name + "   (" + SC_sizeLabel(p.w, p.h) + ")");
    }
    list.add("item", "Personalizado  \u2014  Definir tamanho manualmente");

    /* Tamanho */
    var sizePnl = dlg.add("panel", undefined, "Tamanho da arte");
    sizePnl.orientation = "row";
    sizePnl.alignChildren = "center";
    sizePnl.margins = [12, 16, 12, 10];
    sizePnl.add("statictext", undefined, "Largura:");
    var wTxt = sizePnl.add("edittext", undefined, "1920");
    wTxt.characters = 6;
    sizePnl.add("statictext", undefined, "px    Altura:");
    var hTxt = sizePnl.add("edittext", undefined, "1080");
    hTxt.characters = 6;
    sizePnl.add("statictext", undefined, "px");

    var info = dlg.add("statictext", undefined, " ", { multiline: true });
    info.preferredSize = [440, 34];

    /* Opções avançadas */
    var opt = dlg.add("panel", undefined, "Op\u00E7\u00F5es avan\u00E7adas");
    opt.orientation = "column";
    opt.alignChildren = "left";
    opt.margins = [12, 16, 12, 10];
    var cbCenter = opt.add("checkbox", undefined, "Centralizar a arte (guias no centro)");
    var cbMargins = opt.add("checkbox", undefined, "Adicionar margens de seguran\u00E7a (guias da \u00E1rea segura)");
    var row = opt.add("group");
    row.add("statictext", undefined, "Formato de sa\u00EDda:");
    var ddMode = row.add("dropdownlist", undefined, ["RGB (padr\u00E3o)", "CMYK"]);
    row.add("statictext", undefined, "  Resolu\u00E7\u00E3o:");
    var ddRes = row.add("dropdownlist", undefined, ["72 ppi", "150 ppi", "300 ppi"]);
    var row2 = opt.add("group");
    row2.add("statictext", undefined, "Fundo:");
    var ddFill = row2.add("dropdownlist", undefined, ["Branco", "Transparente"]);

    /* Botões */
    var btns = dlg.add("group");
    btns.alignment = "right";
    var bReset = btns.add("button", undefined, "Redefinir");
    var bCancel = btns.add("button", undefined, "Cancelar", { name: "cancel" });
    var bOk = btns.add("button", undefined, "Criar Arte", { name: "ok" });

    function updateInfo() {
        var w = parseInt(wTxt.text, 10), h = parseInt(hTxt.text, 10);
        var idx = list.selection ? list.selection.index : customIndex;
        if (idx < customIndex) {
            var pr = SC_PRESETS[idx];
            var area = pr.safe ? ("\u00C1rea segura recomendada: " + SC_sizeLabel(pr.safe[0], pr.safe[1])) :
                                 ("\u00C1rea recomendada: " + SC_sizeLabel(pr.w, pr.h));
            info.text = "A tela ser\u00E1 ajustada automaticamente para " + pr.name + " (" + SC_sizeLabel(pr.w, pr.h) + ").\n" + area;
        } else if (w > 0 && h > 0) {
            info.text = "Tamanho personalizado: " + SC_sizeLabel(w, h);
        } else {
            info.text = "Digite a largura e a altura da sua arte.";
        }
    }

    list.onChange = function () {
        if (updating || !list.selection) { updateInfo(); return; }
        var idx = list.selection.index;
        if (idx < customIndex) {
            updating = true;
            wTxt.text = String(SC_PRESETS[idx].w);
            hTxt.text = String(SC_PRESETS[idx].h);
            updating = false;
        }
        updateInfo();
    };
    function onSizeTyped() {
        if (updating) { return; }
        var idx = list.selection ? list.selection.index : customIndex;
        if (idx < customIndex) {
            var pr = SC_PRESETS[idx];
            if (wTxt.text !== String(pr.w) || hTxt.text !== String(pr.h)) {
                updating = true;
                list.selection = customIndex;
                updating = false;
            }
        }
        updateInfo();
    }
    wTxt.onChanging = onSizeTyped;
    hTxt.onChanging = onSizeTyped;

    function applyPrefs(pf) {
        cbCenter.value = pf.center;
        cbMargins.value = pf.margins;
        ddMode.selection = (pf.mode >= 0 && pf.mode < 2) ? pf.mode : 0;
        ddRes.selection = (pf.res >= 0 && pf.res < 3) ? pf.res : 0;
        ddFill.selection = (pf.fill >= 0 && pf.fill < 2) ? pf.fill : 0;
        list.selection = (pf.last >= 0 && pf.last <= customIndex) ? pf.last : 0;
        list.onChange();
    }
    applyPrefs(prefs);

    bReset.onClick = function () {
        applyPrefs({ center: true, margins: true, mode: 0, res: 0, fill: 0, last: 0 });
    };

    var result = null;
    bOk.onClick = function () {
        var w = parseInt(wTxt.text, 10), h = parseInt(hTxt.text, 10);
        if (!(w > 0 && h > 0)) {
            alert("Digite uma largura e uma altura v\u00E1lidas (em pixels).", "Social-Cover");
            return;
        }
        if (w > 300000 || h > 300000) {
            alert("O tamanho m\u00E1ximo do Photoshop \u00E9 300.000 px.", "Social-Cover");
            return;
        }
        var idx = list.selection ? list.selection.index : customIndex;
        var pr = (idx < customIndex) ? SC_PRESETS[idx] : null;
        result = {
            name: pr ? pr.name : "Personalizado",
            w: w, h: h,
            safe: pr && pr.safe ? pr.safe : null,
            center: cbCenter.value,
            margins: cbMargins.value,
            mode: ddMode.selection.index === 1 ? "CMYK" : "RGB",
            res: RES[ddRes.selection.index],
            fill: ddFill.selection.index === 1 ? "transparent" : "white"
        };
        prefs.center = cbCenter.value;
        prefs.margins = cbMargins.value;
        prefs.mode = ddMode.selection.index;
        prefs.res = ddRes.selection.index;
        prefs.fill = ddFill.selection.index;
        prefs.last = idx;
        dlg.close(1);
    };

    if (dlg.show() !== 1) { return null; }
    return result;
}

function SC_main() {
    var prefs = SC_loadPrefs();
    while (true) {
        var cfg = SC_showDialog(prefs);
        if (!cfg) { return; }
        SC_savePrefs(prefs);
        try {
            SC_createDocument(cfg);
        } catch (e) {
            alert("N\u00E3o foi poss\u00EDvel criar a arte:\n" + (e.message || e), "Social-Cover", true);
            return;
        }
        var again = confirm(
            "Arte criada com sucesso!\n\n" +
            "A tela foi ajustada para o formato:\n" +
            cfg.name + " \u2014 " + SC_sizeLabel(cfg.w, cfg.h) + "\n\n" +
            "Dica: voc\u00EA pode abrir o Social-Cover a qualquer momento em\n" +
            "Arquivo > Scripts > Social-Cover...\n\n" +
            "Deseja criar outra arte?",
            false, "Social-Cover");
        if (!again) { return; }
    }
}

SC_main();
