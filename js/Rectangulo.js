.pragma library
// Rectángulo zodiacal: el mapa dibujado sobre un rectángulo en vez de una rueda (Canvas 2D).
// El Ascendente de la carta natal queda en la mitad del lado izquierdo y los signos giran al revés de las agujas,
// como en la rueda. Adentro van los cuerpos de una carta natal y afuera los que están en tránsito.
// Cada grado ocupa el mismo largo del borde: los 12 signos miden igual, y dos
// grados opuestos siempre quedan enfrentados con el centro en el medio.

function norm(g) { g = g % 360; return g < 0 ? g + 360 : g }

// Punto del borde, desde el centro. s: largo recorrido desde la mitad del lado izquierdo, hacia abajo.
// a, b: mitad del ancho y del alto
function _borde(s, a, b) {
    let P = 4 * (a + b)
    s = s % P; if (s < 0) s += P
    if (s <= b) return { x: -a, y: s }
    s -= b
    if (s <= 2 * a) return { x: -a + s, y: b }
    s -= 2 * a
    if (s <= 2 * b) return { x: a, y: b - s }
    s -= 2 * b
    if (s <= 2 * a) return { x: a - s, y: -b }
    s -= 2 * a
    return { x: -a, y: -b + s }
}
// Lleva un punto, por la línea que pasa por el centro, a un rectángulo de mitades a y b
function _llevar(p, a, b) {
    let t = 1 / Math.max(Math.abs(p.x) / a, Math.abs(p.y) / b)
    return { x: p.x * t, y: p.y * t }
}

// Rectángulo de puntas redondeadas por donde van los cuerpos, como lista de puntos:
// {x, y, nx, ny (hacia adentro), s (largo recorrido), t (ángulo desde el centro)}
function _pista(a, b, ro) {
    let L = [], N = 24, D = Math.PI / 180
    let pon = function (x, y, nx, ny) { L.push({ x: x, y: y, nx: nx, ny: ny }) }
    let recta = function (x1, y1, x2, y2, nx, ny) { for (let i = 0; i <= 40; i++) pon(x1 + (x2 - x1) * i / 40, y1 + (y2 - y1) * i / 40, nx, ny) }
    let punta = function (cx, cy, desde) { for (let i = 1; i < N; i++) { let k = (desde - 90 * i / N) * D; pon(cx + ro * Math.cos(k), cy + ro * Math.sin(k), -Math.cos(k), -Math.sin(k)) } }
    recta(-a, 0, -a, b - ro, 1, 0); punta(-a + ro, b - ro, 180)
    recta(-a + ro, b, a - ro, b, 0, -1); punta(a - ro, b - ro, 90)
    recta(a, b - ro, a, -b + ro, -1, 0); punta(a - ro, -b + ro, 0)
    recta(a - ro, -b, -a + ro, -b, 0, 1); punta(-a + ro, -b + ro, -90)
    recta(-a, -b + ro, -a, 0, 1, 0)
    let s = 0
    for (let i = 0; i < L.length; i++) {
        if (i) s += Math.sqrt(Math.pow(L[i].x - L[i - 1].x, 2) + Math.pow(L[i].y - L[i - 1].y, 2))
        L[i].s = s
        L[i].t = _angulo(L[i])
    }
    L[L.length - 1].t = 360
    return L
}
// 0 a la izquierda, 90 abajo, 180 a la derecha, 270 arriba
function _angulo(p) { return norm(180 - Math.atan2(p.y, p.x) * 180 / Math.PI) }
// Interpola la pista por la clave dada ('s' o 't')
function _enPista(L, clave, v) {
    let i = 0, j = L.length - 1
    while (j - i > 1) { let m = (i + j) >> 1; if (L[m][clave] <= v) i = m; else j = m }
    let p = L[i], q = L[j], d = q[clave] - p[clave], f = d > 1e-9 ? (v - p[clave]) / d : 0
    let r = {}
    for (let k in p) r[k] = p[k] + (q[k] - p[k]) * f
    return r
}

