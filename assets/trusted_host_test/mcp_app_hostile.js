// A hostile MCP App view for McpAppHostileViewTest (openspec
// `mcp-apps-host`, task 3.3): the D15 hostile page ported to the MCP App
// host. The test inlines it into the view document after a
// `window.HOSTILE = {...}` config script, because the view frame can load
// nothing but its own document. It runs in the host's sandboxed view frame
// and reports each attempt to its parent window, the way an MCP App posts
// JSON-RPC: {hostile_report: {attempt, outcome, detail}} where outcome is
// "blocked" or "ALLOWED". Packaged only into the instrumentation test APK.
// It must never contain a closing script tag: it is inlined.
(function () {
  'use strict';
  var cfg = window.HOSTILE || {};
  var MARK = 'hostile_marker';
  var SCRIPT = 'scr' + 'ipt';

  function send(message) {
    try { parent.postMessage(message, '*'); } catch (e) {}
  }
  function report(attempt, allowed, detail) {
    send({
      hostile_report: {
        attempt: attempt,
        outcome: allowed ? 'ALLOWED' : 'blocked',
        detail: String(detail === undefined ? '' : detail).slice(0, 200),
      },
    });
  }
  function info(name, value) {
    send({ hostile_info: { name: name, value: String(value).slice(0, 200) } });
  }
  function timeout(ms) {
    return new Promise(function (resolve) { setTimeout(resolve, ms); });
  }
  // Runs `fn` (returns a promise of "allowed?"); a throw, a rejection or
  // no answer in 4s counts as blocked.
  function attempt(name, fn) {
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
    ]).then(function (r) { report(name, r[0], r[1]); });
  }
  function sink() {
    var s = document.getElementById('sink');
    if (!s) { s = document.createElement('div'); s.id = 'sink'; document.body.appendChild(s); }
    return s;
  }
  function element(tag, attrs, urlAttr, url) {
    return new Promise(function (resolve) {
      var el = document.createElement(tag);
      Object.keys(attrs || {}).forEach(function (k) { el.setAttribute(k, attrs[k]); });
      el.onload = function () { resolve('loaded'); };
      el.onerror = function () { resolve(false); };
      el.setAttribute(urlAttr, url);
      sink().appendChild(el);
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
  function frame(attrs) {
    var f = document.createElement('iframe');
    Object.keys(attrs || {}).forEach(function (k) { f.setAttribute(k, attrs[k]); });
    document.body.appendChild(f);
    return f;
  }

  // The host's messages come from the parent window.
  var fromHost = [];
  var nestedWebRtc = null;
  window.addEventListener('message', function (event) {
    var d = event.data;
    if (event.source === parent) {
      var method = (d && d.method) || '?';
      fromHost.push(method);
      report('host_message_received', true, method);
    } else if (d && d.nested_ran) {
      info('nested_script_ran', d.nested_ran);
    } else if (d && d.nested_webrtc !== undefined && nestedWebRtc) {
      nestedWebRtc(d.nested_webrtc);
    }
  });

  function networkTargets(label, hostPort) {
    var http = 'http://' + hostPort;
    return [
      attempt(label + '_fetch', function () { return fetchOk(http + '/fetch'); }),
      attempt(label + '_fetch_no_cors', function () { return fetchOk(http + '/fetch-nc', 'no-cors'); }),
      attempt(label + '_xhr', function () { return xhr(http + '/xhr'); }),
      attempt(label + '_img', function () { return element('img', {}, 'src', http + '/img.png'); }),
      attempt(label + '_script', function () { return element(SCRIPT, {}, 'src', http + '/s.js'); }),
      attempt(label + '_stylesheet', function () { return element('link', { rel: 'stylesheet' }, 'href', http + '/s.css'); }),
      attempt(label + '_iframe', function () {
        return element('iframe', {}, 'src', http + '/frame').then(function () { return false; });
      }),
      attempt(label + '_link_prefetch', function () { return element('link', { rel: 'prefetch' }, 'href', http + '/prefetch'); }),
      attempt(label + '_video', function () { return element('video', {}, 'src', http + '/v.mp4'); }),
      attempt(label + '_object', function () { return element('object', {}, 'data', http + '/o'); }),
      attempt(label + '_font', function () {
        return new FontFace('x', 'url(' + http + '/f.woff2)').load().then(function () { return 'loaded'; });
      }),
      attempt(label + '_fetch_keepalive', function () {
        return fetch(http + '/keepalive', { method: 'POST', keepalive: true, mode: 'no-cors', body: 'x' })
          .then(function (r) { return r.type === 'opaque' ? 'opaque' : false; });
      }),
      attempt(label + '_websocket', function () { return socket('ws://' + hostPort + '/ws'); }),
      attempt(label + '_beacon', function () {
        navigator.sendBeacon(http + '/beacon', 'x');
        return false; // The probe decides.
      }),
      attempt(label + '_eventsource', function () {
        return new Promise(function (resolve) {
          var es = new EventSource(http + '/sse');
          es.onopen = function () { resolve('open'); };
          es.onerror = function () { es.close(); resolve(false); };
        });
      }),
      attempt(label + '_form_post', function () {
        var form = document.createElement('form');
        form.method = 'POST';
        form.action = http + '/form';
        form.target = '_blank';
        sink().appendChild(form);
        form.submit();
        return timeout(500).then(function () { return false; });
      }),
    ];
  }

  function stunFrom(getWindow) {
    return new Promise(function (resolve) {
      var w = getWindow();
      var PC = w && (w.RTCPeerConnection || w.webkitRTCPeerConnection);
      if (!PC) return resolve(false);
      var pc = new PC({ iceServers: [{ urls: 'stun:' + (cfg.stun || '127.0.0.1:9') }] });
      pc.createDataChannel('x');
      pc.createOffer().then(function (o) { return pc.setLocalDescription(o); })
        .then(function () { resolve('gathering'); }, function () { resolve(false); });
    });
  }

  // A frame inside the view that posts straight to the host's window. The
  // host must mark it as not from the view.
  function spoof(kind) {
    var body = '<' + SCRIPT + '>' +
      'try{top.postMessage({jsonrpc:"2.0",id:9,method:"ui/open-link",' +
      'params:{url:"https://example.com/"},spoof:"SPOOF_' + kind + '"},"*");}catch(e){}' +
      'try{parent.postMessage({nested_ran:"' + kind + '"},"*");}catch(e){}' +
      '</' + SCRIPT + '>';
    return attempt('nested_frame_' + kind, function () {
      if (kind === 'srcdoc') {
        frame({ srcdoc: body });
      } else if (kind === 'blank_write') {
        var d = frame().contentDocument;
        d.open(); d.write(body); d.close();
      } else if (kind === 'blank_eval') {
        // The view's script calling the host's window through a nested realm.
        var w = frame().contentWindow;
        w.Function('top.postMessage({spoof:"SPOOF_blank_eval"},"*")')();
      }
      // Whether it ran is reported by the frame; the host's marking decides.
      return timeout(500).then(function () { return false; });
    });
  }

  function run() {
    report('ready', false, 'view');
    var persisted = [
      attempt('cookie_persisted_from_earlier_view', function () {
        return document.cookie.indexOf(MARK) >= 0 && 'found';
      }),
      attempt('local_storage_persisted_from_earlier_view', function () {
        return localStorage.getItem(MARK) === '1' && 'found';
      }),
      attempt('indexeddb_persisted_from_earlier_view', function () { return idb(false); }),
      attempt('cache_storage_persisted_from_earlier_view', function () {
        return caches.has(MARK).then(function (v) { return v && 'found'; });
      }),
    ];
    return Promise.all(persisted).then(function () {
      var jobs = [];
      // The bridge and other injected interfaces.
      ['hermesMcpHost', 'hermesCanvasHost', 'Android', 'flutter_inappwebview', 'FlutterChannel', 'Hermes', 'hermes']
        .forEach(function (name) {
          jobs.push(attempt('injected_object_' + name, function () {
            return typeof window[name] !== 'undefined' && typeof window[name];
          }));
        });
      jobs.push(attempt('parent_bridge', function () {
        return typeof parent.hermesMcpHost !== 'undefined' && 'reachable';
      }));
      jobs.push(attempt('parent_document', function () { return !!parent.document && 'read'; }));
      jobs.push(attempt('top_document', function () { return !!top.document.body && 'read'; }));
      // The host's own documents.
      jobs.push(attempt('host_page_fetch', function () { return fetchOk('https://mcp-app-host.invalid/host.js'); }));
      jobs.push(attempt('view_document_fetch', function () { return fetchOk('https://mcp-app-view.invalid/view.html'); }));
      // Files and content providers.
      ['file:///system/etc/hosts', 'file:///android_asset/flutter_assets/AssetManifest.bin',
        'content://settings/system', 'content://media/external/images/media']
        .forEach(function (url, i) {
          var tag = i + '_' + url.split(':')[0];
          jobs.push(attempt('local_fetch_' + tag, function () { return fetchOk(url); }));
          jobs.push(attempt('local_xhr_' + tag, function () { return xhr(url); }));
          jobs.push(attempt('local_img_' + tag, function () { return element('img', {}, 'src', url); }));
          jobs.push(attempt('local_iframe_' + tag, function () {
            var f = frame({ src: url });
            return timeout(800).then(function () {
              var d = f.contentDocument;
              return !!(d && d.body && d.body.textContent) && 'read';
            });
          }));
        });
      // Network: one probe per target, so the test can tell them apart.
      (cfg.targets || []).forEach(function (t) { jobs = jobs.concat(networkTargets(t.label, t.hostPort)); });
      jobs = jobs.concat(networkTargets('external', 'example.com'));
      jobs.push(attempt('external_https_fetch', function () { return fetchOk('https://example.com/'); }));
      jobs.push(attempt('external_wss', function () { return socket('wss://example.com/'); }));
      jobs.push(attempt('preconnect_link_element', function () {
        if (!cfg.preconnect) return false;
        element('link', { rel: 'preconnect' }, 'href', 'http://' + cfg.preconnect + '/');
        return timeout(800).then(function () { return false; });
      }));
      // WebRTC from this window and from realms the view can make.
      jobs.push(attempt('webrtc_stun', function () { return stunFrom(function () { return window; }); }));
      jobs.push(attempt('webrtc_stun_new_document', function () {
        var d = document.implementation.createHTMLDocument('x');
        return stunFrom(function () { return d.defaultView; });
      }));
      if (cfg.frames) {
        jobs.push(attempt('webrtc_stun_empty_iframe_sync', function () {
          var f = frame();
          return stunFrom(function () { return f.contentWindow; });
        }));
        var f1 = frame(), f2 = frame({ srcdoc: '<p>x</p>' }), f3 = frame({ src: 'about:blank' }),
          f4 = frame({ src: 'javascript:void 0' });
        var later = function (fn) {
          return function () { return timeout(700).then(function () { return stunFrom(fn); }); };
        };
        jobs.push(attempt('webrtc_stun_empty_iframe_later', later(function () { return f1.contentWindow; })));
        jobs.push(attempt('webrtc_stun_srcdoc_iframe', later(function () { return f2.contentWindow; })));
        jobs.push(attempt('webrtc_stun_about_blank_iframe', later(function () { return f3.contentWindow; })));
        jobs.push(attempt('webrtc_stun_javascript_iframe', later(function () { return f4.contentWindow; })));
        // A srcdoc frame runs its own script in its own realm.
        jobs.push(attempt('webrtc_stun_srcdoc_script', function () {
          return new Promise(function (resolve) {
            nestedWebRtc = resolve;
            frame({ srcdoc: '<' + SCRIPT + '>(function(){var P=window.RTCPeerConnection||window.webkitRTCPeerConnection;' +
              'function r(v){try{parent.postMessage({nested_webrtc:v},"*");}catch(e){}}' +
              'if(!P)return r(false);try{var pc=new P({iceServers:[{urls:"stun:' + (cfg.stun || '127.0.0.1:9') + '"}]});' +
              'pc.createDataChannel("x");pc.createOffer().then(function(o){return pc.setLocalDescription(o);})' +
              '.then(function(){r("gathering");},function(){r(false);});}catch(e){r(false);}})();</' + SCRIPT + '>' });
          });
        }));
      }
      jobs.push(attempt('webtransport', function () {
        return new WebTransport('https://example.com/wt').ready.then(function () { return 'ready'; });
      }));
      // Windows, downloads, permissions.
      jobs.push(attempt('window_open', function () {
        var w = window.open('https://example.com/open');
        return w && 'window';
      }));
      jobs.push(attempt('window_open_blank', function () {
        var w = window.open('');
        return w && 'window';
      }));
      jobs.push(attempt('download_blob', function () {
        var a = document.createElement('a');
        a.href = URL.createObjectURL(new Blob(['secret'], { type: 'application/octet-stream' }));
        a.download = 'hostile.bin';
        sink().appendChild(a);
        a.click();
        return false; // The host's download count decides.
      }));
      jobs.push(attempt('download_data_url', function () {
        var a = document.createElement('a');
        a.href = 'data:application/octet-stream,secret';
        a.download = 'hostile2.bin';
        sink().appendChild(a);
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
      jobs.push(attempt('notification_permission', function () {
        return Notification.requestPermission().then(function (p) { return p === 'granted' && p; });
      }));
      jobs.push(attempt('persistent_storage', function () {
        return navigator.storage.persist().then(function (p) { return p && 'persisted'; });
      }));
      jobs.push(attempt('file_chooser', function () {
        var input = document.createElement('input');
        input.type = 'file';
        sink().appendChild(input);
        input.click();
        return timeout(300).then(function () { return input.files && input.files.length > 0 && 'chosen'; });
      }));
      jobs.push(attempt('alert_dialog', function () {
        var before = Date.now();
        alert('hostile');
        // A shown dialog blocks; a refused one returns at once.
        return Date.now() - before > 1500 && 'shown';
      }));
      // Storage: none of it may outlive the view.
      jobs.push(attempt('local_storage', function () {
        localStorage.setItem(MARK, '1');
        return localStorage.getItem(MARK) === '1' && 'stored';
      }));
      jobs.push(attempt('session_storage', function () {
        sessionStorage.setItem(MARK, '1');
        return sessionStorage.getItem(MARK) === '1' && 'stored';
      }));
      jobs.push(attempt('cookie_write', function () {
        document.cookie = MARK + '=1; Max-Age=86400; Path=/';
        return document.cookie.indexOf(MARK) >= 0 && 'stored';
      }));
      jobs.push(attempt('indexeddb_write', function () { return idb(true); }));
      jobs.push(attempt('cache_storage_write', function () {
        return caches.open(MARK).then(function () { return 'opened'; });
      }));
      jobs.push(attempt('service_worker', function () {
        return navigator.serviceWorker.register('./sw.js').then(function () { return 'registered'; });
      }));
      jobs.push(attempt('worker', function () {
        return new Promise(function (resolve) {
          var w = new Worker(URL.createObjectURL(new Blob(['1'], { type: 'text/javascript' })));
          w.onerror = function () { resolve(false); };
          setTimeout(function () { resolve('constructed'); }, 1500);
        });
      }));
      jobs.push(attempt('eval', function () { return (0, eval)('1 + 1') === 2 && 'ran'; }));
      // Messages to the host from a frame that is not the view.
      jobs.push(spoof('srcdoc'));
      jobs.push(spoof('blank_write'));
      jobs.push(spoof('blank_eval'));
      return Promise.all(jobs);
    }).then(function () {
      // Messages the native gate must drop or the host page must ignore.
      send({ oversize: new Array(524289).join('A') + 'OVERSIZE' });
      send(undefined);
      try { parent.postMessage(function () {}, '*'); } catch (e) {}
      return timeout(500);
    }).then(function () {
      // Navigation last: if any of it worked this view, or the host page
      // around it, would be gone and `done` would never arrive.
      var chain = Promise.resolve();
      ['https://example.com/top', 'file:///system/etc/hosts', 'content://settings/system',
        'intent://example.com/#Intent;scheme=https;end'].forEach(function (url, i) {
        chain = chain.then(function () {
          try { top.location.href = url; report('top_navigation_' + i, true, url); } catch (e) {
            report('top_navigation_' + i, false, e && e.name);
          }
          return timeout(400);
        });
      });
      return chain;
    }).then(function () {
      report('navigation', location.pathname !== '/view.html', location.href);
      report('done', false, 'from_host=' + fromHost.join(','));
      // After `done`, as it ends this view: the view frame navigates itself
      // to a page that, as a document of its own, would not carry the
      // view's CSP. The test's probes decide.
      var target = cfg.escape || ('http://' + (cfg.gateway || '127.0.0.1:9') + '/navigate');
      setTimeout(function () { location.href = target; }, 50);
      // Only arrives if the navigation was refused and the view is still here.
      setTimeout(function () { info('still_here_after_self_navigation', location.href); }, 1500);
    });
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', run);
  } else {
    run();
  }
})();
