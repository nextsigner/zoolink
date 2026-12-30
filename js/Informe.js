.pragma library
// Qué se informa: aspectos de los cuerpos en tránsito a las cartas del perfil, y sus textos.

// Solo estos cuatro. a: grados. z: su lugar en A.aspectos, que tiene los colores de zoolv6
var aspectos = [{ n: 'conjunción', a: 0, z: 3 }, { n: 'oposición', a: 180, z: 0 }, { n: 'trígono', a: 120, z: 2 }, { n: 'cuadratura', a: 90, z: 1 }]
// Color de un aspecto, o '' si a es -1
function color(A, a) { return a >= 0 ? A.aspectos[aspectos[a].z].c : '' }

// Los nodos están siempre enfrentados, así que casi todo lo que forma uno lo forma también el otro.
// Cada cosa se cuenta una vez: 10 es el Nodo Sur y 11 el Norte.
function _repetido(i, k, a) {
    if (i === 10 && (k === 10 || k === 11)) return true
    if ((i === 10 || k === 10) && (a === 1 || a === 3)) return true
    return a === 1 && (i === 11 || k === 11)
}
// Aspectos entre el cielo (transito) y una carta (natal), del más exacto al menos exacto:
// [{i: cuerpo en tránsito, k: cuerpo natal, a: aspecto, o: orbe en grados, h: casa natal por la que pasa i}]
function buscar(A, transito, natal, orbe) {
    let L = []
    for (let i = 0; i < 20; i++) for (let k = 0; k < 20; k++) {
        if (transito.c[i].falla || natal.c[k].falla) continue
        let d = Math.abs(A.norm180(transito.c[i].g - natal.c[k].g))
        for (let a = 0; a < 4; a++) {
            let o = Math.abs(d - aspectos[a].a)
            if (o <= orbe && !_repetido(i, k, a)) L.push({ i: i, k: k, a: a, o: o, h: A.casaDe(transito.c[i].g, natal.cusp) })
        }
    }
    L.sort(function (x, y) { return x.o - y.o })
    return L
}
function clave(x) { return x.i + '-' + x.k + '-' + x.a }

function _plural(n, t) { return n + ' ' + t + (n === 1 ? '' : 's') }
function _orbe(o) {
    let m = Math.round(o * 60), g = Math.floor(m / 60)
    m = m % 60
    if (!g && !m) return 'exacto'
    return 'a ' + (g ? _plural(g, 'grado') : '') + (g && m ? ' y ' : '') + (m ? _plural(m, 'minuto') : '')
}
// "Luna por la casa 8, en trígono con Saturno natal, a 20 minutos"
function texto(A, x) { return A.cuerpos[x.i] + ' por la casa ' + x.h + ', en ' + aspectos[x.a].n + ' con ' + A.cuerpos[x.k] + ' natal, ' + _orbe(x.o) }
// "Luna: 4 grados 43 minutos de Libra, casa 8"
// h: casa
function posicion(A, i, b, h) {
    let p = A.pos(b.g)
    return A.cuerpos[i] + ': ' + _plural(p.gr, 'grado') + ' ' + _plural(p.mi, 'minuto') + ' de ' + A.signos[p.s] + ', casa ' + h + (b.r ? ', retrógrado' : '')
}

// Lo que se va a decir: [{t: texto, c: carta (-1 ninguna), i: cuerpo en tránsito y k: cuerpo natal a resaltar (-1 ninguno),
// a: aspecto entre los dos, para trazarlo}]. En lo que no es un aspecto, a no está
// revisiones: [{c, nombre, aspectos}]. cielo: se dicen también todas las posiciones (vigilia),
// en las casas natales de base: {c, nombre, cusp}, o en las del momento si no hay
function relato(A, revisiones, cielo, base) {
    let L = []
    for (let r = 0; r < revisiones.length; r++) {
        let v = revisiones[r], n = v.aspectos.length
        if (!n) continue
        L.push({ t: 'Carta de ' + v.nombre + ': ' + _plural(n, 'aspecto'), c: v.c, i: -1, k: -1 })
        for (let k = 0; k < n; k++) L.push({ t: texto(A, v.aspectos[k]), c: v.c, i: v.aspectos[k].i, k: v.aspectos[k].k, a: v.aspectos[k].a })
    }
    if (cielo) {
        let c = base ? base.c : -1
        L.push({ t: 'Posiciones de los cuerpos' + (base ? ', en las casas natales de ' + base.nombre : ''), c: c, i: -1, k: -1 })
        for (let i = 0; i < 20; i++) if (!cielo.c[i].falla) L.push({ t: posicion(A, i, cielo.c[i], base ? A.casaDe(cielo.c[i].g, base.cusp) : cielo.c[i].h), c: c, i: i, k: -1 })
    }
    return L
}
// Mensaje para Pushover (admite hasta 1024 letras), o '' si no hay nada nuevo.
// antes: claves del aviso anterior. Los aspectos nuevos van primero
function mensaje(A, aspectosDeCarta, antes) {
    let N = [], V = []
    for (let k = 0; k < aspectosDeCarta.length; k++) (antes.indexOf(clave(aspectosDeCarta[k])) < 0 ? N : V).push(texto(A, aspectosDeCarta[k]))
    if (!N.length) return ''
    let L = ['NUEVOS:'].concat(N, V.length ? ['', 'SIGUEN:'] : [], V), s = ''
    for (let i = 0; i < L.length; i++) {
        if (s.length + L[i].length > 980) return s + '\n(y más)'
        s += (i ? '\n' : '') + L[i]
    }
    return s
}
