.pragma library
// Datos y cálculos astrológicos puros (sin GUI ni Swiss Ephemeris).

var signos = ['Aries', 'Tauro', 'Géminis', 'Cáncer', 'Leo', 'Virgo', 'Libra', 'Escorpio', 'Sagitario', 'Capricornio', 'Acuario', 'Piscis']
var signosArch = ['aries', 'tauro', 'geminis', 'cancer', 'leo', 'virgo', 'libra', 'escorpio', 'sagitario', 'capricornio', 'acuario', 'piscis']
// Fuego, tierra, aire, agua
var coloresSignos = ['#ff3b30', '#FBE103', '#09F4E2', '#2aa8ff']
var elementos = ['Fuego', 'Tierra', 'Aire', 'Agua']
var modalidades = ['Cardinal', 'Fijo', 'Mutable']

// El orden de los cuerpos es el de siempre en Zool (c0..c19): 10 = Nodo Sur, 11 = Nodo Norte.
var cuerpos = ['Sol', 'Luna', 'Mercurio', 'Venus', 'Marte', 'Júpiter', 'Saturno', 'Urano', 'Neptuno', 'Plutón', 'Nodo Sur', 'Nodo Norte', 'Quirón', 'Selena', 'Lilith', 'Pholus', 'Ceres', 'Pallas', 'Juno', 'Vesta']
var cuerposArch = ['sol', 'luna', 'mercurio', 'venus', 'marte', 'jupiter', 'saturno', 'urano', 'neptuno', 'pluton', 'nodo_sur', 'nodo_norte', 'quiron', 'selena', 'lilith', 'pholus', 'ceres', 'pallas', 'juno', 'vesta']
// Índices de Swiss Ephemeris. Selena (Luna Blanca) es 56; el 57 es Proserpina.
var cuerposSwe = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 11, 11, 15, 56, 12, 16, 17, 18, 19, 20]

// Índices de aspectos de Zool
var aspectos = [
    { n: 'Oposición', g: 180, c: '#ff4040', orbe: 8 },
    { n: 'Cuadratura', g: 90, c: '#ff8833', orbe: 7 },
    { n: 'Trígono', g: 120, c: '#2fd02f', orbe: 8 },
    { n: 'Conjunción', g: 0, c: '#4d9bff', orbe: 8 },
    { n: 'Sextil', g: 60, c: '#90EE90', orbe: 6 },
    { n: 'Semicuadratura', g: 45, c: '#FFC0CB', orbe: 2 },
    { n: 'Quincuncio', g: 150, c: '#EE82EE', orbe: 2 }
]

var sistemasCasas = [['T', 'Topocéntrico'], ['P', 'Placidus'], ['K', 'Koch'], ['O', 'Porphyrius'], ['R', 'Regiomontanus'], ['C', 'Campanus'], ['A', 'Iguales'], ['V', 'Vehlow'], ['X', 'Rotación axial'], ['H', 'Azimuthal'], ['B', 'Alcabitus'], ['M', 'Morinus']]
var claves = [['Naibod 0° 59\' 8.33"', 0.9856481481481388], ['Ptolomeo 1°', 1], ['Subduodenaria 0° 12\' 30"', 0.20833333333333], ['Narónica 0° 36\'', 0.6], ['Duodenaria 2° 30\'', 2.5], ['Navamsa 3° 20\'', 3.3333333333333], ['Septenaria 4° 17\'', 4.2833333333333]]
var tipos = { vn: 'Carta natal', sin: 'Sinastría', trans: 'Tránsitos', rs: 'Revolución solar', dirprim: 'Direcciones primarias', progsec: 'Progresión secundaria' }
var nakshatras = ['Ashwini', 'Bharani', 'Krittika', 'Rohini', 'Mrigashira', 'Ardra', 'Punarvasu', 'Pushya', 'Ashlesha', 'Magha', 'Purva Phalguni', 'Uttara Phalguni', 'Hasta', 'Chitra', 'Swati', 'Vishakha', 'Anuradha', 'Jyeshtha', 'Mula', 'Purva Ashadha', 'Uttara Ashadha', 'Shravana', 'Dhanishta', 'Shatabhisha', 'Purva Bhadrapada', 'Uttara Bhadrapada', 'Revati']

function norm360(g) { g = g % 360; return g < 0 ? g + 360 : g }
// Diferencia con signo, de -180 a 180
function norm180(g) { g = norm360(g); return g > 180 ? g - 360 : g }
function signoDe(g) { return Math.floor(norm360(g) / 30) % 12 }
function dd(n) { return n < 10 ? '0' + n : '' + n }

