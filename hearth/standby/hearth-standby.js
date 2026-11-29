// SPDX-FileCopyrightText: 2026 Hearth contributors
// SPDX-License-Identifier: AGPL-3.0-only
//
// An editor kept ready (Hearth's docs/office-speed-capacity.md, section 7).
// Opening a document in the engine's WOPI page loads the editor's
// application first: its code compiled and run, its interface built. That
// is most of a warm open's time on a person's computer (0.5 to 0.7 s of
// about 2 s, measured). This page does that part ahead, and then becomes
// the WOPI page for the document the person opens:
//
// 1. The host frames /<version>/web-apps/apps/api/documents/hearth-standby.html
//    (nginx sends an unversioned address there, as for hearth-prime.html)
//    with ?host=<its origin>, and posts {"hearthStandby":"prepare",
//    action, config}: the WOPI action it would open an editable document
//    of one kind with (no WOPISrc needed) and its docs_api_config. The
//    page computes, as the WOPI page would, the parts of the editor's
//    configuration that decide the application's address (the kind, the
//    file type, the interface, language and theme), and has api.js load
//    the application for them (DocsAPI.DocEditor.standby). It answers
//    {"hearthStandby":"waiting", src}, and "ready" once the application
//    has said it is ready.
// 2. To open, the host posts {"hearthStandby":"open", action, fields}: the
//    same form it would post into a frame. The page posts it to the
//    engine itself, takes the WOPI page it gets back, and runs that page's
//    own code here: its data, its styles and its script, which makes the
//    DocEditor. api.js hands that editor the application kept ready when
//    its address is the same, and otherwise loads a new one, as the WOPI
//    page would. Either way the document opens exactly as the WOPI page
//    opens it, with every message to and from the host as there.
//    "opening" is answered first; "failed" when the engine did not answer
//    with its page or is now another version (a deploy since this page
//    loaded), so the host opens the document in a frame of its own.
//    The host may send that page itself, as page (Hearth asks the engine
//    for it from its server, with the open request, a round trip sooner
//    than this page could): it is then run as the fetched one would be,
//    with the same checks, and nothing is posted to the engine.
//
// The page is used once: after an open it is the editor. Messages are
// taken from the host's origin and the parent window only.
'use strict';

