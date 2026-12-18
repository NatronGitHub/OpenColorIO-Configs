"""Write the 1D LUTs (log to linear, curve only) of ARRI LogC4 and Blackmagic Film Generation 5 in the
format of nuke-default's other camera LUTs: spi1d, 4101 entries over [-0.125, 1.125].

The curves are OpenColorIO's LogCameraTransform with the parameters of OpenColorIO 2.6.0:
- ARRI LogC4: src/OpenColorIO/transforms/builtins/ArriCameras.cpp:53-64 (from ARRI's "LogC4 Logarithmic
  Color Space Specification");
- Blackmagic Film Generation 5: the "BMDFilm WideGamut Gen5" colour space of
  src/OpenColorIO/builtinconfigs/configs/studio-config-v5.0.0_aces-v2.1_ocio-v2.6.ocio:689 (from
  Blackmagic Design's "Blackmagic Generation 5 Color Science" white paper).

ARRI LogC4 follows the specification below code value 0 too (a straight line, as OCIO does).

usage: python3 tools/gen_camera_luts.py nuke-default/luts"""
import math
import os
import sys


def log_camera_to_linear(base, log_slope, log_offset, lin_slope, lin_offset, lin_break):
    """The inverse (log to linear) of OCIO's LogCameraTransform, with the linear segment that OCIO
    derives for continuity of value and slope at lin_break (no linearSlope given)."""
    log_break = log_slope * math.log(lin_slope * lin_break + lin_offset, base) + log_offset
    linear_slope = log_slope * lin_slope / ((lin_slope * lin_break + lin_offset) * math.log(base))
    linear_offset = log_break - linear_slope * lin_break

    def f(y):
        if y >= log_break:
            return (base ** ((y - log_offset) / log_slope) - lin_offset) / lin_slope
        return (y - linear_offset) / linear_slope
    return f


CURVES = {
    "arrilogc4.spi1d": log_camera_to_linear(2.0, 0.0647954196341293, -0.295908392682586,
                                            2231.82630906769, 64.0, -0.0180569961199113),
    "blackmagicfilmgen5.spi1d": log_camera_to_linear(math.e, 0.0869287606549122, 0.530013339229194,
                                                     1.0, 0.00549407243225781, 0.005),
}


def write(path, f, lo=-0.125, hi=1.125, n=4101):
    with open(path, "w") as out:
        out.write("Version 1\nFrom %s %s\nLength %d\nComponents 1\n{\n" % (lo, hi, n))
        for i in range(n):
            out.write("        %r\n" % f(lo + (hi - lo) * i / (n - 1)))
        out.write("}\n")


def main(outdir):
    for name, f in CURVES.items():
        write(os.path.join(outdir, name), f)


if __name__ == "__main__":
    main(sys.argv[1])
