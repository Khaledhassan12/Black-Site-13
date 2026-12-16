class_name Tonal
extends RefCounted
## Perceptual colour maths for the colour engine: OKLab (Björn Ottosson's
## space) for even steps in lightness, and WCAG 2.1 contrast for the floors a
## theme has to clear (tests/unit/test_theme_contrast.gd).
##
## A tone is OKLab lightness 0..1, the same idea as a Material 3 tonal
## palette: hue and chroma stay put, only the lightness moves, and a colour
## that would leave the sRGB gamut gives up chroma instead of shifting hue.

## sRGB 0..1 channel to linear.
static func _linear(c: float) -> float:
	return c / 12.92 if c <= 0.04045 else pow((c + 0.055) / 1.055, 2.4)


## Linear 0..1 channel back to sRGB.
static func _gamma(c: float) -> float:
	return c * 12.92 if c <= 0.0031308 else 1.055 * pow(c, 1.0 / 2.4) - 0.055


## Cube root that keeps the sign: `pow` only takes a positive base.
static func _cbrt(x: float) -> float:
	return -pow(-x, 1.0 / 3.0) if x < 0.0 else pow(x, 1.0 / 3.0)


## `color` in OKLab: x lightness (0 black, 1 white), y and z the a/b axes.
static func to_oklab(color: Color) -> Vector3:
	var r := _linear(color.r)
	var g := _linear(color.g)
	var b := _linear(color.b)
	var l := _cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b)
	var m := _cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b)
	var s := _cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)
	return Vector3(
			0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
			1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
			0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s)


## Linear sRGB for `lab`, unclipped: the gamut test reads it directly.
static func _linear_rgb(lab: Vector3) -> Vector3:
	var l_ := lab.x + 0.3963377774 * lab.y + 0.2158037573 * lab.z
	var m_ := lab.x - 0.1055613458 * lab.y - 0.0638541728 * lab.z
	var s_ := lab.x - 0.0894841775 * lab.y - 1.2914855480 * lab.z
	var l := l_ * l_ * l_
	var m := m_ * m_ * m_
	var s := s_ * s_ * s_
	return Vector3(4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
			-1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
			-0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s)


static func _in_gamut(lab: Vector3) -> bool:
	var rgb := _linear_rgb(lab)
	return rgb.x >= -0.0005 and rgb.x <= 1.0005 and rgb.y >= -0.0005 and rgb.y <= 1.0005 \
			and rgb.z >= -0.0005 and rgb.z <= 1.0005


## OKLab back to sRGB. Channels are clipped, so `tone` is the one to use when
## the result has to stay inside the gamut with its hue intact.
static func from_oklab(lab: Vector3, alpha := 1.0) -> Color:
	var rgb := _linear_rgb(lab)
	return Color(clampf(_gamma(rgb.x), 0.0, 1.0), clampf(_gamma(rgb.y), 0.0, 1.0),
			clampf(_gamma(rgb.z), 0.0, 1.0), alpha)


## `lab` brought inside sRGB by shrinking chroma, the hue kept.
static func _fit(lab: Vector3, alpha := 1.0) -> Color:
	if _in_gamut(lab):
		return from_oklab(lab, alpha)
	var lo := 0.0
	var hi := 1.0
	for _i in 12:
		var mid := (lo + hi) * 0.5
		if _in_gamut(Vector3(lab.x, lab.y * mid, lab.z * mid)):
			lo = mid
		else:
			hi = mid
	return from_oklab(Vector3(lab.x, lab.y * lo, lab.z * lo), alpha)


## `seed` at lightness `lightness`, hue and chroma kept.
static func tone(seed: Color, lightness: float, alpha := 1.0) -> Color:
	var lab := to_oklab(seed)
	lab.x = clampf(lightness, 0.0, 1.0)
	return _fit(lab, alpha)


## A colour straight from lightness, chroma and hue in degrees (OKLCh).
static func oklch(lightness: float, chroma: float, hue_degrees: float, alpha := 1.0) -> Color:
	var h := deg_to_rad(hue_degrees)
	return _fit(Vector3(clampf(lightness, 0.0, 1.0), chroma * cos(h), chroma * sin(h)), alpha)


## Lightness of `color` in OKLab (0 black, 1 white).
static func lightness(color: Color) -> float:
	return to_oklab(color).x


## Hue of `color` in OKLab, degrees.
static func hue(color: Color) -> float:
	var lab := to_oklab(color)
	return fposmod(rad_to_deg(atan2(lab.z, lab.y)), 360.0)


## Chroma of `color`: how far it is from grey.
static func chroma(color: Color) -> float:
	var lab := to_oklab(color)
	return Vector2(lab.y, lab.z).length()


## `a` and `b` mixed at `t` (0 = a, 1 = b) through OKLab, so a colour mixed
## towards white keeps the hue the eye expects it to.
static func blend(a: Color, b: Color, t: float) -> Color:
	return _fit(to_oklab(a).lerp(to_oklab(b), clampf(t, 0.0, 1.0)), lerpf(a.a, b.a, t))


## How far apart two colours look (OKLab distance; ~0.02 is a just-noticeable
## difference, 0.06 is clearly a different colour).
static func distance(a: Color, b: Color) -> float:
	return (to_oklab(a) - to_oklab(b)).length()


## WCAG 2.1 relative luminance (alpha ignored: composite first with `over`).
static func luminance(color: Color) -> float:
	return 0.2126 * _linear(color.r) + 0.7152 * _linear(color.g) + 0.0722 * _linear(color.b)


## `fg` composited over `bg` (both may carry alpha).
static func over(fg: Color, bg: Color) -> Color:
	var a := fg.a + bg.a * (1.0 - fg.a)
	if a <= 0.0:
		return Color(0.0, 0.0, 0.0, 0.0)
	var rgb := Vector3(fg.r, fg.g, fg.b) * fg.a + Vector3(bg.r, bg.g, bg.b) * bg.a * (1.0 - fg.a)
	return Color(rgb.x / a, rgb.y / a, rgb.z / a, a)


## WCAG 2.1 contrast ratio of `fg` over `bg`: 1.0 (none) to 21.0 (black on
## white). `bg` should be opaque (Palette.flattened).
static func contrast(fg: Color, bg: Color) -> float:
	var a := luminance(over(fg, bg))
	var b := luminance(bg)
	return (maxf(a, b) + 0.05) / (minf(a, b) + 0.05)
