.pragma library
// Rectángulo zodiacal: el mapa dibujado sobre un rectángulo en vez de una rueda (Canvas 2D).
// El Ascendente de la carta natal queda en la mitad del lado izquierdo y los signos giran al revés de las agujas,
// como en la rueda. Adentro van los cuerpos de una carta natal y afuera los que están en tránsito.
// Cada grado ocupa el mismo largo del borde: los 12 signos miden igual, y dos
// grados opuestos siempre quedan enfrentados con el centro en el medio.

function norm(g) { g = g % 360; return g < 0 ? g + 360 : g }

// Lleva un punto, por la línea que pasa por el centro, a un rectángulo de mitades a y b
function _llevar(p, a, b) {
    let t = 1 / Math.max(Math.abs(p.x) / a, Math.abs(p.y) / b)
    return { x: p.x * t, y: p.y * t }
}

// Rectángulo de mitades a y b con puntas redondeadas de radio ro, como lista de puntos. Empieza en la mitad del
// lado izquierdo y va hacia abajo:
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
    return { x: p.x + (q.x - p.x) * f, y: p.y + (q.y - p.y) * f, nx: p.nx + (q.nx - p.nx) * f, ny: p.ny + (q.ny - p.ny) * f,
             s: p.s + (q.s - p.s) * f, t: p.t + (q.t - p.t) * f }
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
    return { a: a, b: b, ro: b * 2 * 0.15, u: u,       // ro: puntas redondeadas, el 15% de la altura
             banda: banda, gl: gl, anillo: banda + gl * 0.95, ext: ext, calle: calle, rc: rc, textos: textos,
             ca: w / 2 - rc - 2, cb: h / 2 - textos - rc - 2,     // por dónde van los indicadores: lo más lejos que entra
             mundo: u * 0.112 }
}

