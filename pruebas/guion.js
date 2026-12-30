// node pruebas/guion.js: el orden del video de Ctrl+G, con una voz y un reloj de mentira
const vm = require('vm'), fs = require('fs'), path = require('path'), assert = require('assert')
const lib = f => { const c = {}; vm.createContext(c); vm.runInContext(fs.readFileSync(path.join(__dirname, '../js', f), 'utf8').replace('.pragma library', ''), c); return c }
const A = lib('Astro.js'), I = lib('Informe.js'), G = lib('Guion.js')
const L = G.pasos(A, I, [{ c: 0, nombre: 'Ricardo', aspectos: [{ i: 1, k: 6, a: 2, o: 0.5 }] }, { c: 1, nombre: 'Natalia', aspectos: [] }], '30 de diciembre de 2026', '10:05', 'Buenos Aires', 2)
const T = G.textos(L)
let hecho = [], g, vozPrimero = false
const o = { mostrar: p => hecho.push(p.placa ? 'placa' : 'carta' + p.c), esperar: ms => { esperas.push(ms) }, decir: i => { dice = i }, terminar: () => hecho.push('fin') }
const esperas = []
let dice = -1
g = G.crear(L, o); g.empezar()
for (let v = 0; v < 100 && hecho[hecho.length - 1] !== 'fin'; v++) {
    const d = dice, n = g.paso(); dice = -1
    if (v % 2) { if (d >= 0) g.dijo(d); if (d >= 0) assert.strictEqual(g.paso(), n, 'cortó antes de tiempo'); g.pasoTiempo() }
    else { g.pasoTiempo(); if (d >= 0) { assert.strictEqual(g.paso(), n, 'cortó la voz'); g.dijo(d) } }
}
assert.strictEqual(hecho.join(' '), 'placa placa carta0 carta0 carta0 carta0 carta1 carta1 carta1 placa fin')
assert(T[1].endsWith('sobre las cartas natales de Ricardo y Natalia.')); assert(T.includes('Carta de Natalia: no hay aspectos para informar.'))
assert.strictEqual(esperas.join(), '4000,7000,1500,2500,2000,3000,2000,2000,1500,2500,2000,2000,20000')
console.log(T.join('\n')); console.log('guion: bien')
