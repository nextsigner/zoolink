// node pruebas/informe.js: perfiles y textos que se informan
const vm = require('vm'), fs = require('fs'), path = require('path'), assert = require('assert')
const lib = f => { const c = {}; vm.createContext(c); vm.runInContext(fs.readFileSync(path.join(__dirname, '../js', f), 'utf8').replace('.pragma library', ''), c); return c }
const A = lib('Astro.js'), I = lib('Informe.js')
const cusp = Array.from({ length: 12 }, (_, i) => i * 30)
const carta = o => ({ cusp, c: Array.from({ length: 20 }, (_, i) => o[i] === undefined ? { falla: true } : { g: o[i], r: false, h: 1 }) })
const ver = (t, n, orbe = 1) => I.buscar(A, carta(t), carta(n), orbe).map(x => I.texto(A, x)).join('|')
assert.strictEqual(ver({ 1: 359.8 }, { 0: 0.1 }), 'Luna por la casa 12, en conjunción con Sol natal, a 18 minutos')
assert.strictEqual(ver({ 1: 10 }, { 6: 130 }), 'Luna por la casa 1, en trígono con Saturno natal, exacto')
assert.strictEqual(ver({ 1: 10 }, { 6: 280.5 }), 'Luna por la casa 1, en cuadratura con Saturno natal, a 30 minutos')
assert.strictEqual(ver({ 1: 10 }, { 6: 191.02 }, 2), 'Luna por la casa 1, en oposición con Saturno natal, a 1 grado y 1 minuto')
assert.strictEqual(ver({ 1: 10 }, { 6: 70 }), '')                                              // el sextil no se informa
assert.strictEqual(ver({ 10: 5, 11: 185 }, { 0: 5 }), 'Nodo Sur por la casa 1, en conjunción con Sol natal, exacto')      // una sola vez
assert.strictEqual(ver({ 10: 5, 11: 185 }, { 0: 95 }), 'Nodo Norte por la casa 7, en cuadratura con Sol natal, exacto')
assert.strictEqual(I.relato(A, [{ c: 0, nombre: 'X', aspectos: [] }], null).length, 0)
assert.strictEqual(I.relato(A, [], carta({ 1: 184.72 })).map(x => x.t).join('|'), 'Posiciones de los cuerpos|Luna: 4 grados 43 minutos de Libra, casa 1')
assert.strictEqual(I.relato(A, [], carta({ 1: 184.72 }), { c: 0, nombre: 'X', cusp }).map(x => x.t).join('|'), 'Posiciones de los cuerpos, en las casas natales de X|Luna: 4 grados 43 minutos de Libra, casa 7')
assert.strictEqual([0, 1, 2, 3].map(a => I.color(A, a)).join(), ['Conjunción', 'Oposición', 'Trígono', 'Cuadratura'].map(n => A.aspectos.find(x => x.n === n).c).join())
assert.strictEqual(I.color(A, -1), '')
const L = I.buscar(A, carta({ 1: 10, 2: 10 }), carta({ 6: 10 }), 1)
assert.strictEqual(I.mensaje(A, L, L.map(I.clave)), '')
assert(I.mensaje(A, L, [I.clave(L[0])]).startsWith('NUEVOS:\nMercurio'))
for (const f of fs.readdirSync(path.join(__dirname, '../perfiles'))) {
    const p = JSON.parse(fs.readFileSync(path.join(__dirname, '../perfiles', f), 'utf8'))
    assert.strictEqual(f, 'perfil_' + p.usuario + '.json')
    for (const c of p.cartas) for (const k of ['n', 'd', 'm', 'a', 'h', 'min', 'gmt', 'lat', 'lon', 'alt', 'c']) assert(c.params[k] !== undefined, f + ' ' + k)
}
console.log('informe y perfiles: bien')