// o: {w, h, cielo: {cusp, asc, c: [{g, r}]}, natal: {cusp, asc, c} o null, selT, selN (cuerpos resaltados, o -1),
//     trazo: '' o el color del aspecto que se traza entre los dos, avance: cuánto se ve de esa línea, de 0 a 1, A: Astro.js, G: Glifos.js}
// Devuelve dónde quedó cada cuerpo, para el toque: [{n: es natal, i, x, y, r}]
function dibujar(ctx, o) {
    let A = o.A, G = o.G, car = o.cielo, M = medidas(o.w, o.h), pos = []
    let a = M.a, b = M.b, ro = Math.min(M.ro, M.a), gl = M.gl, cx = o.w / 2, cy = o.h / 2, rc = M.rc
    let ori = (o.natal || car).asc, dentro = (o.natal || car).cusp     // el mapa se orienta por la carta de adentro
    // El borde, y los rectángulos paralelos: "adentro" es cuánto más adentro (o más afuera, si es negativo)
    let paralelos = {}
    let paralelo = function (adentro) {
        let k = adentro.toFixed(2)
        return paralelos[k] || (paralelos[k] = _pista(a - adentro, b - adentro, Math.max(1, ro - adentro)))
    }
    let borde = paralelo(0), P = borde[borde.length - 1].s
    // Punto del borde de una longitud, y donde la línea que va del centro a ese punto corta un paralelo o un rectángulo
    let en = function (g) { return _enPista(borde, 's', norm(g - ori) / 360 * P) }
    let a_ = function (g, adentro) { let p = adentro ? _enPista(paralelo(adentro), 't', _angulo(en(g))) : en(g); return { x: cx + p.x, y: cy + p.y } }
    let hasta = function (g, ma, mb) { let p = _llevar(en(g), ma, mb); return { x: cx + p.x, y: cy + p.y } }
    let contorno = function (adentro) {
        let L = paralelo(adentro)
        ctx.beginPath()
        for (let i = 0; i < L.length; i++) { if (i) ctx.lineTo(cx + L[i].x, cy + L[i].y); else ctx.moveTo(cx + L[i].x, cy + L[i].y) }
        ctx.closePath()
    }
    let linea = function (p, q, ancho, color) { ctx.beginPath(); ctx.moveTo(p.x, p.y); ctx.lineTo(q.x, q.y); ctx.lineWidth = ancho; ctx.strokeStyle = color; ctx.stroke() }
    let texto = function (t, x, y, n, color) { ctx.font = 'bold ' + Math.max(9, Math.round(n)) + 'px sans-serif'; ctx.fillStyle = color; ctx.fillText(t, x, y) }
    ctx.textAlign = 'center'; ctx.textBaseline = 'middle'; ctx.lineJoin = 'round'
    ctx.fillStyle = 'black'; ctx.fillRect(0, 0, o.w, o.h)

    // --- Signos: cada uno pinta su sector entero y después se tapa el interior de negro ---
    for (let s = 0; s < 12; s++) {
        ctx.beginPath(); ctx.moveTo(cx, cy)
        for (let d = 0; d <= 30; d += 0.5) { let p = a_(s * 30 + d, 0); ctx.lineTo(p.x, p.y) }
        ctx.closePath()
        ctx.fillStyle = A.coloresSignos[s % 4]; ctx.fill()
    }
    for (let s = 0; s < 12; s++) linea({ x: cx, y: cy }, a_(s * 30, 0), 3, 'black')
    contorno(M.banda); ctx.fillStyle = 'black'; ctx.fill()
    ctx.lineWidth = 1.5; ctx.strokeStyle = 'white'; ctx.stroke()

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
    contorno(1); ctx.lineWidth = 3; ctx.strokeStyle = 'black'; ctx.stroke()
    contorno(-1); ctx.lineWidth = 2; ctx.strokeStyle = 'red'; ctx.stroke()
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

    // --- Aspecto del que se habla: del grado del cuerpo en tránsito al del natal, cruzando el mapa ---
    let trazo = o.trazo && o.natal && o.selT >= 0 && o.selN >= 0 ? o.trazo : ''
    if (trazo) {
        let p = a_(car.c[o.selT].g, 0), q = a_(o.natal.c[o.selN].g, M.banda), f = Math.max(0, Math.min(1, o.avance))
        let r = { x: p.x + (q.x - p.x) * f, y: p.y + (q.y - p.y) * f }
        ctx.lineCap = 'round'
        linea(p, r, 10, 'black'); linea(p, r, 6, trazo)         // con filo negro, para que se vea sobre los signos
        ctx.lineCap = 'butt'
        // Un punto en cada grado. En las conjunciones están casi juntos, y es lo que más se ve
        let punto = function (z) { ctx.beginPath(); ctx.arc(z.x, z.y, gl * 0.26, 0, Math.PI * 2, false); ctx.fillStyle = trazo; ctx.fill(); ctx.lineWidth = 2; ctx.strokeStyle = 'black'; ctx.stroke() }
        punto(p)
        if (f === 1) punto(q)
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
            ctx.lineWidth = es ? (trazo ? 6 : 4) : natal ? 2 : 1.5; ctx.strokeStyle = es && trazo ? trazo : col; ctx.stroke()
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
    cuerpos(car.c, false, o.selT, M.ext, _pista(a + f, b + f, ro + f), M.ext * 1.62, 0, -M.calle * 0.5)
    if (o.natal) cuerpos(o.natal.c, true, o.selN, gl, _pista(a - M.anillo, b - M.anillo, Math.min(a - M.anillo, Math.max(gl * 2.2, ro - M.anillo))), gl * 1.16, M.banda, gl * 0.26)
    if (o.natal) for (let i = 0; i < 12; i++) { let p = en(dentro[i]); indicador({ x: cx + p.x * 0.285, y: cy + p.y * 0.285 }, M.u * 0.027, i) }
    // Atrás del mundo: en pausa es transparente, y las líneas no tienen que verse
    ctx.beginPath(); ctx.arc(cx, cy, M.mundo / 2, 0, Math.PI * 2, false); ctx.fillStyle = 'black'; ctx.fill()
    return pos
}