// Posición desglosada de una longitud. Trunca (no redondea): 29°59'50" sigue siendo 29°.
function pos(g) {
    g = norm360(g)
    let s = Math.floor(g / 30) % 12
    let m = Math.floor((g - s * 30) * 60 + 1e-6)
    return { g: g, s: s, gr: Math.floor(m / 60), mi: m % 60 }
}
function gms(g) { let p = pos(g); return p.gr + '°' + dd(p.mi) + "'" }
function posTexto(g) { return gms(g) + ' ' + signos[pos(g).s] }

// Casa (1 a 12) de una longitud según las 12 cúspides
function casaDe(g, cusp) {
    g = norm360(g)
    for (let i = 0; i < 12; i++) {
        let ancho = norm360(cusp[(i + 1) % 12] - cusp[i])
        if (norm360(g - cusp[i]) < ancho) return i + 1
    }
    return 1
}

// Aspecto entre dos longitudes: {a: índice, o: orbe en grados} o null.
// activos: array de 7 booleanos. orbeMax > 0 reemplaza los orbes normales (tránsitos, etc.)
function aspecto(g1, g2, activos, orbeMax) {
    let d = Math.abs(norm180(g1 - g2)), r = null
    for (let i = 0; i < aspectos.length; i++) {
        if (activos && !activos[i]) continue
        let orbe = orbeMax > 0 ? Math.min(orbeMax, aspectos[i].orbe) : aspectos[i].orbe
        let o = Math.abs(d - aspectos[i].g)
        // La sesquicuadratura (135°) se cuenta con la semicuadratura, como siempre en Zool
        if (i === 5) o = Math.min(o, Math.abs(d - 135))
        if (o < orbe && (!r || o < r.o)) r = { a: i, o: o }
    }
    return r
}
// Aspectos de una carta consigo misma (b null) o entre dos cartas.
// visibles: array de 20 booleanos (cuerpos que se muestran)
function listaAspectos(a, b, activos, visibles, orbeMax) {
    let L = []
    for (let i = 0; i < 20; i++) {
        if (visibles && !visibles[i]) continue
        for (let k = b ? 0 : i + 1; k < 20; k++) {
            if (visibles && !visibles[k]) continue
            if (!b && i === 10 && k === 11) continue
            let r = aspecto(a[i].g, (b || a)[k].g, activos, orbeMax)
            if (r) L.push({ i: i, k: k, a: r.a, o: r.o, g1: a[i].g, g2: (b || a)[k].g })
        }
    }
    return L
}

// Balance de elementos y modalidades: los 10 planetas y el Ascendente
function balance(carta) {
    let e = [0, 0, 0, 0], m = [0, 0, 0]
    let L = []
    for (let i = 0; i < 10; i++) L.push(carta.c[i].g)
    L.push(carta.asc)
    for (let k = 0; k < L.length; k++) { let s = signoDe(L[k]); e[s % 4]++; m[s % 3]++ }
    return { e: e, m: m, total: L.length }
}

// Copia de la carta girada "arco" grados (direcciones primarias, dracónica)
function rotar(carta, arco) {
    let r = { p: carta.p, hsys: carta.hsys, asc: norm360(carta.asc + arco), mc: norm360(carta.mc + arco), vertex: norm360(carta.vertex + arco), cusp: [], c: [] }
    for (let i = 0; i < 12; i++) r.cusp.push(norm360(carta.cusp[i] + arco))
    for (let k = 0; k < carta.c.length; k++) r.c.push({ g: norm360(carta.c[k].g + arco), r: carta.c[k].r, h: carta.c[k].h })
    return r
}
function draconica(carta) { return rotar(carta, -carta.c[11].g) }

// Mansión lunar védica: posición sideral con la ayanamsa de Lahiri (aproximada)
function nakshatra(gLuna, anio) {
    return Math.floor(norm360(gLuna - (23.853 + (anio - 2000) * 0.01397)) / (360 / 27)) % 27
}

// Dignidades esenciales clásicas, más los regentes modernos. [domicilio, exaltación, exilio, caída]
var _dig = [[[4], [0]], [[3], [1]], [[2, 5], [5]], [[1, 6], [11]], [[0, 7], [9]], [[8, 11], [3]], [[9, 10], [6]], [[10], []], [[11], []], [[7], []]]
function dignidad(i, s) {
    if (i > 9) return ''
    let d = _dig[i], op = (s + 6) % 12
    if (d[0].indexOf(s) >= 0) return 'domicilio'
    if (d[1].indexOf(s) >= 0) return 'exaltación'
    if (d[0].indexOf(op) >= 0) return 'exilio'
    if (d[1].indexOf(op) >= 0) return 'caída'
    return ''
}