// Separa lo que quedaría encimado: e.s es el lugar exacto y e.v donde se dibuja. T: largo total
function _separar(L, sep, T) {
    let n = L.length
    if (n < 2) { if (n) L[0].v = L[0].s; return }
    L.sort(function (a, b) { return a.s - b.s })
    sep = Math.min(sep, T / n)
    let gr = L.map(function (e) { return { m: e.s, e: [e], s: e.s } })
    for (let vuelta = 0; vuelta < 60; vuelta++) {
        let junto = false
        for (let i = 0; i < gr.length && gr.length > 1; i++) {
            let k = (i + 1) % gr.length, a = gr[i], b = gr[k], mb = b.m + (k === 0 ? T : 0)
            if (mb - a.m < (a.e.length + b.e.length) / 2 * sep - 1e-6) {
                a.s += b.s + (k === 0 ? T * b.e.length : 0)
                a.e = a.e.concat(b.e); a.m = a.s / a.e.length
                gr.splice(k, 1)
                junto = true
                break
            }
        }
        if (!junto) break
    }
    for (let i = 0; i < gr.length; i++) for (let k = 0; k < gr[i].e.length; k++) {
        let v = gr[i].m + (k - (gr[i].e.length - 1) / 2) * sep
        gr[i].e[k].v = ((v % T) + T) % T
    }
}

// Medidas del dibujo para una pantalla de w x h
function medidas(w, h) {
    let a = w * 0.34, b = h * 0.34                  // el rectángulo es el 68% de la pantalla
    let u = Math.min(w, h * 0.56)
    let banda = u * 0.056, gl = u * 0.07            // franja de los signos y tamaño de los glifos de adentro
    let ext = u * 0.06, calle = u * 0.02            // glifos de afuera, y lugar que los separa del borde
    let rc = u * 0.038                              // indicadores de las casas
    let textos = h * 0.1 - w * 0.092                // alto que queda arriba y abajo para los textos
    return { a: a, b: b, u: u, banda: banda, gl: gl, anillo: banda + gl * 0.95, ext: ext, calle: calle, rc: rc, textos: textos,
             ca: w / 2 - rc - 2, cb: h / 2 - textos - rc - 2,     // por dónde van los indicadores: lo más lejos que entra
             mundo: u * 0.112 }
}

