/*
 * Social-Cover - lógica do painel CEP.
 * ES5 (sem let/const/arrow) para rodar no Chromium antigo do Photoshop CC 2014/2015.
 * Usa a API nativa window.__adobe_cep__ (dispensa o CSInterface.js).
 */
(function () {
    "use strict";

    var cep = window.__adobe_cep__ || null;
    var DEFAULT_OPTS = { center: true, margins: true, mode: "RGB", res: "72", fill: "white" };
    var state = {
        tab: "main",
        selected: SC_PRESETS[0],   // preset ou {custom:true}
        history: [],
        lastCreated: null
    };

    function $(id) { return document.getElementById(id); }
    function each(list, fn) { for (var i = 0; i < list.length; i++) { fn(list[i], i); } }

    /* ---------- Comunicação com o Photoshop ---------- */

    function evalScript(code, cb) {
        if (!cep) {
            // Fora do Photoshop (pré-visualização no navegador): simula sucesso.
            setTimeout(function () { cb(/SC_api_create/.test(code) ? "OK|demo" : "OK"); }, 250);
            return;
        }
        cep.evalScript(code, function (res) { cb(res); });
    }

    function extensionPath() {
        try {
            // "file:///C:/..." (Windows) ou "file:///Users/..." (macOS)
            var p = decodeURIComponent(cep.getSystemPath("extension")).replace(/^file:\/\//, "");
            return /^\/[A-Za-z]:/.test(p) ? p.substr(1) : p;
        } catch (e) { return ""; }
    }

    function jsStr(s) {
        return '"' + String(s).replace(/\\/g, "\\\\").replace(/"/g, '\\"').replace(/\r?\n/g, " ") + '"';
    }

    function bootstrap() {
        if (!cep) { return; }
        var p = extensionPath();
        evalScript("SC_bootstrap(" + jsStr(p) + ")", function (res) {
            if (res && res.indexOf("ERR") === 0) { toast("Erro ao carregar o plugin: " + res.substr(4)); }
        });
    }

    /* ---------- Opções (salvas no localStorage) ---------- */

    function loadOpts() {
        var o = {};
        try { o = JSON.parse(localStorage.getItem("socialcover.opts") || "{}") || {}; } catch (e) { o = {}; }
        for (var k in DEFAULT_OPTS) { if (!(k in o)) { o[k] = DEFAULT_OPTS[k]; } }
        return o;
    }
    function saveOpts() {
        var o = {
            center: $("o-center").checked, margins: $("o-margins").checked,
            mode: $("o-mode").value, res: $("o-res").value, fill: $("o-fill").value
        };
        try { localStorage.setItem("socialcover.opts", JSON.stringify(o)); } catch (e) {}
        return o;
    }
    function applyOpts(o) {
        $("o-center").checked = !!o.center;
        $("o-margins").checked = !!o.margins;
        $("o-mode").value = o.mode;
        $("o-res").value = String(o.res);
        $("o-fill").value = o.fill;
    }

    /* ---------- Navegação ---------- */

    function show(view, push) {
        var current = document.querySelector(".view.active");
        if (push !== false && current) { state.history.push(current.id.replace("view-", "")); }
        each(document.querySelectorAll(".view"), function (v) { v.className = "view"; });
        $("view-" + view).className = "view active";
        hideToast();
    }
    function back() { show(state.history.pop() || "home", false); }

    var toastTimer = null;
    function toast(msg) {
        var t = $("toast");
        t.textContent = msg;
        t.className = "toast show";
        clearTimeout(toastTimer);
        toastTimer = setTimeout(hideToast, 6000);
    }
    function hideToast() { $("toast").className = "toast"; }

    /* ---------- Desenho ---------- */

    function badge(el, network) {
        var n = SC_NETWORKS[network] || SC_NETWORKS.custom;
        el.style.background = n.color;
        el.textContent = n.glyph;
        el.className = el.className.replace(/\s*dashed/, "") + (network === "custom" ? " dashed" : "");
        if (network === "custom") { el.textContent = ""; }
    }

    function renderList() {
        var ul = $("preset-list");
        ul.innerHTML = "";
        var items = [];
        each(SC_PRESETS, function (p) { if (state.tab === "all" || p.main) { items.push(p); } });
        items.push({ custom: true, network: "custom", name: "Personalizado", sub: "Definir tamanho manualmente" });

        each(items, function (p) {
            var li = document.createElement("li");
            var b = document.createElement("div");
            b.className = "badge";
            badge(b, p.network);
            var txt = document.createElement("div");
            txt.className = "txt";
            txt.innerHTML = '<div class="nm"></div><div class="sz"></div>';
            txt.firstChild.textContent = p.name;
            txt.lastChild.textContent = p.custom ? p.sub : SC_sizeLabel(p.w, p.h);
            var ch = document.createElement("span");
            ch.className = "chev";
            ch.innerHTML = "&rsaquo;";
            li.appendChild(b); li.appendChild(txt); li.appendChild(ch);

            var isSel = (p.custom && state.selected.custom) || (!p.custom && state.selected.id === p.id);
            if (isSel) { li.className = "selected"; }

            li.onclick = function () { state.selected = p; renderList(); };
            li.ondblclick = function () { state.selected = p; openSelected(); };
            ch.onclick = function (ev) { ev.stopPropagation(); state.selected = p; openSelected(); };
            ul.appendChild(li);
        });
    }

    function openSelected() {
        if (state.selected.custom) { show("custom"); return; }
        show("detail");
        renderDetail(state.selected);
    }

    function renderDetail(p) {
        badge($("d-badge"), p.network);
        $("d-name").textContent = p.name;
        $("d-size").textContent = SC_sizeLabel(p.w, p.h);
        $("d-area").textContent = p.safe
            ? "\u00C1rea segura recomendada: " + SC_sizeLabel(p.safe[0], p.safe[1])
            : "\u00C1rea recomendada: " + SC_sizeLabel(p.w, p.h);

        // Pré-visualização proporcional (limitada em altura)
        var wrap = $("d-preview").parentNode;
        var maxW = wrap.clientWidth || 340, maxH = 220;
        var scale = Math.min(maxW / p.w, maxH / p.h);
        var pv = $("d-preview");
        pv.style.width = Math.round(p.w * scale) + "px";
        pv.style.height = Math.round(p.h * scale) + "px";
        var s = $("d-safe");
        if (p.safe) {
            var sw = Math.min(p.safe[0], p.w) * scale, sh = Math.min(p.safe[1], p.h) * scale;
            s.style.display = "block";
            s.style.width = sw + "px";
            s.style.height = sh + "px";
            s.style.left = ((p.w * scale - sw) / 2) + "px";
            s.style.top = ((p.h * scale - sh) / 2) + "px";
        } else {
            s.style.display = "none";
        }
    }

    function renderSuccess(p) {
        badge($("s-badge"), p.network || "custom");
        $("s-name").textContent = p.name;
        $("s-size").textContent = SC_sizeLabel(p.w, p.h);
    }

    /* ---------- Criar documento ---------- */

    var busy = false;
    function create(p) {
        if (busy) { return; }
        var o = saveOpts();
        var safe = p.safe || [0, 0];
        var call = "SC_api_create(" + [
            jsStr(p.name), Number(p.w), Number(p.h), Number(safe[0]), Number(safe[1]),
            o.center ? "true" : "false", o.margins ? "true" : "false",
            jsStr(o.mode), Number(o.res), jsStr(o.fill)
        ].join(",") + ")";

        busy = true;
        evalScript(call, function (res) {
            busy = false;
            res = String(res || "");
            if (res.indexOf("OK|") === 0) {
                state.lastCreated = p;
                renderSuccess(p);
                state.history = [];
                show("success", false);
            } else if (res.indexOf("ERR|") === 0) {
                toast("N\u00E3o foi poss\u00EDvel criar a arte: " + res.substr(4));
            } else {
                toast("O Photoshop n\u00E3o respondeu (" + (res || "sem resposta") + "). Feche e abra o painel novamente.");
            }
        });
    }

    function createCustom() {
        var w = parseInt($("c-w").value, 10), h = parseInt($("c-h").value, 10);
        if (!(w > 0 && h > 0)) { toast("Digite uma largura e uma altura v\u00E1lidas."); return; }
        if (w > 300000 || h > 300000) { toast("O tamanho m\u00E1ximo do Photoshop \u00E9 300.000 px."); return; }
        create({ custom: true, network: "custom", name: "Personalizado", w: w, h: h });
    }

    /* ---------- Eventos ---------- */

    function init() {
        applyOpts(loadOpts());
        renderList();

        each(document.querySelectorAll(".tab"), function (t) {
            t.onclick = function () {
                state.tab = t.getAttribute("data-tab");
                each(document.querySelectorAll(".tab"), function (x) { x.className = "tab" + (x === t ? " active" : ""); });
                renderList();
            };
        });
        each(document.querySelectorAll("[data-back]"), function (b) { b.onclick = back; });

        $("btn-options").onclick = function () { show("options"); };
        $("btn-create-home").onclick = openSelected;
        $("btn-create-detail").onclick = function () { create(state.selected); };
        $("btn-create-custom").onclick = createCustom;
        $("btn-again").onclick = function () { state.history = []; show("home", false); };
        $("btn-reset").onclick = function () { applyOpts(DEFAULT_OPTS); saveOpts(); };
        each(["o-center", "o-margins", "o-mode", "o-res", "o-fill"], function (id) { $(id).onchange = saveOpts; });

        bootstrap();
    }

    init();
})();
