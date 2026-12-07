// MockStudio spike (openspec mock-studio tasks 3.1, design MS1). Under the
// trusted host's response CSP, can a bundled page build a node tree with
// element APIs in a closed shadow root and style it through CSSOM? Each
// check reports {attempt, outcome, detail} like hostile.js: "ALLOWED" means
// the thing worked, "blocked" that it did not. The positive paths must be
// ALLOWED; the markup and inline-style sinks must stay blocked.
(function () {
  'use strict';
  var params = new URLSearchParams(location.search);
  var channel = params.get('channel');
  var host = window.hermesCanvasHost;

  function post(type, fields) {
    host.postMessage(JSON.stringify(Object.assign({ v: 1, channel: channel, type: type }, fields)));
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
  function check(name, fn) {
    var result;
    try { result = fn(); } catch (e) { result = [false, e && (e.name || e)]; }
    report(name, result[0], result[1]);
  }
  function color(el) { return getComputedStyle(el).color; }
  function nextFrame() {
    return new Promise(function (resolve) { requestAnimationFrame(function () { setTimeout(resolve, 50); }); });
  }

  var holder = document.createElement('div');
  document.body.appendChild(holder);
  var root = holder.attachShadow({ mode: 'closed' });

  // The node tree, built as the Studio page builds it.
  function el(tag, cls, mid) {
    var e = document.createElement(tag);
    if (cls) e.setAttribute('class', cls);
    e.setAttribute('data-mid', mid);
    return e;
  }
  var main = el('main', 'screen', 'content');
  var sheetTarget = el('p', 'sheet-target', 'sheet_target');
  sheetTarget.textContent = 'adopted sheet';
  var ruleTarget = el('p', 'rule-target', 'rule_target');
  ruleTarget.textContent = 'insertRule';
  var inlineTarget = el('p', 'inline-target', 'inline_target');
  inlineTarget.textContent = 'setProperty';
  var packTarget = el('p', 'spike-pack', 'pack_target');
  packTarget.textContent = 'pack link';
  var markup = el('p', 'markup', 'markup');
  markup.textContent = '<img src=x onerror="window.__spikeRan=1">';
  var svg = document.createElementNS('http://www.w3.org/2000/svg', 'svg');
  svg.setAttribute('viewBox', '0 0 10 10');
  svg.setAttribute('data-mid', 'chart');
  var rect = document.createElementNS('http://www.w3.org/2000/svg', 'rect');
  rect.setAttribute('width', '10');
  rect.setAttribute('height', '10');
  rect.setAttribute('class', 'bar');
  rect.setAttribute('data-mid', 'bar');
  svg.appendChild(rect);
  var attrTarget = el('p', 'attr-target', 'attr_target');
  attrTarget.textContent = 'style attribute';
  var styleElTarget = el('p', 'style-el-target', 'style_el_target');
  styleElTarget.textContent = 'style element';
  [sheetTarget, ruleTarget, inlineTarget, packTarget, markup, svg, attrTarget, styleElTarget].forEach(function (n) {
    main.appendChild(n);
  });
  root.appendChild(main);

  function run() {
    post('ready', { engine: 'cssom_spike', engine_version: '0' });
    report('user_agent', true, navigator.userAgent);

    check('closed_shadow_root', function () {
      return [holder.shadowRoot === null && root.querySelectorAll('[data-mid]').length === 10, holder.shadowRoot];
    });
    check('markup_text_stays_text', function () {
      return [markup.childElementCount === 0 && markup.textContent.indexOf('<img') === 0 && !window.__spikeRan,
        markup.childElementCount];
    });

    // Path 1: a constructed sheet adopted by the shadow root.
    check('constructed_sheet_replace_sync', function () {
      var sheet = new CSSStyleSheet();
      sheet.replaceSync('.sheet-target { color: rgb(1, 2, 3); } .bar { fill: rgb(7, 8, 9); }');
      root.adoptedStyleSheets = [sheet];
      return [color(sheetTarget) === 'rgb(1, 2, 3)' && getComputedStyle(rect).fill === 'rgb(7, 8, 9)',
        color(sheetTarget)];
    });
    // The same sheet, rule by rule: a selector, then each declaration through
    // the rule's style object (no declaration text is parsed).
    check('constructed_sheet_insert_rule', function () {
      var sheet = new CSSStyleSheet();
      var index = sheet.insertRule('.rule-target {}', 0);
      sheet.cssRules[index].style.setProperty('color', 'rgb(4, 5, 6)');
      root.adoptedStyleSheets = root.adoptedStyleSheets.concat([sheet]);
      return [color(ruleTarget) === 'rgb(4, 5, 6)', color(ruleTarget)];
    });
    // Path 2: per-element style.setProperty.
    check('element_style_set_property', function () {
      inlineTarget.style.setProperty('color', 'rgb(10, 11, 12)');
      return [color(inlineTarget) === 'rgb(10, 11, 12)', color(inlineTarget)];
    });

    // Must stay refused by the policy.
    check('style_attribute_markup', function () {
      attrTarget.setAttribute('style', 'color: rgb(13, 14, 15)');
      return [color(attrTarget) === 'rgb(13, 14, 15)', color(attrTarget)];
    });
    check('style_element_text', function () {
      var style = document.createElement('style');
      style.textContent = '.style-el-target { color: rgb(16, 17, 18); }';
      root.appendChild(style);
      return [color(styleElTarget) === 'rgb(16, 17, 18)', color(styleElTarget)];
    });
    check('inner_html_in_shadow_root', function () {
      root.innerHTML = '<b>x</b>';
      return [true, 'assigned'];
    });

    // A bundled pack stylesheet linked inside the shadow root (style-src 'self').
    var link = document.createElement('link');
    link.setAttribute('rel', 'stylesheet');
    link.setAttribute('href', 'cssom_spike_pack.css');
    var linked = new Promise(function (resolve) {
      link.onload = function () { resolve(true); };
      link.onerror = function () { resolve(false); };
      setTimeout(function () { resolve(false); }, 4000);
    });
    root.appendChild(link);
    linked.then(nextFrame).then(function () {
      report('pack_link_in_shadow_root', color(packTarget) === 'rgb(19, 20, 21)', color(packTarget));
      // The pack's custom property reaches a constructed-sheet rule.
      var sheet = new CSSStyleSheet();
      var index = sheet.insertRule('.spike-pack {}', 0);
      sheet.cssRules[index].style.setProperty('background-color', 'var(--pk-spike)');
      root.adoptedStyleSheets = root.adoptedStyleSheets.concat([sheet]);
      report('pack_variable_in_constructed_rule',
        getComputedStyle(packTarget).backgroundColor === 'rgb(22, 23, 24)',
        getComputedStyle(packTarget).backgroundColor);
      report('done', false, '');
    });
  }

  if (!host || !channel) return;
  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', run);
  } else {
    run();
  }
})();
