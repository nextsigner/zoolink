.pragma library
// El video de Ctrl+G, paso por paso. No usa QML: "o" es quien hace las cosas (Grabador.qml, o pruebas/guion.js).
//   "Ricardo Martín Pizarro presenta" -> qué se va a ver -> cada carta activa con sus aspectos -> cierre
// Las placas y el cierre son como los de la aplicación Judo, pero acá la voz también los dice.

var CIERRE = { renglones: [["Creado en Runik", 2.4], ["Una aplicación desarrollada por Ricardo Martín Pizarro", 1.4]], pie: "Buenos Aires Argentina 2027" }

function _lista(L) { return L.length < 2 ? L.join('') : L.slice(0, -1).join(', ') + ' y ' + L[L.length - 1] }

// I: Informe.js. revisiones: [{c, nombre, aspectos}]. fecha: "30 de diciembre de 2026". hora: "10:05". lugar: el del mapa
// Cada paso: {voz: lo que dice, ms: lo que dura como mínimo, placa: {renglones, pie} o null, c: carta, i: tránsito, k: natal}
function pasos(A, I, revisiones, fecha, hora, lugar) {
    let nombres = _lista(revisiones.map(function (v) { return v.nombre })), cartas = revisiones.length === 1 ? 'la carta natal de ' : 'las cartas natales de '
    let L = [
        { voz: 'Ricardo Martín Pizarro presenta.', ms: 4000, c: -1, i: -1, k: -1,
          placa: { renglones: [['Ricardo Martín Pizarro', 2.2], ['Presenta', 1.5]], pie: '' } },
        { voz: 'Zoolink, el rectángulo zodiacal. Vamos a ver los tránsitos del ' + fecha + ' a las ' + hora + ', hora de Argentina, sobre ' + cartas + nombres + '.',
          ms: 7000, c: -1, i: -1, k: -1,
          placa: { renglones: [['Zoolink', 2.6], ['Tránsitos del ' + fecha + ', ' + hora, 1.5], ['Sobre ' + cartas + nombres, 1.8]], pie: lugar } }
    ]
    for (let r = 0; r < revisiones.length; r++) {
        let v = revisiones[r], n = v.aspectos.length
        L.push({ voz: '', ms: 1500, placa: null, c: v.c, i: -1, k: -1 })
        L.push({ voz: 'Carta de ' + v.nombre + ': ' + (n ? I._plural(n, 'aspecto') : 'ahora no hay aspectos para informar') + '.', ms: 2500, placa: null, c: v.c, i: -1, k: -1 })
        for (let q = 0; q < n; q++) L.push({ voz: I.texto(A, v.aspectos[q]) + '.', ms: 3000, placa: null, c: v.c, i: v.aspectos[q].i, k: v.aspectos[q].k })
        L.push({ voz: '', ms: 2000, placa: null, c: v.c, i: -1, k: -1 })
    }
    L.push({ voz: CIERRE.renglones[0][0] + '. ' + CIERRE.renglones[1][0] + '. ' + CIERRE.pie + '.', ms: 7000, placa: CIERRE, c: -1, i: -1, k: -1 })
    return L
}
// Las frases que hay que preparar. "frase" queda en cada paso: su número, o -1 si no dice nada
function textos(L) {
    let T = []
    for (let i = 0; i < L.length; i++) { L[i].frase = L[i].voz ? T.length : -1; if (L[i].voz) T.push(L[i].voz) }
    return T
}
// Un paso termina cuando pasó su tiempo y la voz dijo todo
function crear(L, o) {
    let n = -1, tiempo = false, voz = false, fin = false
    function seguir() {
        n++
        if (n >= L.length) { fin = true; o.terminar(); return }
        tiempo = false
        voz = L[n].frase < 0
        o.mostrar(L[n])
        o.esperar(L[n].ms)
        if (!voz) o.decir(L[n].frase)
    }
    return {
        empezar: seguir,
        parar: function () { fin = true },
        paso: function () { return n },
        pasoTiempo: function () { if (fin) return; tiempo = true; if (voz) seguir() },
        dijo: function (frase) { if (fin || n < 0 || frase !== L[n].frase) return; voz = true; if (tiempo) seguir() }
    }
}
