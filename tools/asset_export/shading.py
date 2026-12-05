"""Palette roles and hue-shifted ramps. Every colour comes from the master palette.

Master palette indexes are family * 8 + step. Families run round the hue wheel:
0 red, 1 gold, 2 olive, 3 green, 4 teal, 5 blue, 6 violet, 7 magenta. Step 0 is
the darkest and step 7 the palest. Light comes from the top left. A light leans
toward gold (one family along the wheel) and a shadow leans toward blue or
violet, so shadows are not darker copies of their own hue. See MODULE.md.
"""
from collections import namedtuple

Ramp = namedtuple("Ramp", "highlight light mid shade dark")

# Family 5 step 0: a dark, cool navy. Used for every outline. Never black.
OUTLINE = 40
# Appended to master.json (indexes 64 to 70): skin and neutrals.
SKIN = Ramp(highlight=64, light=64, mid=65, shade=66, dark=66)
WHITE, GREY_LIGHT, GREY_MID, GREY_DARK = 67, 68, 69, 70
# Family 1 (gold, brown and ochre) for wood: 8 dark, 10 mid, 11 light.
WOOD = Ramp(highlight=11, light=11, mid=10, shade=9, dark=8)
# Family 4 and 5 for glass and screens: pale cyan at the top left, blue shadow.
GLASS = Ramp(highlight=39, light=39, mid=37, shade=45, dark=43)

# Shadow family for each hue family: cool (blue or violet), never the same hue.
COOL = (6, 2, 3, 4, 5, 6, 6, 6)
# Light family for each hue family: one step toward gold along the wheel.
WARM = (0, 1, 1, 2, 3, 4, 5, 6)


def ramp(family):
    """Return a five-step ramp for a hue family (0 to 7). Mid is saturated, light leans gold."""
    family %= 8
    return Ramp(
        highlight=family * 8 + 6,
        light=WARM[family] * 8 + 5,
        mid=family * 8 + 3,
        shade=COOL[family] * 8 + 2,
        dark=COOL[family] * 8 + 1,
    )


def ramp_for(palette_index):
    """Ramp for the hue of a master palette index (a variation's palette value)."""
    return ramp(palette_index // 8)


def neutral(light, mid, dark):
    """A ramp of three neutral indexes, used where a hue would look wrong."""
    return Ramp(highlight=light, light=light, mid=mid, shade=dark, dark=dark)
