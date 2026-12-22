.pragma library
// The stretch of the day you're in, in minutes from midnight: by day from sunrise to sunset, by night from sunset to sunrise.
// → { dia, avance: 0..1 along it, quedan: minutes left }
function tramo(ya, sale, pone) {
    const dia = ya >= sale && ya < pone
    const dura = Math.max(1, dia ? pone - sale : 1440 - pone + sale)
    const va = ((ya - (dia ? sale : pone)) % 1440 + 1440) % 1440
    return { dia: dia, avance: Math.max(0, Math.min(1, va / dura)), quedan: Math.max(0, Math.round(dura - va)) }
}
