// node pruebas/grabador.js: qué hace Ctrl+G según el plugin que haya en el equipo
const fs = require('fs'), path = require('path'), assert = require('assert'), vm = require('vm')
const src = fs.readFileSync(path.join(__dirname, '../Grabador.qml'), 'utf8')
const f = n => src.match(new RegExp('^    function ' + n + '\\(.*\\}$', 'm')) || src.match(new RegExp('^    function ' + n + '\\([\\s\\S]*?^    \\}', 'm'))
const ins = src.match(/        function onInstalado[\s\S]*?^        \}/m)[0]
// disco: versión descargada ('' ninguna). usada: la que otra app dejó cargada. red: la publicada ('' sin internet)
function probar({ disco = '', usada = '', red = '1.2.0' }) {
    const r = [], c = { r, activo: false, plugin: null, bajado: false, bajando: false, pasos: [], nombre: '', cartel: '', nombrePlugin: 'p', versionMinima: '1.2.0',
        unik: { getFile: () => disco ? `{"version":"${disco}"}` : 'error' },
        plugins: { carpeta: () => 'x', cargar() { if (!usada) usada = disco; return usada !== '' }, instalar() { r.push('baja'); if (red) { disco = red; this.cargar() } c.onInstalado('p', red !== '', 'sin red') } },
        crear() { c.plugin = usada >= '1.2.0' ? { iniciarVentana() {} } : {}; return true }, prepararVoz: () => r.push('graba'),
        terminar(a, e) { if (!c.activo) return; c.activo = false; if (e) r.push('error') }, reiniciar: () => r.push('reinicio') }
    c.g = c; vm.createContext(c); vm.runInContext(['empezar', 'sirve', 'vieja', 'pedirReinicio'].map(n => f(n)[0]).concat(ins).join('\n'), c)
    c.empezar([], 'a'); return { r: r.join(), otra() { r.length = 0; c.activo = false; c.empezar([], 'a'); return r.join() } }
}
assert.strictEqual(probar({ disco: '1.2.0' }).r, 'graba')
assert.strictEqual(probar({}).r, 'baja,graba')
assert.strictEqual(probar({ disco: '1.1.0' }).r, 'baja,graba')                      // el caso de Ricardo: antes daba error
const p = probar({ disco: '1.1.0', usada: '1.1.0' }); assert.strictEqual(p.r, 'baja,reinicio'); assert.strictEqual(p.otra(), 'reinicio')
assert.strictEqual(probar({ disco: '1.1.0', red: '' }).r, 'baja,error')
console.log('grabador: bien')
