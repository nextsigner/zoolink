.pragma library
// Fechas, horas, GMT y coordenadas: lectura flexible de lo que se escribe y textos.

var meses = ['enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre']
var dias = ['domingo', 'lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado']

function dd(n) { return n < 10 ? '0' + n : '' + n }
// ms UTC de una fecha, también para años menores a 100
function utc(a, m, d, h, min) {
    let f = new Date(0)
    f.setUTCFullYear(a, m - 1, d)
    f.setUTCHours(h || 0, min || 0, 0, 0)
    return f.getTime()
}
function deUtc(ms) {
    let f = new Date(ms)
    return { a: f.getUTCFullYear(), m: f.getUTCMonth() + 1, d: f.getUTCDate(), h: f.getUTCHours(), min: f.getUTCMinutes() }
}
// Momento UT (ms) de unos params {a,m,d,h,min,gmt}
function msUT(p) { return utc(p.a, p.m, p.d, p.h, p.min) - Math.round(Number(p.gmt) * 60) * 60000 }
// Hora local de un momento UT
function local(ms, gmt) { return deUtc(ms + Math.round(gmt * 60) * 60000) }
function valida(a, m, d) {
    if (!(m >= 1 && m <= 12 && d >= 1 && d <= 31)) return false
    let r = deUtc(utc(a, m, d))
    return r.a === a && r.m === m && r.d === d
}