// o: {w, h, cielo: {cusp, asc, c: [{g, r}]}, natal: {cusp, asc, c} o null, selT, selN (cuerpos resaltados, o -1), A: Astro.js, G: Glifos.js}
// Devuelve dónde quedó cada cuerpo, para el toque: [{n: es natal, i, x, y, r}]
function dibujar(ctx, o) {
    let A = o.A, G = o.G, car = o.cielo, M = medidas(o.w, o.h), pos = []
    let a = M.a, b = M.b, gl = M.gl, cx = o.w / 2, cy = o.h / 2, P = 4 * (a + b), rc = M.rc
    let ori = (o.natal || car).asc, dentro = (o.natal || car).cusp     // el mapa se orienta por la carta de adentro
    // Punto del borde de una longitud, y el mismo punto más adentro (o más afuera, si es negativo)
    let en = function (g) { return _borde(norm(g - ori) / 360 * P, a, b) }
    let hasta = function (g, ma, mb) { let p = _llevar(en(g), ma, mb); return { x: cx + p.x, y: cy + p.y } }
    let a_ = function (g, adentro) { return hasta(g, a - adentro, b - adentro) }
    let linea = function (p, q, ancho, color) { ctx.beginPath(); ctx.moveTo(p.x, p.y); ctx.lineTo(q.x, q.y); ctx.lineWidth = ancho; ctx.strokeStyle = color; ctx.stroke() }
    let texto = function (t, x, y, n, color) { ctx.font = 'bold ' + Math.max(9, Math.round(n)) + 'px sans-serif'; ctx.fillStyle = color; ctx.fillText(t, x, y) }
    ctx.textAlign = 'center'; ctx.textBaseline = 'middle'; ctx.lineJoin = 'round'
    ctx.fillStyle = 'black'; ctx.fillRect(0, 0, o.w, o.h)

    // --- Signos: cada uno pinta su sector entero y después se tapa el interior de negro ---
    let puntas = [b, b + 2 * a, 3 * b + 2 * a, 3 * b + 4 * a].map(function (s) { return s / P * 360 })
    for (let s = 0; s < 12; s++) {
        let g0 = norm(s * 30 - ori), p = a_(s * 30, 0), q = a_(s * 30 + 30, 0)
        ctx.beginPath(); ctx.moveTo(cx, cy); ctx.lineTo(p.x, p.y)
        let E = []
        for (let k = 0; k < 4; k++) { let d = norm(puntas[k] - g0); if (d > 0 && d < 30) E.push(d) }
        E.sort(function (x, y) { return x - y })
        for (let k = 0; k < E.length; k++) { let e = a_(s * 30 + E[k], 0); ctx.lineTo(e.x, e.y) }
        ctx.lineTo(q.x, q.y); ctx.closePath()
        ctx.fillStyle = A.coloresSignos[s % 4]; ctx.fill()
    }
    for (let s = 0; s < 12; s++) linea({ x: cx, y: cy }, a_(s * 30, 0), 3, 'black')
    ctx.fillStyle = 'black'; ctx.fillRect(cx - a + M.banda, cy - b + M.banda, 2 * (a - M.banda), 2 * (b - M.banda))
    ctx.lineWidth = 1.5; ctx.strokeStyle = 'white'; ctx.strokeRect(cx - a + M.banda, cy - b + M.banda, 2 * (a - M.banda), 2 * (b - M.banda))

    // --- Grados: marcas cada 1, 5 y 10 ---
    ctx.beginPath()
    for (let g = 0; g < 360; g++) {
        let p = a_(g, M.banda), q = a_(g, M.banda + gl * (g % 10 === 0 ? 0.24 : g % 5 === 0 ? 0.18 : 0.1))
        ctx.moveTo(p.x, p.y); ctx.lineTo(q.x, q.y)
    }
    ctx.lineWidth = 1; ctx.strokeStyle = 'white'; ctx.stroke()

    // --- Casas natales: del centro al borde rojo, con su número cerca del mundo ---
    for (let i = 0; i < 12; i++) {
        let eje = i % 3 === 0
        linea({ x: cx, y: cy }, a_(dentro[i], 0), eje ? 3 : 1.5, eje ? 'white' : '#aaaaaa')
    }
    // Sobre los colores de los signos la línea blanca no se distingue: ahí va con borde negro
    for (let i = 0; i < 12; i++) {
        let p = a_(dentro[i], M.banda), q = a_(dentro[i], 0)
        linea(p, q, i % 3 === 0 ? 7 : 5, 'black'); linea(p, q, i % 3 === 0 ? 3 : 2, 'white')
    }
    for (let s = 0; s < 12; s++) {
        // El glifo del signo va en el medio, o al costado si justo pasa una línea de casa
        let m = s * 30 + 15, mejor = m, lejos = -1
        for (let d = 0; d <= 9; d += 3) for (let l = -1; l <= 1; l += 2) {
            let cerca = 99
            for (let i = 0; i < 12; i++) cerca = Math.min(cerca, Math.abs(A.norm180(dentro[i] - m - d * l)))
            cerca = Math.min(cerca, 6)
            if (cerca > lejos + 0.01) { lejos = cerca; mejor = m + d * l }
        }
        let p = a_(mejor, M.banda / 2)
        G.dibujar(ctx, G.signos[s], p.x, p.y, M.banda * 0.84, 'black')
    }

    // --- Borde rojo ---
    // Un filo negro lo separa de los signos de fuego, que son del mismo color
    ctx.lineJoin = 'miter'; ctx.lineWidth = 3; ctx.strokeStyle = 'black'; ctx.strokeRect(cx - a + 1, cy - b + 1, 2 * a - 2, 2 * b - 2)
    ctx.lineWidth = 2; ctx.strokeStyle = 'red'
    ctx.strokeRect(cx - a - 1, cy - b - 1, 2 * a + 2, 2 * b + 2)
    ctx.lineJoin = 'round'
    let indicador = function (p, r, i) {
        let eje = i % 3 === 0
        ctx.beginPath(); ctx.arc(p.x, p.y, r, 0, Math.PI * 2, false)
        ctx.fillStyle = eje ? 'white' : 'black'; ctx.fill()
        ctx.lineWidth = 2; ctx.strokeStyle = 'white'; ctx.stroke()
        texto('' + (i + 1), p.x, p.y + r * 0.06, r * 1.25, eje ? 'black' : 'white')
    }
    // --- Casas del momento: del borde rojo hacia afuera ---
    for (let i = 0; i < 12; i++) {
        let eje = i % 3 === 0, p = hasta(car.cusp[i], M.ca, M.cb)
        linea(a_(car.cusp[i], -1), p, eje ? 3 : 1.5, eje ? 'white' : '#aaaaaa')
        indicador(p, rc, i)
    }

    // --- Cuerpos: los natales por dentro del borde y los que están en tránsito por fuera ---
    // t: tamaño del glifo. pista: por dónde van. borde: de dónde sale la línea que marca el grado, y largo: cuánto avanza derecho
    let cuerpos = function (c, natal, sel, t, pista, sep, borde, largo) {
        let T = pista[pista.length - 1].s, L = [], sentido = natal ? 1 : -1
        for (let i = 0; i < 20; i++) if (!c[i].falla) L.push({ i: i, g: c[i].g, s: _enPista(pista, 't', _angulo(en(c[i].g))).s })
        _separar(L, sep, T)
        for (let k = 0; k < L.length; k++) {
            let e = L[k], q = _enPista(pista, 's', e.v), es = e.i === sel, col = es ? '#FBE103' : 'white'
            let costado = Math.abs(q.nx) > Math.abs(q.ny)
            e.x = cx + q.x; e.y = cy + q.y
            if (natal) { e.tx = e.x + q.nx * t * 0.98; e.ty = e.y + q.ny * t * 0.9 }
            else if (costado) { e.y -= t * 0.36; e.tx = e.x; e.ty = e.y + t * 0.82 }     // a los costados no entra al lado: va abajo
            else { e.tx = e.x; e.ty = e.y - (q.ny > 0 ? 1 : -1) * t * 0.86 }
            let m0 = a_(e.g, borde), m1 = a_(e.g, borde + largo)
            ctx.beginPath(); ctx.moveTo(m0.x, m0.y); ctx.lineTo(m1.x, m1.y)
            ctx.lineTo(e.x - sentido * q.nx * t * 0.5, e.y - sentido * q.ny * t * 0.5)
            ctx.lineWidth = es ? 4 : natal ? 2 : 1.5; ctx.strokeStyle = col; ctx.stroke()
        }
        // Los fondos negros van todos antes que los glifos, para que ninguno tape a su vecino
        ctx.fillStyle = 'black'
        for (let k = 0; k < L.length; k++) {
            ctx.beginPath(); ctx.arc(L[k].x, L[k].y, t * 0.52, 0, Math.PI * 2, false); ctx.fill()
            ctx.beginPath(); ctx.arc(L[k].tx, L[k].ty, t * 0.42, 0, Math.PI * 2, false); ctx.fill()
        }
        for (let k = 0; k < L.length; k++) {
            let e = L[k], es = e.i === sel
            if (es) { ctx.beginPath(); ctx.arc(e.x, e.y, t * 0.6, 0, Math.PI * 2, false); ctx.fillStyle = '#FBE103'; ctx.fill() }
            G.dibujar(ctx, G.cuerpos[e.i], e.x, e.y, t * (es ? 0.78 : 0.9), es ? 'black' : 'white')
            texto(A.pos(e.g).gr + '°', e.tx, e.ty, t * 0.52, es ? '#FBE103' : c[e.i].r ? '#ff5a5a' : 'white')
            pos.push({ n: natal, i: e.i, x: e.x, y: e.y, r: t * 1.1 })
        }
    }
    let f = M.calle + M.ext / 2
    cuerpos(car.c, false, o.selT, M.ext, _pista(a + f, b + f, M.ext * 0.8), M.ext * 1.62, 0, -M.calle * 0.5)
    if (o.natal) cuerpos(o.natal.c, true, o.selN, gl, _pista(a - M.anillo, b - M.anillo, gl * 2.2), gl * 1.16, M.banda, gl * 0.26)
    if (o.natal) for (let i = 0; i < 12; i++) indicador(hasta(dentro[i], a * 0.285, b * 0.285), M.u * 0.027, i)
    // Atrás del mundo: en pausa es transparente, y las líneas no tienen que verse
    ctx.beginPath(); ctx.arc(cx, cy, M.mundo / 2, 0, Math.PI * 2, false); ctx.fillStyle = 'black'; ctx.fill()
    return pos
}
