// Cho trang web dùng navigator.requestMIDIAccess như trên Chrome, dữ liệu lấy từ CoreMIDI của app.
(function () {
  if (navigator.requestMIDIAccess || !window.webkit || !window.webkit.messageHandlers || !window.webkit.messageHandlers.midi) return;
  var ports = new Map(), access = null, ready = false, waiting = [];
  function mkInput(p) {
    return {
      id: p.id, name: p.name, manufacturer: p.man || '', type: 'input', state: 'connected', connection: 'open',
      onmidimessage: null, _l: [],
      addEventListener: function (t, f) { if (t === 'midimessage') this._l.push(f); },
      removeEventListener: function (t, f) { this._l = this._l.filter(function (x) { return x !== f; }); },
      open: function () { return Promise.resolve(this); }, close: function () { return Promise.resolve(this); }
    };
  }
  window.__hocdanMidi = {
    ports: function (list) {
      var seen = {};
      list.forEach(function (p) { seen[p.id] = 1; if (!ports.has(p.id)) ports.set(p.id, mkInput(p)); });
      Array.from(ports.keys()).forEach(function (id) { if (!seen[id]) ports.delete(id); });
      if (!ready) { ready = true; waiting.forEach(function (f) { f(); }); waiting = []; }
      else if (access && typeof access.onstatechange === 'function') { try { access.onstatechange({ port: null }); } catch (e) {} }
    },
    msg: function (id, data) {
      var p = ports.get(id); if (!p) return;
      var ev = { data: new Uint8Array(data), timeStamp: performance.now(), target: p };
      if (typeof p.onmidimessage === 'function') p.onmidimessage(ev);
      p._l.forEach(function (f) { f(ev); });
    }
  };
  navigator.requestMIDIAccess = function () {
    return new Promise(function (res) {
      if (!access) access = { inputs: ports, outputs: new Map(), sysexEnabled: false, onstatechange: null, addEventListener: function () {} };
      var done = function () { res(access); };
      if (ready) done(); else { waiting.push(done); setTimeout(function () { if (!ready) { ready = true; done(); } }, 1500); }
      window.webkit.messageHandlers.midi.postMessage({ cmd: 'list' });
    });
  };
  window.__hocdanNative = { bluetooth: function () { window.webkit.messageHandlers.midi.postMessage({ cmd: 'bt' }); } };
})();
