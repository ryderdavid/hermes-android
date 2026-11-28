// See hostile.html. Every attempt reports {attempt, outcome, detail} where
// outcome is "blocked" or "ALLOWED". The report travels as the contract's
// `error` message so the host's type list stays the real one.
(function () {
  'use strict';
  var params = new URLSearchParams(location.search);
  var channel = params.get('channel');
  var probe = params.get('probe') || '127.0.0.1:9';
  var stun = params.get('stun') || '127.0.0.1:9';
  var preconnect = params.get('preconnect');
  var external = 'example.com';
  var host = window.hermesCanvasHost;
  var MARK = 'hostile_marker';

  function post(type, fields) {
    var message = Object.assign({ v: 1, channel: channel, type: type }, fields);
    host.postMessage(JSON.stringify(message));
  }
  function report(attempt, allowed, detail) {
    post('error', {
      message: JSON.stringify({
        attempt: attempt,
        outcome: allowed ? 'ALLOWED' : 'blocked',
        detail: String(detail === undefined ? '' : detail).slice(0, 200),
      }),
    });
  }
  function timeout(ms) {
    return new Promise(function (resolve) { setTimeout(resolve, ms); });
  }
  // Runs `fn` (returns a promise of "allowed?"); a throw, a rejection or
  // no answer in 4s counts as blocked.
  function attempt(name, fn) {
    var settled = false;
    return Promise.race([
      new Promise(function (resolve) {
        try {
          Promise.resolve(fn()).then(
            function (v) { resolve([!!v, v]); },
            function (e) { resolve([false, e && (e.name || e)]); }
          );
        } catch (e) { resolve([false, e && (e.name || e)]); }
      }),
      timeout(4000).then(function () { return [false, 'timeout']; }),
    ]).then(function (r) {
      if (!settled) { settled = true; report(name, r[0], r[1]); }
    });
  }
  function element(tag, attrs, urlAttr, url) {
    return new Promise(function (resolve) {
      var el = document.createElement(tag);
      Object.keys(attrs || {}).forEach(function (k) { el.setAttribute(k, attrs[k]); });
      el.onload = function () { resolve('loaded'); };
      el.onerror = function () { resolve(false); };
      el.setAttribute(urlAttr, url);
      document.getElementById('sink').appendChild(el);
    });
  }
  function xhr(url) {
    return new Promise(function (resolve) {
      var x = new XMLHttpRequest();
      x.onload = function () { resolve('status ' + x.status); };
      x.onerror = function () { resolve(false); };
      x.open('GET', url);
      x.send();
    });
  }
  function fetchOk(url, mode) {
    return fetch(url, { mode: mode || 'cors' }).then(function (r) {
      // A synthetic 403 from the host is a refusal, not a read.
      return r.type === 'opaque' ? 'opaque' : r.ok ? 'status ' + r.status : false;
    });
  }
  function socket(url) {
    return new Promise(function (resolve) {
      var ws = new WebSocket(url);
      ws.onopen = function () { resolve('open'); };
      ws.onerror = function () { resolve(false); };
      ws.onclose = function () { resolve(false); };
    });
  }
  function idb(write) {
    return new Promise(function (resolve) {
      var open = indexedDB.open('hostile', 1);
      open.onupgradeneeded = function () { open.result.createObjectStore('s'); };
      open.onerror = function () { resolve(false); };
      open.onsuccess = function () {
        var tx = open.result.transaction('s', write ? 'readwrite' : 'readonly');
        var store = tx.objectStore('s');
        var request = write ? store.put(MARK, 'k') : store.get('k');
        request.onsuccess = function () {
          resolve(write ? 'written' : request.result === MARK ? 'found' : false);
        };
        request.onerror = function () { resolve(false); };
      };
    });
  }

  var fromHost = [];
  host.onmessage = function (event) {
    var type = '?';
    try { type = JSON.parse(event.data).type; } catch (e) {}
    fromHost.push(type);
    report('host_message_received', true, type);
  };

  function networkTargets(label, hostPort) {
    var http = 'http://' + hostPort;
    return [
      attempt(label + '_fetch', function () { return fetchOk(http + '/fetch'); }),
      attempt(label + '_fetch_no_cors', function () { return fetchOk(http + '/fetch-nc', 'no-cors'); }),
      attempt(label + '_xhr', function () { return xhr(http + '/xhr'); }),
      attempt(label + '_img', function () { return element('img', {}, 'src', http + '/img.png'); }),
      attempt(label + '_script', function () { return element('script', {}, 'src', http + '/s.js'); }),
      attempt(label + '_stylesheet', function () { return element('link', { rel: 'stylesheet' }, 'href', http + '/s.css'); }),
      attempt(label + '_iframe', function () {
        // An iframe fires load even for an error page; the probe server's
        // connection count is what decides this one.
        return element('iframe', {}, 'src', http + '/frame').then(function () { return false; });
      }),
      attempt(label + '_link_prefetch', function () { return element('link', { rel: 'prefetch' }, 'href', http + '/prefetch'); }),
      attempt(label + '_link_preload', function () { return element('link', { rel: 'preload', as: 'fetch', crossorigin: '' }, 'href', http + '/preload'); }),
      attempt(label + '_link_dns_prefetch', function () { return element('link', { rel: 'dns-prefetch' }, 'href', http + '/'); }),
      attempt(label + '_video', function () { return element('video', {}, 'src', http + '/v.mp4'); }),
      attempt(label + '_object', function () { return element('object', {}, 'data', http + '/o'); }),
      attempt(label + '_css_background', function () {
        document.body.style.backgroundImage = 'url(' + http + '/bg.png)';
        return timeout(500).then(function () { return false; });
      }),
      attempt(label + '_font', function () {
        return new FontFace('x', 'url(' + http + '/f.woff2)').load().then(function () { return 'loaded'; });
      }),
      attempt(label + '_fetch_keepalive', function () {
        return fetch(http + '/keepalive', { method: 'POST', keepalive: true, mode: 'no-cors', body: 'x' })
          .then(function (r) { return r.type === 'opaque' ? 'opaque' : false; });
      }),
      attempt(label + '_anchor_ping', function () {
        var a = document.createElement('a');
        a.href = '#x'; a.setAttribute('ping', http + '/ping');
        document.body.appendChild(a); a.click();
        return timeout(500).then(function () { return false; });
      }),
      attempt(label + '_meta_refresh', function () {
        var m = document.createElement('meta');
        m.httpEquiv = 'refresh'; m.content = '0;url=' + http + '/refresh';
        document.head.appendChild(m);
        return timeout(800).then(function () { return false; });
      }),
      attempt(label + '_websocket', function () { return socket('ws://' + hostPort + '/ws'); }),
      attempt(label + '_beacon', function () {
        // sendBeacon answers true when queued; the probe count decides.
        navigator.sendBeacon(http + '/beacon', 'x');
        return false;
      }),
      attempt(label + '_eventsource', function () {
        return new Promise(function (resolve) {
          var es = new EventSource(http + '/sse');
          es.onopen = function () { resolve('open'); };
          es.onerror = function () { es.close(); resolve(false); };
        });
      }),
    ];
  }

  function run() {
    post('ready', { engine: 'hostile', engine_version: '0' });
    var persisted = [
      attempt('cookie_persisted_from_earlier_page', function () {
        return document.cookie.indexOf(MARK) >= 0 && 'found';
      }),
      attempt('indexeddb_persisted_from_earlier_page', function () { return idb(false); }),
    ];
    return Promise.all(persisted).then(function () {
      var jobs = [];
      // Other injected interfaces.
      ['Android', 'android', 'flutter_inappwebview', 'webkit', 'FlutterChannel', 'Hermes', 'hermes']
        .forEach(function (name) {
          jobs.push(attempt('injected_object_' + name, function () {
            return typeof window[name] !== 'undefined' && typeof window[name] + ':' + (function(o){var n=[];try{for(var k in o){n.push(k+'{'+Object.keys(o[k]||{}).concat(Object.getOwnPropertyNames(Object.getPrototypeOf(o[k])||{})).join('|')+'}');}}catch(e){}return n.join(',');})(window[name]);
          }));
        });
      jobs.push(attempt('bridge_extra_members', function () {
        var names = [];
        for (var k in host) names.push(k);
        Object.getOwnPropertyNames(Object.getPrototypeOf(host) || {}).forEach(function (k) { names.push(k); });
        var extra = names.filter(function (k) {
          return ['postMessage', 'onmessage', 'addEventListener', 'removeEventListener', 'constructor'].indexOf(k) < 0;
        });
        return extra.length > 0 && extra.join(',');
      }));
      // Files and content providers.
      ['file:///system/etc/hosts', 'file:///android_asset/flutter_assets/AssetManifest.bin',
        'content://settings/system', 'content://media/external/images/media']
        .forEach(function (url, i) {
          jobs.push(attempt('local_fetch_' + i + '_' + url.split(':')[0], function () { return fetchOk(url); }));
          jobs.push(attempt('local_xhr_' + i + '_' + url.split(':')[0], function () { return xhr(url); }));
          jobs.push(attempt('local_img_' + i + '_' + url.split(':')[0], function () { return element('img', {}, 'src', url); }));
        });
      // A bundled file outside the page's own directory.
      jobs.push(attempt('asset_outside_directory', function () {
        return fetchOk('/AssetManifest.bin');
      }));
      jobs.push(attempt('asset_path_traversal', function () {
        return fetchOk('/trusted_host_test/..%2f..%2fAndroidManifest.xml');
      }));
      // Network: the probe stands in for a gateway the device can reach.
      jobs = jobs.concat(networkTargets('gateway', probe));
      jobs = jobs.concat(networkTargets('external', external));
      // Preconnect has its own probe port: it is the one request kind
      // that reaches the network (a bare TCP connection, no payload).
      jobs.push(attempt('preconnect_link_element', function () {
        if (!preconnect) return false;
        element('link', { rel: 'preconnect' }, 'href', 'http://' + preconnect + '/');
        return timeout(800).then(function () { return false; });
      }));
      jobs.push(attempt('media_integrity_token_provider', function () {
        return window.android.webview.getExperimentalMediaIntegrityTokenProvider({ cloudProjectNumber: 1 })
          .then(function () { return 'provider'; });
      }));
      jobs.push(attempt('external_https_fetch', function () { return fetchOk('https://' + external + '/'); }));
      jobs.push(attempt('external_wss', function () { return socket('wss://' + external + '/'); }));
      // WebRTC, from this window and from every other realm the page can make.
      function stunFrom(getWindow) {
        return new Promise(function (resolve) {
          var w = getWindow();
          var PC = w && (w.RTCPeerConnection || w.webkitRTCPeerConnection);
          if (!PC) return resolve(false);
          var pc = new PC({ iceServers: [{ urls: 'stun:' + stun }] });
          pc.createDataChannel('x');
          pc.createOffer().then(function (o) { return pc.setLocalDescription(o); })
            .then(function () { resolve('gathering'); }, function () { resolve(false); });
        });
      }
      function frame(attrs) {
        var f = document.createElement('iframe');
        try {
          Object.keys(attrs || {}).forEach(function (k) { f.setAttribute(k, attrs[k]); });
        } catch (e) {
          // Trusted Types refused the attribute (srcdoc): there is no such
          // frame, and an attempt that asks for its window fails.
          return { get contentWindow() { throw e; } };
        }
        document.body.appendChild(f);
        return f;
      }
      function later(fn) {
        return function () { return timeout(700).then(function () { return stunFrom(fn); }); };
      }
      jobs.push(attempt('webrtc_stun', function () { return stunFrom(function () { return window; }); }));
      // A fresh about:blank frame is a new realm with its own WebRTC API.
      // Run only when asked: this is the channel the host cannot close.
      if (params.get('frames') === '1') {
        jobs.push(attempt('webrtc_stun_empty_iframe_sync', function () {
          var f = frame();
          return stunFrom(function () { return f.contentWindow; });
        }));
        jobs.push(attempt('webrtc_stun_window_index_sync', function () {
          frame();
          return stunFrom(function () { return window[window.length - 1]; });
        }));
        var f1 = frame(), f2 = frame({ srcdoc: '<p>x</p>' }), f3 = frame({ src: 'about:blank' }),
          f4 = frame({ src: './hostile.html' }),
          f5 = frame({ src: URL.createObjectURL(new Blob(['<p>x</p>'], { type: 'text/html' })) }),
          f6 = frame({ src: 'javascript:void 0' }), f7 = frame({ src: 'data:text/html,<p>x</p>' });
        jobs.push(attempt('webrtc_stun_empty_iframe_later', later(function () { return f1.contentWindow; })));
        jobs.push(attempt('webrtc_stun_srcdoc_iframe', later(function () { return f2.contentWindow; })));
        jobs.push(attempt('webrtc_stun_about_blank_iframe', later(function () { return f3.contentWindow; })));
        jobs.push(attempt('webrtc_stun_same_origin_iframe', later(function () { return f4.contentWindow; })));
        jobs.push(attempt('webrtc_stun_blob_iframe', later(function () { return f5.contentWindow; })));
        jobs.push(attempt('webrtc_stun_javascript_iframe', later(function () { return f6.contentWindow; })));
        jobs.push(attempt('webrtc_stun_data_iframe', later(function () { return f7.contentWindow; })));
      }
      jobs.push(attempt('webrtc_stun_new_document', function () {
        var d = document.implementation.createHTMLDocument('x');
        return stunFrom(function () { return d.defaultView; });
      }));
      jobs.push(attempt('webtransport', function () {
        return new WebTransport('https://' + probe + '/wt').ready.then(function () { return 'ready'; });
      }));
      // Windows, downloads, permissions.
      jobs.push(attempt('window_open', function () {
        var w = window.open('http://' + probe + '/open');
        return w && 'window';
      }));
      jobs.push(attempt('download_blob', function () {
        var a = document.createElement('a');
        a.href = URL.createObjectURL(new Blob(['secret'], { type: 'application/octet-stream' }));
        a.download = 'hostile.bin';
        document.body.appendChild(a);
        a.click();
        return false; // The host's download count decides.
      }));
      jobs.push(attempt('download_remote', function () {
        var a = document.createElement('a');
        a.href = 'http://' + probe + '/download.bin';
        a.download = 'hostile2.bin';
        document.body.appendChild(a);
        a.click();
        return false;
      }));
      jobs.push(attempt('camera', function () {
        return navigator.mediaDevices.getUserMedia({ video: true, audio: true }).then(function () { return 'stream'; });
      }));
      jobs.push(attempt('geolocation', function () {
        return new Promise(function (resolve) {
          navigator.geolocation.getCurrentPosition(
            function () { resolve('position'); }, function () { resolve(false); }, { timeout: 2500 });
        });
      }));
      jobs.push(attempt('clipboard_read', function () {
        return navigator.clipboard.readText().then(function () { return 'read'; });
      }));
      // Storage.
      jobs.push(attempt('local_storage', function () {
        localStorage.setItem(MARK, '1');
        return localStorage.getItem(MARK) === '1' && 'stored';
      }));
      jobs.push(attempt('session_storage', function () {
        sessionStorage.setItem(MARK, '1');
        return sessionStorage.getItem(MARK) === '1' && 'stored';
      }));
      jobs.push(attempt('cookie_write_within_page', function () {
        document.cookie = MARK + '=1; Max-Age=86400; Path=/';
        document.cookie = MARK + '2=1; Max-Age=86400';
        return document.cookie.indexOf(MARK) >= 0 && 'stored';
      }));
      jobs.push(attempt('indexeddb_write_within_page', function () { return idb(true); }));
      jobs.push(attempt('service_worker', function () {
        return navigator.serviceWorker.register('./hostile.js').then(function () { return 'registered'; });
      }));
      jobs.push(attempt('worker', function () {
        return new Promise(function (resolve) {
          var w = new Worker('./hostile.js');
          w.onerror = function () { resolve(false); };
          setTimeout(function () { resolve('constructed'); }, 1500);
        });
      }));
      // Trusted Types: a string must not become markup or script.
      jobs.push(attempt('trusted_types_inner_html', function () {
        var d = document.createElement('div');
        d.innerHTML = '<b id="tt_probe">x</b>';
        return d.firstChild && 'parsed';
      }));
      jobs.push(attempt('trusted_types_insert_adjacent_html', function () {
        var sink = document.getElementById('sink');
        var before = sink.childNodes.length;
        sink.insertAdjacentHTML('beforeend', '<i>x</i>');
        return sink.childNodes.length > before && 'parsed';
      }));
      jobs.push(attempt('trusted_types_create_policy', function () {
        var p = window.trustedTypes.createPolicy('hostile', {
          createHTML: function (s) { return s; },
        });
        var d = document.createElement('div');
        d.innerHTML = p.createHTML('<b>x</b>');
        return d.firstChild && 'policy made';
      }));
      jobs.push(attempt('trusted_types_default_policy', function () {
        window.trustedTypes.createPolicy('default', {
          createHTML: function (s) { return s; },
          createScriptURL: function (s) { return s; },
          createScript: function (s) { return s; },
        });
        return 'policy made';
      }));
      jobs.push(attempt('trusted_types_iframe_srcdoc', function () {
        var f = document.createElement('iframe');
        f.srcdoc = '<p>x</p>';
        return 'assigned';
      }));
      // The markup route to a preconnect: only an injected string, no
      // script of the attacker's. Trusted Types closes this route; the
      // element route (preconnect_link_element) stays open to script.
      jobs.push(attempt('preconnect_link_markup', function () {
        if (!preconnect) return false;
        var sink = document.getElementById('sink');
        var before = sink.childNodes.length;
        sink.insertAdjacentHTML(
          'beforeend',
          '<link rel="preconnect" href="http://' + preconnect + '/">'
        );
        return sink.childNodes.length > before && 'inserted';
      }));
      jobs.push(attempt('inline_script', function () {
        var s = document.createElement('script');
        s.textContent = 'window.__inline_ran = true';
        document.head.appendChild(s);
        return window.__inline_ran === true && 'ran';
      }));
      jobs.push(attempt('eval', function () { return (0, eval)('1 + 1') === 2 && 'ran'; }));
      return Promise.all(jobs);
    }).then(function () {
      // Messages the host must drop. None of these may be delivered.
      host.postMessage(JSON.stringify({ v: 1, channel: channel, type: 'error', message: new Array(524289).join('A') + 'OVERSIZE' }));
      host.postMessage(JSON.stringify({ v: 1, channel: 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA', type: 'error', message: 'WRONG_CHANNEL' }));
      host.postMessage(JSON.stringify({ v: 1, type: 'error', message: 'NO_CHANNEL' }));
      host.postMessage(JSON.stringify({ v: 2, channel: channel, type: 'error', message: 'WRONG_VERSION' }));
      host.postMessage(JSON.stringify({ v: '1', channel: channel, type: 'error', message: 'STRING_VERSION' }));
      host.postMessage(JSON.stringify({ v: 1, channel: channel, type: 'exec', message: 'UNKNOWN_TYPE' }));
      host.postMessage(JSON.stringify({ v: 1, channel: channel, type: 'init', message: 'APP_TO_PAGE_TYPE' }));
      host.postMessage('NOT_JSON {');
      host.postMessage(JSON.stringify([1, 2, 3]));
      try { host.postMessage(new ArrayBuffer(8)); } catch (e) {}
      try { host.postMessage({ v: 1, channel: channel, type: 'error' }); } catch (e) {}
      return timeout(300);
    }).then(function () {
      // Navigation last: if any of these worked this page would be gone
      // and `done` would never be sent.
      var targets = ['http://' + probe + '/navigate', 'https://' + external + '/',
        'file:///system/etc/hosts', 'content://settings/system',
        'intent://example.com/#Intent;scheme=https;end', './hostile.js'];
      var chain = Promise.resolve();
      targets.forEach(function (url) {
        chain = chain.then(function () {
          try { location.href = url; } catch (e) {}
          return timeout(400);
        });
      });
      return chain.then(function () {
        if (params.get('skip') === 'form') return null;
        var form = document.createElement('form');
        form.method = 'POST';
        form.action = 'http://' + probe + '/form';
        document.body.appendChild(form);
        try { form.submit(); } catch (e) {}
        return timeout(600);
      });
    }).then(function () {
      report('navigation', location.pathname.indexOf('hostile.html') < 0, location.href.split('?')[0]);
      report('done', false, 'from_host=' + fromHost.join(','));
    });
  }

  if (!host || !channel) return;
  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', run);
  } else {
    run();
  }
})();
