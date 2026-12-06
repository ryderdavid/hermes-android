/*
 * Plays the app's part of the bridge for the canvas page in the iframe.
 * For people and for the end-to-end tests. Not shipped.
 *
 * Query parameters: src (the page URL, default ../index.html),
 * engine (passed through to the page), channel (default: random).
 */
(function () {
  'use strict';
  var params = new URLSearchParams(location.search);
  var channel = params.get('channel') || 'dev-' + Math.random().toString(36).slice(2, 12);
  var src = params.get('src') || '../index.html';
  var engine = params.get('engine');
  var frame = document.getElementById('canvas');
  var logEl = document.getElementById('log');
  var statusEl = document.getElementById('status');
  var preview = document.getElementById('export-preview');
  var fixtures = {};
  var revision = 4;
  var lastOps = null;
  var serverDoc = null;
  var received = [];
  var sent = [];

  // Exposed for the end-to-end tests.
  window.hermesDevHost = { channel: channel, received: received, sent: sent, send: send, sendRaw: sendRaw };

  function log(direction, text) {
    var li = document.createElement('li');
    li.className = direction;
    li.textContent = (direction === 'in' ? '<- ' : '-> ') + (text.length > 600 ? text.slice(0, 600) + '…' : text);
    logEl.appendChild(li);
    li.scrollIntoView();
  }

  function sendRaw(text) {
    log('out', text);
    frame.contentWindow.postMessage(text, location.origin);
  }

  function send(body) {
    var message = Object.assign({ v: 1, channel: channel }, body);
    sent.push(message);
    sendRaw(JSON.stringify(message));
  }

  function clone(value) {
    return JSON.parse(JSON.stringify(value));
  }

  function init(mode) {
    revision = 4;
    serverDoc = clone(fixtures.document);
    send({
      type: 'init',
      document: serverDoc,
      facts: fixtures.facts,
      revision: revision,
      mode: mode,
      theme: fixtures.theme.light,
      images: { img_shot_1: fixtures.images.img_shot_1 },
    });
  }

  var actions = {
    'init-edit': function () { init('edit'); },
    'init-read': function () { init('read'); },
    apply: function () {
      revision += 1;
      var n = revision;
      send({
        type: 'apply',
        revision: revision,
        ops: [
          { op: 'create', element: { id: 'n_remote_' + n, kind: 'node', label: 'From the agent ' + n, x: 60 * (n % 7), y: 560, w: 170, h: 56, tone: 'info' } },
          { op: 'connect', id: 'e_remote_' + n, source: 'n_start', target: 'n_remote_' + n, label: 'added' },
        ],
      });
    },
    facts: function () { send({ type: 'facts', facts: fixtures.factsUpdate }); },
    ack: function () {
      if (!lastOps) return;
      revision += 1;
      send({ type: 'ack', local_seq: lastOps.local_seq, revision: revision });
      lastOps = null;
    },
    reject: function () {
      if (!lastOps) return;
      send({ type: 'reject', local_seq: lastOps.local_seq, reason: 'stale_revision', document: clone(fixtures.document), revision: revision });
      lastOps = null;
    },
    'mode-edit': function () { send({ type: 'set_mode', mode: 'edit' }); },
    'mode-read': function () { send({ type: 'set_mode', mode: 'read' }); },
    'theme-light': function () { send({ type: 'theme', theme: fixtures.theme.light }); },
    'theme-dark': function () { send({ type: 'theme', theme: fixtures.theme.dark }); },
    'theme-big': function () { send({ type: 'theme', theme: Object.assign({}, fixtures.theme.light, { text_scale: 1.5 }) }); },
    image: function () { send({ type: 'image', image_id: 'img_extra_2', data_url: fixtures.images.img_extra_2 }); },
    'hint-select': function () { send({ type: 'hint', select: ['n_start', 'n_ship'] }); },
    'hint-viewport': function () { send({ type: 'hint', viewport: { x: 0, y: 0, zoom: 1 } }); },
    export: function () { send({ type: 'export_request', id: 'exp-' + Date.now() }); },
    'bad-channel': function () { sendRaw(JSON.stringify({ v: 1, channel: 'someone-else', type: 'set_mode', mode: 'read' })); },
    'bad-version': function () { sendRaw(JSON.stringify({ v: 2, channel: channel, type: 'set_mode', mode: 'read' })); },
    'bad-type': function () { sendRaw(JSON.stringify({ v: 1, channel: channel, type: 'run_script', code: 'alert(1)' })); },
    'clear-log': function () { logEl.textContent = ''; },
  };

  document.getElementById('buttons').addEventListener('click', function (event) {
    var act = event.target && event.target.getAttribute && event.target.getAttribute('data-act');
    if (act && actions[act]) actions[act]();
  });

  window.addEventListener('message', function (event) {
    if (event.source !== frame.contentWindow || typeof event.data !== 'string') return;
    log('in', event.data);
    var message;
    try {
      message = JSON.parse(event.data);
    } catch (e) {
      return;
    }
    if (message.v !== 1 || message.channel !== channel) return;
    received.push(message);
    if (message.type === 'ready') {
      statusEl.textContent = 'ready: ' + message.engine + ' ' + message.engine_version;
      if (params.get('autoinit') !== '0') init(params.get('mode') === 'read' ? 'read' : 'edit');
    } else if (message.type === 'ops') {
      lastOps = message;
      if (document.getElementById('auto-ack').checked) actions.ack();
    } else if (message.type === 'export_result') {
      preview.src = message.png_data_url;
      preview.hidden = false;
    }
  });

  function load(name) {
    return fetch('../fixtures/' + name + '.json').then(function (r) { return r.json(); });
  }

  Promise.all([load('sample-document'), load('sample-facts'), load('facts-update'), load('sample-theme'), load('sample-images')]).then(function (all) {
    fixtures = { document: all[0], facts: all[1], factsUpdate: all[2], theme: all[3], images: all[4] };
    var url = src + (src.indexOf('?') < 0 ? '?' : '&') + 'channel=' + encodeURIComponent(channel);
    if (engine) url += '&engine=' + encodeURIComponent(engine);
    frame.src = url;
  });
})();