// "20/6/1975", "20.6.1975", "20 6 75", "20061975", "200675", "20 junio 1975" -> {d,m,a} o null
function leerFecha(t) {
    t = ('' + t).trim().toLowerCase()
    if (!t) return null
    let d, m, a
    if (/^\d+$/.test(t)) {
        if (t.length === 8 || t.length === 6) { d = +t.substr(0, 2); m = +t.substr(2, 2); a = t.substr(4) }
        else return null
    } else {
        let p = t.split(/[^0-9a-záéíóúñ]+/).filter(function (x) { return x && x !== 'de' && x !== 'del' })
        if (p.length !== 3) return null
        if (/^\d{4}$/.test(p[0])) p.reverse()
        d = +p[0]
        a = p[2]
        if (/^\d+$/.test(p[1])) m = +p[1]
        else {
            m = 0
            if (p[1] === 'setiembre' || p[1] === 'set') m = 9
            else if (p[1].length >= 3) for (let i = 0; i < 12; i++) if (meses[i].indexOf(p[1]) === 0) m = i + 1
        }
        if (!/^\d+$/.test(a)) return null
    }
    let n = +a
    if (('' + a).length === 2) n += n > (new Date().getFullYear() % 100) ? 1900 : 2000
    else if (('' + a).length === 3) return null
    if (n < 1 || !valida(n, m, d)) return null
    return { d: d, m: m, a: n }
}
// "23:04", "2304", "23", "9.30", "11:04 pm" -> {h,min} o null
function leerHora(t) {
    t = ('' + t).trim().toLowerCase().replace(/\s*h(s|rs|oras)?\.?$/, '')
    let pm = /p\.?\s*m\.?$/.test(t), am = /a\.?\s*m\.?$/.test(t)
    t = t.replace(/\s*[ap]\.?\s*m\.?$/, '')
    let h, m
    if (/^\d{1,2}$/.test(t)) { h = +t; m = 0 }
    else if (/^\d{3,4}$/.test(t)) { h = +t.substr(0, t.length - 2); m = +t.substr(t.length - 2) }
    else {
        let p = /^(\d{1,2})\s*[:.,; h-]\s*(\d{1,2})$/.exec(t)
        if (!p) return null
        h = +p[1]; m = +p[2]
    }
    if (pm && h < 12) h += 12
    if (am && h === 12) h = 0
    return h >= 0 && h <= 23 && m >= 0 && m <= 59 ? { h: h, min: m } : null
}
// "-3", "+5:30", "-3.5" -> horas decimales o null
function leerGmt(t) {
    t = ('' + t).trim().replace(',', '.').replace(/^(gmt|utc)\s*/i, '')
    let p = /^([+-]?)(\d{1,2}):(\d{2})$/.exec(t), n
    if (p) n = (+p[2] + p[3] / 60) * (p[1] === '-' ? -1 : 1)
    else if (/^[+-]?\d{1,2}(\.\d+)?$/.test(t)) n = +t
    else return null
    return Math.abs(n) <= 15.5 ? n : null
}
function gmtTexto(g) {
    g = Number(g)
    let m = Math.round(Math.abs(g) * 60)
    return (g < 0 && m ? '-' : '+') + Math.floor(m / 60) + (m % 60 ? ':' + dd(m % 60) : '')
}
// "-34.60", "34,6 S", "34°36'12\" S" -> grados decimales o null
function leerCoord(t, max) {
    t = ('' + t).trim().toUpperCase().replace(/,/g, '.')
    if (!t) return null
    let p = /^([NSEWO]?)\s*([+-]?)\s*(\d{1,3}(?:\.\d+)?)\s*(?:[°º:\s]\s*(\d{1,2}(?:\.\d+)?))?\s*(?:['’′:\s]\s*(\d{1,2}(?:\.\d+)?))?\s*["”″']*\s*([NSEWO]?)$/.exec(t)
    if (!p) return null
    let n = +p[3] + (p[4] ? p[4] / 60 : 0) + (p[5] ? p[5] / 3600 : 0), l = p[1] || p[6]
    if (p[2] === '-' || l === 'S' || l === 'W' || l === 'O') n = -n
    return Math.abs(n) <= max ? n : null
}

function fechaCorta(p) { return p.d + '/' + p.m + '/' + p.a }
function horaTexto(p) { return dd(+p.h) + ':' + dd(+p.min) }
function diaSemana(a, m, d) { return dias[new Date(utc(a, m, d)).getUTCDay()] }
function fechaLarga(p) { return diaSemana(p.a, p.m, p.d) + ' ' + p.d + ' de ' + meses[p.m - 1] + ' de ' + p.a }
function ahora() {
    let f = new Date()
    return { a: f.getFullYear(), m: f.getMonth() + 1, d: f.getDate(), h: f.getHours(), min: f.getMinutes(), gmt: -f.getTimezoneOffset() / 60 }
}
// Años cumplidos entre dos fechas {a,m,d}
function edad(n, p) {
    let e = p.a - n.a
    if (p.m < n.m || (p.m === n.m && p.d < n.d)) e--
    return e
}
// Suma a unos params, en su hora local: campo 'd','m','a','h','min'
function sumar(p, campo, n) {
    let r = JSON.parse(JSON.stringify(p))
    if (campo === 'a' || campo === 'm') {
        let t = r.a * 12 + (r.m - 1) + (campo === 'a' ? 12 * n : n)
        r.a = Math.floor(t / 12)
        r.m = t - r.a * 12 + 1
        while (!valida(r.a, r.m, r.d) && r.d > 28) r.d--
        return r
    }
    let f = deUtc(utc(r.a, r.m, r.d, r.h, r.min) + n * { d: 86400000, h: 3600000, min: 60000 }[campo])
    r.a = f.a; r.m = f.m; r.d = f.d; r.h = f.h; r.min = f.min
    return r
}

// --- Husos horarios históricos (datos/husos.json, de la base IANA) ---
var _husos = null
function cargarHusos(texto) { _husos = JSON.parse(texto) }
function hayHusos() { return _husos !== null }
// GMT en horas decimales que regía en esa zona en esa fecha y hora local (con horario de verano), o null
function gmtHistorico(zona, a, m, d, h, min) {
    if (!_husos || !zona || _husos.zonas[zona] === undefined) return null
    let p = _husos.t[_husos.zonas[zona]].split(' ')
    let loc = utc(a, m, d, h, min) / 60000, of = parseInt(p[0], 36), t = 0
    for (let i = 1; i < p.length; i++) {
        let q = p[i].split(',')
        t += parseInt(q[0], 36)
        if (loc - of < t) break
        of = parseInt(q[1], 36)
    }
    return of / 60
}

// Países que se reconocen en el nombre del lugar, para no tomar la zona de un país vecino
var _paises = { argentina: 'AR', uruguay: 'UY', chile: 'CL', paraguay: 'PY', bolivia: 'BO', brasil: 'BR', brazil: 'BR', peru: 'PE', ecuador: 'EC', colombia: 'CO', venezuela: 'VE', mexico: 'MX', espana: 'ES', cuba: 'CU', panama: 'PA', 'costa rica': 'CR', guatemala: 'GT', honduras: 'HN', nicaragua: 'NI', 'el salvador': 'SV', 'republica dominicana': 'DO', 'puerto rico': 'PR', 'estados unidos': 'US', canada: 'CA', italia: 'IT', francia: 'FR', alemania: 'DE', portugal: 'PT', suiza: 'CH', 'reino unido': 'GB', inglaterra: 'GB', polonia: 'PL', israel: 'IL', rusia: 'RU', ucrania: 'UA', japon: 'JP', china: 'CN', australia: 'AU' }
// Zona horaria de unas coordenadas: la de la ciudad de referencia más cercana, dentro del país si se lo nombra
function zonaDe(lat, lon, texto) {
    if (!_husos) return ''
    let t = ' ' + norm(texto).replace(/[^a-z]+/g, ' ') + ' ', pais = '', en = -1, mejor = '', d0 = 1e9
    for (let k in _paises) { let i = t.lastIndexOf(' ' + k + ' '); if (i > en) { en = i; pais = _paises[k] } }
    for (let j = 0; j < _husos.lugares.length; j++) {
        let z = _husos.lugares[j]
        if (pais && z[1] !== pais) continue
        let dl = Math.abs(z[3] - lon)
        if (dl > 180) dl = 360 - dl
        dl *= Math.cos(lat * Math.PI / 180)
        let d = (z[2] - lat) * (z[2] - lat) + dl * dl
        if (d < d0) { d0 = d; mejor = z[0] }
    }
    return mejor
}

// --- Textos ---
var _ac = { 'á': 'a', 'é': 'e', 'í': 'i', 'ó': 'o', 'ú': 'u', 'ü': 'u', 'ñ': 'n', 'à': 'a', 'è': 'e', 'ì': 'i', 'ò': 'o', 'ù': 'u', 'ç': 'c', 'â': 'a', 'ê': 'e', 'ô': 'o', 'ã': 'a', 'õ': 'o', 'ä': 'a', 'ë': 'e', 'ï': 'i', 'ö': 'o', 'î': 'i', 'û': 'u' }
// Minúsculas, sin acentos y con _ como espacio: para buscar
function norm(t) { return ('' + t).toLowerCase().replace(/_/g, ' ').replace(/[^\x00-\x7f]/g, function (c) { return _ac[c] || c }) }
// Nombre de archivo a partir del nombre de la carta
function nombreArchivo(n) {
    let r = ('' + n).trim().replace(/[^\x00-\x7f]/g, function (c) { let l = c.toLowerCase(), x = _ac[l]; return x ? (l === c ? x : x.toUpperCase()) : '' })
    r = r.replace(/[\/\\:*?"<>|#%\x00-\x1f]/g, '_').replace(/\s+/g, '_').replace(/^\.+/, '')
    return r || 'Sin_nombre'
}
function cap(t) { return t ? t.charAt(0).toUpperCase() + t.slice(1) : '' }
function esc(t) { return ('' + t).replace(/&/g, '&amp;').replace(/</g, '&lt;') }
