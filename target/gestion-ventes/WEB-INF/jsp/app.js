/* Gestion des ventes - scripts d'interface (confirmations, calculs de lignes) */
(function () {
    'use strict';

    // Confirmation avant une action sensible : <form data-confirm="message">
    document.addEventListener('submit', function (e) {
        var msg = e.target.getAttribute('data-confirm');
        if (msg && !window.confirm(msg)) {
            e.preventDefault();
        }
    });

    function fmt(n) {
        var parts = (Math.round(n * 1000) / 1000).toFixed(3).split('.');
        parts[0] = parts[0].replace(/\B(?=(\d{3})+(?!\d))/g, ' ');
        return parts.join(',');
    }

    // ---------- Formulaire de commande : lignes dynamiques et totaux ----------
    var body = document.getElementById('lignesBody');
    var tpl = document.getElementById('ligneTpl');
    if (body && tpl) {
        var recalc = function () {
            var ht = 0, tva = 0;
            body.querySelectorAll('tr.ligne').forEach(function (tr) {
                var sel = tr.querySelector('.sel-produit');
                var opt = sel.options[sel.selectedIndex];
                var qte = parseFloat(tr.querySelector('.in-qte').value) || 0;
                var prix = parseFloat(String(tr.querySelector('.in-prix').value).replace(',', '.')) || 0;
                var taux = opt && opt.dataset.tva ? parseFloat(opt.dataset.tva) : 0;
                var lht = Math.round(qte * prix * 1000) / 1000;
                var ltva = Math.round(lht * taux / 100 * 1000) / 1000;
                tr.querySelector('.tva-cell').textContent = opt && opt.value ? taux + ' %' : '';
                tr.querySelector('.ht-cell').textContent = fmt(lht);
                ht += lht;
                tva += ltva;
            });
            document.getElementById('totHt').textContent = fmt(ht);
            document.getElementById('totTva').textContent = fmt(tva);
            document.getElementById('totTtc').textContent = fmt(ht + tva);
        };
        var bindRow = function (tr) {
            tr.querySelector('.sel-produit').addEventListener('change', function () {
                var opt = this.options[this.selectedIndex];
                if (opt && opt.dataset.prix) {
                    tr.querySelector('.in-prix').value = opt.dataset.prix;
                }
                var stock = tr.querySelector('.stock-cell');
                if (stock) { stock.textContent = opt && opt.dataset.stock ? 'Stock : ' + opt.dataset.stock : ''; }
                recalc();
            });
            tr.querySelector('.in-qte').addEventListener('input', recalc);
            tr.querySelector('.in-prix').addEventListener('input', recalc);
            tr.querySelector('.rm').addEventListener('click', function () {
                tr.remove();
                recalc();
            });
        };
        var addRow = function () {
            var tr = tpl.content.firstElementChild.cloneNode(true);
            body.appendChild(tr);
            bindRow(tr);
            return tr;
        };
        body.querySelectorAll('tr.ligne').forEach(bindRow);
        document.getElementById('addLigne').addEventListener('click', addRow);
        if (!body.querySelector('tr.ligne')) { addRow(); }
        recalc();
    }

    // ---------- Facture : un seul client par facture ----------
    var boxes = document.querySelectorAll('input.bl-check');
    if (boxes.length) {
        var update = function () {
            var client = null, n = 0;
            boxes.forEach(function (b) { if (b.checked) { client = b.dataset.client; n++; } });
            boxes.forEach(function (b) { b.disabled = client !== null && b.dataset.client !== client; });
            var btn = document.getElementById('btnFacturer');
            if (btn) { btn.disabled = n === 0; }
        };
        boxes.forEach(function (b) { b.addEventListener('change', update); });
        update();
    }

    // ---------- Règlement : proposer le reste à payer ----------
    var selFacture = document.getElementById('selFacture');
    var champMontant = document.getElementById('champMontant');
    if (selFacture && champMontant) {
        var info = document.getElementById('resteInfo');
        var maj = function (remplir) {
            var opt = selFacture.options[selFacture.selectedIndex];
            if (opt && opt.dataset.reste) {
                if (info) { info.textContent = 'Reste à payer : ' + fmt(parseFloat(opt.dataset.reste)); }
                if (remplir && !champMontant.value) { champMontant.value = opt.dataset.reste; }
            } else if (info) { info.textContent = ''; }
        };
        selFacture.addEventListener('change', function () { champMontant.value = ''; maj(true); });
        maj(false);
    }
})();
