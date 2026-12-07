# Writes the checkpoint flag's raise sound into SourceArt/Sounds (mono 16-bit 44.1 kHz), synthesized here (the user,
# 2026-12-07: "旗が立った時の音", two kinds to compare, both a light "ぷぴー"): a short low note, then a longer one a
# fifth up. Two instruments, same notes:
#   S_FlagRaise_Trumpet.wav    1: a small brass horn - harmonics that brighten as the note swells, a little lip scoop
#                              into each note, a breathy start, vibrato coming in on the long "ぴー" (G4 -> D5, ~0.75 s)
#   S_FlagRaise_Xylophone.wav  2: a struck wooden bar (modes 1 : 3.9 : 9.5 with a mallet click, a resonator body) - one
#                              hit for "ぷ", a soft roll for the held "ぴー" (G5 -> D6, ~0.8 s)
# Kept a plain rising fifth, no tune borrowed from anywhere. Run: powershell -File make_flag_sounds.ps1
$ErrorActionPreference = 'Stop'
$outDir = Join-Path (Split-Path -Parent $PSScriptRoot) 'SourceArt\Sounds'
New-Item -ItemType Directory -Force $outDir | Out-Null

Add-Type -TypeDefinition @'
using System;
using System.IO;

public static class FlagSounds {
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

    // ---------- 1: brass ----------
    // One horn note: amplitude envelope a(t); the harmonics' rolloff follows a(t) (soft = dull, loud = bright), the
    // pitch scoops up from a little below, and vibrato fades in after vibAt seconds.
    static void Horn(double[] s, double at, double len, double f, double gain, double vibAt, Random rnd) {
        int start = (int)(at * Rate), n = (int)((len + 0.08) * Rate);
        double phase = 0.0, breathLp = 0.0;
        for (int i = 0; i < n && start + i < s.Length; i++) {
            double t = i / (double)Rate;
            double attack = Math.Min(1.0, t / 0.025);
            double release = t < len ? 1.0 : Math.Exp(-(t - len) / 0.025);
            double swell = 0.85 + 0.15 * Math.Min(1.0, t / Math.Max(0.05, len * 0.6));
            double a = attack * release * swell;
            double scoop = 1.0 - 0.045 * Math.Exp(-t / 0.018);                         // lips settling onto the note
            double vib = t > vibAt ? 0.006 * Math.Min(1.0, (t - vibAt) / 0.12) * Math.Sin(2.0 * Math.PI * 5.5 * (t - vibAt)) : 0.0;
            phase += 2.0 * Math.PI * f * scoop * (1.0 + vib) / Rate;
            double v = 0.0, tilt = 1.6 - 0.9 * a;                                       // brighter as it swells
            for (int k = 1; k <= 12; k++) v += Math.Pow(k, -tilt) * Math.Sin(k * phase);
            breathLp += 0.3 * ((rnd.NextDouble() * 2.0 - 1.0) - breathLp);
            double breath = 0.12 * breathLp * Math.Exp(-t / 0.03);                      // the "p" of the start
            s[start + i] += gain * (a * v + breath);
        }
    }

    public static void Trumpet(string path) {
        var s = new double[(int)(0.85 * Rate)];
        var rnd = new Random(7);
        Horn(s, 0.00, 0.10, 392.00, 0.75, 9.0, rnd);      // ぷ  G4, short
        Horn(s, 0.13, 0.52, 587.33, 1.00, 0.18, rnd);     // ぴー D5, held, vibrato from 0.18 s
        // a touch of room so it isn't bone dry
        Echo(s, 0.045, 0.18); Echo(s, 0.071, 0.10);
        Fade(s, 0.06);
        Write(path, s, 0.8);
    }

    // ---------- 2: xylophone ----------
    // One mallet hit on a tuned wooden bar: modes 1, 3.93, 9.5 (a xylophone bar's tuning) decaying fast, the higher
    // ones faster, a short knock of noise, and a low hollow body from the resonator tube.
    static void Bar(double[] s, double at, double f, double gain, Random rnd) {
        int start = (int)(at * Rate);
        double[] ratio = { 1.0, 3.93, 9.5 };
        double[] amp = { 1.0, 0.32, 0.10 };
        double[] decay = { 0.34, 0.09, 0.03 };
        double knockLp = 0.0;
        for (int i = start; i < s.Length; i++) {
            double t = (i - start) / (double)Rate, v = 0.0;
            if (t > 1.2) break;
            for (int k = 0; k < 3; k++) v += amp[k] * Math.Sin(2.0 * Math.PI * f * ratio[k] * t) * Math.Exp(-t / decay[k]);
            v += 0.25 * Math.Sin(2.0 * Math.PI * f * t) * Math.Exp(-t / 0.6) * Math.Min(1.0, t / 0.01);   // resonator
            knockLp += 0.5 * ((rnd.NextDouble() * 2.0 - 1.0) - knockLp);
            double knock = t < 0.006 ? knockLp * (1.0 - t / 0.006) * 0.5 : 0.0;
            s[i] += gain * (Math.Min(1.0, t / 0.0006) * v + knock);
        }
    }

    public static void Xylophone(string path) {
        var s = new double[(int)(0.95 * Rate)];
        var rnd = new Random(11);
        Bar(s, 0.000, 783.99, 0.80, rnd);                 // ぷ  G5, one hit
        // ぴー D6: a soft roll - hits every 48 ms, the first strong, then even and slowly dying away
        double at = 0.14; int hits = 9;
        for (int h = 0; h < hits; h++) {
            double g = h == 0 ? 1.0 : 0.55 * (1.0 - 0.07 * h);
            Bar(s, at + h * 0.048 + (rnd.NextDouble() - 0.5) * 0.004, 1174.66, g, rnd);
        }
        Echo(s, 0.04, 0.15);
        Fade(s, 0.12);
        Write(path, s, 0.8);
    }

    static void Echo(double[] s, double delay, double gain) {
        int d = (int)(delay * Rate);
        for (int i = s.Length - 1; i >= d; i--) s[i] += gain * s[i - d];
    }

    static void Fade(double[] s, double seconds) {
        int fade = (int)(seconds * Rate);
        for (int i = 0; i < fade; i++) s[s.Length - 1 - i] *= (double)i / fade;
    }
}
'@
[FlagSounds]::Trumpet((Join-Path $outDir 'S_FlagRaise_Trumpet.wav'))
[FlagSounds]::Xylophone((Join-Path $outDir 'S_FlagRaise_Xylophone.wav'))
Get-Item (Join-Path $outDir 'S_FlagRaise_*.wav') | Select-Object Name, Length