(function () {
  var query = new URLSearchParams(location.search);
  var host = originOf(query.get('host'));
  var state = 'new'; // new, waiting, opening, open
  var src = '';

  function originOf(u) {
    try { return new URL(u).origin; } catch (e) { return ''; }
  }

  function tell(what, extra) {
    if (!host || window.parent === window) return;
    var msg = { hearthStandby: what };
    for (var k in extra || {}) msg[k] = extra[k];
    window.parent.postMessage(JSON.stringify(msg), host);
  }

  function isObject(v) { return v && typeof v === 'object' && !Array.isArray(v); }

  // mergeDeep is the WOPI page's own merge (editor-wopi.ejs), so the
  // configuration below is put together as there.
  function mergeDeep(target, source) {
    if (isObject(target) && isObject(source)) {
      for (var key in source) {
        if (isObject(source[key])) {
          if (!target[key]) target[key] = {};
          mergeDeep(target[key], source[key]);
        } else {
          target[key] = source[key];
        }
      }
    }
    return target;
  }

  // The editor kinds by the WOPI action's path (/hosting/wopi/<kind>/<mode>).
  var kinds = { word: 'word', cell: 'cell', slide: 'slide' };

  // prepare loads the application for the configuration the WOPI page
  // would make from action (its query) and docsApiConfig, for an editable
  // document of fileType. Only what decides the application's address is
  // filled in; the rest comes with the document.
  function prepare(action, docsApiConfig, fileType) {
    var u = new URL(action, location.href);
    var parts = u.pathname.split('/');
    var kind = kinds[parts[parts.length - 2]];
    if (!kind || parts[parts.length - 1] !== 'edit' || !/^[a-z0-9]+$/.test(fileType || '')) return false;
    var q = {};
    u.searchParams.forEach(function (v, k) { q[k] = v; });
    var config = mergeDeep({ width: '100%', height: '100%', editorConfig: { customization: { about: true }, coEditing: { change: false } } },
      JSON.parse(docsApiConfig || '{}'));
    config = mergeDeep(config, {
      type: q.embed === '1' ? 'embedded' : q.mobile === '1' ? 'mobile' : 'desktop',
      documentType: kind,
      document: { fileType: fileType, permissions: { edit: true } },
      editorConfig: { mode: 'edit', lang: q.lang || q.ui || 'en-US' }
    });
    if (q.thm === '1') config.editorConfig.customization.uiTheme = 'default-light';
    else if (q.thm === '2') config.editorConfig.customization.uiTheme = 'default-dark';
    src = DocsAPI.DocEditor.standby('iframeEditor', config) || '';
    if (!src) return false;
    var frame = document.getElementById('iframeEditor');
    window.addEventListener('message', function onReady(e) {
      if (e.source !== frame.contentWindow || typeof e.data !== 'string') return;
      try {
        var m = JSON.parse(e.data);
        if (m && m.event === 'onAppReady') {
          window.removeEventListener('message', onReady);
          if (state === 'waiting') tell('ready', { src: src });
        }
      } catch (err) {}
    });
    return true;
  }

  // open runs the WOPI page for the open request here: the host's copy
  // (page) when it sent one, otherwise the engine's answer to the request
  // posted from here. Its data elements, styles and inline script, then
  // the script's own start (connectEditor, which the page runs on load).
  function open(action, fields, page) {
    var html = typeof page === 'string' && page ? Promise.resolve(page) : fetchPage(action, fields);
    return html.then(function (html) {
      var doc = new DOMParser().parseFromString(html, 'text/html');
      var data = doc.querySelectorAll('body > div[data-json]');
      var script = [].filter.call(doc.querySelectorAll('script'), function (s) { return !s.src && /connectEditor/.test(s.textContent); })[0];
      if (!data.length || !script) throw new Error('not the WOPI page');
      // The engine changed since this page loaded (a deploy): the kept
      // application would ask for files of a version no longer served.
      var api = doc.querySelector('script[src*="api/documents/api.js"]');
      var version = function (path) { return path.split('/').filter(Boolean)[0]; };
      if (!api || version(new URL(api.getAttribute('src'), action).pathname) !== version(location.pathname)) throw new Error('another engine version');
      [].forEach.call(doc.querySelectorAll('head style'), function (s) { document.head.appendChild(document.importNode(s, true)); });
      [].forEach.call(data, function (d) { document.body.appendChild(document.importNode(d, true)); });
      var run = document.createElement('script');
      run.textContent = script.textContent;
      document.body.appendChild(run);
      if (typeof window.connectEditor !== 'function') throw new Error('no connectEditor');
      window.connectEditor();
    });
  }

  // fetchPage posts the open request to the engine and answers its page.
  function fetchPage(action, fields) {
    var body = new URLSearchParams();
    for (var k in fields) body.append(k, fields[k]);
    return fetch(action, { method: 'POST', body: body, credentials: 'omit' }).then(function (r) {
      if (!r.ok) throw new Error('status ' + r.status);
      return r.text();
    });
  }

  window.addEventListener('message', function (e) {
    if (!host || e.origin !== host || e.source !== window.parent || typeof e.data !== 'string') return;
    var m;
    try { m = JSON.parse(e.data); } catch (err) { return; }
    if (!m || !m.hearthStandby) return;
    if (m.hearthStandby === 'prepare' && state === 'new') {
      var ok = false;
      try { ok = prepare(m.action, m.config, m.fileType); } catch (err) { ok = false; }
      if (!ok) { tell('failed'); return; }
      state = 'waiting';
      tell('waiting', { src: src });
    } else if (m.hearthStandby === 'open' && state === 'waiting') {
      state = 'opening';
      tell('opening');
      open(m.action, m.fields || {}, m.page).then(function () { state = 'open'; }, function (err) {
        state = 'failed';
        tell('failed', { reason: String(err && err.message || err) });
      });
    }
  });

  tell('loaded');
})();
