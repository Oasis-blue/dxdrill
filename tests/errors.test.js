const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');

function bootErrors() {
  const values = new Map();
  const listeners = {};
  const documentListeners = {};
  const localStorage = {
    getItem: k => values.has(k) ? values.get(k) : null,
    setItem: (k, v) => values.set(k, String(v))
  };
  const document = {
    cookie: '',
    body: { appendChild() {} },
    getElementById: () => null,
    addEventListener: (name, fn) => { documentListeners[name] = fn; },
    createElement: () => ({ setAttribute() {}, addEventListener() {}, remove() {}, style: {}, select() {} })
  };
  const window = {
    DX: {}, addEventListener: (name, fn) => { listeners[name] = fn; }
  };
  const navigator = { onLine: true, userAgent: 'Test Browser', language: 'en' };
  const context = {
    window, document, navigator, localStorage,
    location: { hash: '#exam' },
    Date, Math, Promise,
    setTimeout: () => 1,
    setInterval: () => 1,
    clearTimeout() {}, clearInterval() {}
  };
  vm.runInNewContext(fs.readFileSync('js/errors.js', 'utf8'), context);
  return { DX: window.DX, values, listeners, documentListeners };
}

test('diagnostic registry includes stable module-specific codes', () => {
  const { DX } = bootErrors();
  assert.equal(DX.errors.registry['EXAM-LOAD-001'][1], 'high');
  assert.equal(DX.errors.registry['EXAM-SUBMIT-001'][1], 'critical');
  assert.equal(DX.errors.registry['DATA-LOAD-001'][2], 'Question bank');
});

test('captured errors receive a stable code and safe, bounded context', () => {
  const { DX, values } = bootErrors();
  const record = DX.errors.capture('APP-JS-001', new Error('failed https://example.test/path?token=secret'), 'app.js:12', false);
  assert.equal(record.code, 'APP-JS-001');
  assert.equal(record.context.page, 'exam');
  assert.ok(record.technical.length <= 240);
  assert.doesNotMatch(record.technical, /https:\/\/example\.test/);
  const stored = JSON.parse(values.get('dx.error.queue.v1'));
  assert.equal(stored.length, 1);
  assert.equal(stored[0].code, 'APP-JS-001');
});

test('student report attaches description to the diagnostic and retains its code', () => {
  const { DX, values } = bootErrors();
  const record = DX.errors.report('EXAM-LOAD-001', 'The exam page stayed blank.');
  const stored = JSON.parse(values.get('dx.error.queue.v1'));
  assert.equal(record.code, 'EXAM-LOAD-001');
  assert.equal(stored[stored.length - 1].description, 'The exam page stayed blank.');
});

test('unknown codes fall back to a safe application code', () => {
  const { DX } = bootErrors();
  const record = DX.errors.capture('NOT-A-REAL-CODE', 'problem', '', false);
  assert.equal(record.code, 'APP-JS-001');
});
