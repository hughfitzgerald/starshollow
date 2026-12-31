"""Writes numbers exactly like vpinball does in the table pack's JSON files.

vpinball prints a float32 value as a double, through nlohmann::json. That library
uses the Grisu2 algorithm, whose digits always read back as the same number but are
not always the ones Python's repr picks: 518.7351684570313, not ...312, and now and
then one digit more than needed. This is a port of it (nlohmann/json, MIT license),
so files written here don't change when vpinball saves them.
"""

import functools
import math
import struct


def _multiply(a, b):
    """Upper 64 bits of the product, rounded."""
    return (a[0] * b[0] + (1 << 63)) >> 64, a[1] + b[1] + 64


@functools.lru_cache(maxsize=None)
def _cached_power(index):
    """10^k as f * 2^e, f using the full 64 bits. Returns (f, e, k)."""
    k = -300 + index * 8
    num, den = (10 ** k, 1) if k >= 0 else (1, 10 ** -k)
    e = num.bit_length() - den.bit_length() - 64
    while True:
        n, d = (num << -e, den) if e < 0 else (num, den << e)
        f = (2 * n + d) // (2 * d)
        if f >= 1 << 64:
            e += 1
        elif f < 1 << 63:
            e -= 1
        else:
            return f, e, k


@functools.lru_cache(maxsize=65536)
def _digits(value):
    """Decimal digits and exponent of a positive double."""
    bits = struct.unpack("<Q", struct.pack("<d", value))[0]
    exponent, fraction = bits >> 52, bits & ((1 << 52) - 1)
    f, e = (fraction, -1074) if exponent == 0 else (fraction | (1 << 52), exponent - 1075)
    plus = 2 * f + 1, e - 1
    minus = (4 * f - 1, e - 2) if fraction == 0 and exponent > 1 else (2 * f - 1, e - 1)
    shift = 64 - plus[0].bit_length()
    plus = plus[0] << shift, plus[1] - shift
    minus = minus[0] << (minus[1] - plus[1]), plus[1]
    shift = 64 - f.bit_length()
    w = f << shift, e - shift

    k = -61 - plus[1]
    k = int(k * 78913 / (1 << 18)) + (1 if k > 0 else 0)
    cached = _cached_power((307 + k) // 8)
    w, minus, plus = _multiply(w, cached), _multiply(minus, cached), _multiply(plus, cached)
    top, exp = plus[0] - 1, -plus[1]
    delta, dist = top - (minus[0] + 1), top - w[0]

    def rounded(digits, rest, ten):
        while rest < dist and delta - rest >= ten and (rest + ten < dist or dist - rest > rest + ten - dist):
            digits -= 1
            rest += ten
        return str(digits)

    decimal_exponent = -cached[2]
    integral, fractional = top >> exp, top & ((1 << exp) - 1)
    digits = 0
    for n in range(len(str(integral)) - 1, -1, -1):
        d, integral = divmod(integral, 10 ** n)
        digits = digits * 10 + d
        rest = (integral << exp) + fractional
        if rest <= delta:
            return rounded(digits, rest, 10 ** n << exp), decimal_exponent + n
    while True:
        fractional *= 10
        digits = digits * 10 + (fractional >> exp)
        fractional &= (1 << exp) - 1
        decimal_exponent -= 1
        delta *= 10
        dist *= 10
        if fractional <= delta:
            return rounded(digits, fractional, 1 << exp), decimal_exponent


def vp_float(value) -> str:
    """A number the way vpinball saves it: rounded to float32, then printed as a double."""
    value = struct.unpack("<f", struct.pack("<f", value))[0]
    if not math.isfinite(value):
        raise ValueError(f"{value} can't be stored in a table pack")
    sign = "-" if math.copysign(1.0, value) < 0 else ""
    if value == 0:
        return f"{sign}0.0"
    digits, exponent = _digits(abs(value))
    k = len(digits)
    n = k + exponent                    # position of the decimal point
    if k <= n <= 15:
        text = digits + "0" * (n - k) + ".0"
    elif 0 < n <= 15:
        text = f"{digits[:n]}.{digits[n:]}"
    elif -4 < n <= 0:
        text = "0." + "0" * -n + digits
    else:
        mantissa = digits if k == 1 else f"{digits[0]}.{digits[1:]}"
        text = f"{mantissa}e{'-' if n < 1 else '+'}{abs(n - 1):02d}"
    return sign + text
