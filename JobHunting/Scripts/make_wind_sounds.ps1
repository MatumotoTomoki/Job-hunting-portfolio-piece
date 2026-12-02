# Writes the wind zone's sound into SourceArt/Sounds (mono 16-bit 44.1 kHz), synthesized here (the user, 2026-12-02:
# the sky's wind gimmick, BP_WindZone, had no sound). Our own sound, not after any game's.
#   S_WindGust.wav  an 8 s seamless loop: a rushing wind (noise through a band that opens and closes with slow swells),
#                   a faint whistle riding the strongest swells, and a soft low body. The swells repeat every 8 s
#                   exactly, and the last second is crossfaded into the first, so the loop has no seam.
# setup_wind_sounds.py imports it (looping). BP_WindZone fades it in when a gust starts and out when it rests.
# Run: powershell -File make_wind_sounds.ps1
$ErrorActionPreference = 'Stop'
$outDir = Join-Path (Split-Path -Parent $PSScriptRoot) 'SourceArt\Sounds'
New-Item -ItemType Directory -Force $outDir | Out-Null

Add-Type -TypeDefinition @'
using System;
using System.IO;

public static class WindSounds {
    const int Rate = 44100;

    static void Write(string path, double[] s, double peakTo) {
        double peak = 1e-9;
        foreach (double v in s) peak = Math.Max(peak, Math.Abs(v));
        double scale = peakTo * 32767.0 / peak;
        using (var w = new BinaryWriter(File.Create(path))) {
            int bytes = s.Length * 2;
            w.Write(System.Text.Encoding.ASCII.GetBytes("RIFF")); w.Write(36 + bytes); w.Write(System.Text.Encoding.ASCII.GetBytes("WAVE"));
            w.Write(System.Text.Encoding.ASCII.GetBytes("fmt ")); w.Write(16); w.Write((short)1); w.Write((short)1);
            w.Write(Rate); w.Write(Rate * 2); w.Write((short)2); w.Write((short)16);
            w.Write(System.Text.Encoding.ASCII.GetBytes("data")); w.Write(bytes);
            foreach (double v in s) w.Write((short)Math.Round(Math.Max(-32767.0, Math.Min(32767.0, v * scale))));
        }
    }

    // A state-variable filter; Step returns the band-pass output, Low holds the low-pass one.
    class Svf {
        public double Low, Band;
        public double Step(double x, double fc, double q) {
            double f = 2.0 * Math.Sin(Math.PI * Math.Min(fc, Rate / 6.0) / Rate);
            Low += f * Band;
            double high = x - Low - q * Band;
            Band += f * high;
            return Band;
        }
    }

    public static void Gust(string path) {
        const double Loop = 8.0, Overlap = 1.0;
        int n = (int)(Loop * Rate), extra = (int)(Overlap * Rate);
        var raw = new double[n + 2 * extra];   // a settling second, the loop, and the second after it
        var rnd = new Random(2412);
        var rush = new Svf(); var rush2 = new Svf(); var whistle = new Svf(); var body = new Svf();
        for (int i = 0; i < raw.Length; i++) {
            double t = i / (double)Rate, p = 2.0 * Math.PI * t / Loop;
            // Swells, periodic in Loop: one slow breath, a quicker one on top, a little flutter.
            double swell = 0.5 + 0.32 * Math.Sin(p - 1.2) + 0.18 * Math.Sin(3.0 * p + 0.7) + 0.06 * Math.Sin(11.0 * p);
            swell = Math.Max(0.0, Math.Min(1.0, swell));
            double w = rnd.NextDouble() * 2.0 - 1.0;
            double fc = 320.0 + 520.0 * swell;
            double r = rush2.Step(rush.Step(w, fc, 1.1), fc * 1.3, 1.3);
            double wh = whistle.Step(w, 880.0 * (1.0 + 0.12 * swell) + 25.0 * Math.Sin(5.0 * p), 0.06);
            body.Step(w, 90.0, 1.4);
            raw[i] = (0.55 + 0.45 * swell) * r
                   + 0.16 * swell * swell * swell * wh
                   + 0.5 * (0.6 + 0.4 * swell) * body.Low;
        }
        // The loop is raw[extra .. extra + n) (the filters have settled by then). What follows its last sample is
        // raw[extra + n ..], at the same swell phase as the loop's start, so the start fades from that into itself.
        var s = new double[n];
        for (int i = 0; i < n; i++) s[i] = raw[extra + i];
        for (int i = 0; i < extra; i++) {
            double a = i / (double)extra;
            s[i] = Math.Sqrt(a) * s[i] + Math.Sqrt(1.0 - a) * raw[extra + n + i];
        }
        Write(path, s, 0.6);
    }
}
'@
[WindSounds]::Gust((Join-Path $outDir 'S_WindGust.wav'))
Get-Item (Join-Path $outDir 'S_WindGust.wav') | Select-Object Name, Length
