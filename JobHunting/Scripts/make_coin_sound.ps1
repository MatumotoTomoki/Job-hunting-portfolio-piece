# Writes the star coin's pick-up sound into SourceArt/Sounds (mono 16-bit 44.1 kHz), synthesized here (the user,
# 2026-11-26: the coin had no sound).
#   S_CoinGet.wav  "charin...": a metallic coin clink - two quick hits of a small metal disc (inharmonic partials, as
#                  a struck coin rings), then a soft high shimmer that fades (~0.8 s).
# NOT a two-note square-wave chime: the first try (B5 -> E6 squares) was a famous platformer's coin sound, which the
# user rejected at once (2026-11-26). Keep it a struck-metal sound, no melodic interval motif.
# Also kept apart from the light shard's S_ShardGet (glass ping + a C-E-G-C bell arpeggio).
# setup_coin_sound.py imports it. Run: powershell -File make_coin_sound.ps1
$ErrorActionPreference = 'Stop'
$outDir = Join-Path (Split-Path -Parent $PSScriptRoot) 'SourceArt\Sounds'
New-Item -ItemType Directory -Force $outDir | Out-Null

Add-Type -TypeDefinition @'
using System;
using System.IO;

public static class CoinSounds2 {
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

    // A struck small metal disc: inharmonic modes (ratios of a free plate), each with its own decay, plus a click.
    static void Clink(double[] s, double at, double f, double gain, Random rnd) {
        int start = (int)(at * Rate);
        double[] ratios = { 1.0, 1.59, 2.14, 2.65, 3.42, 4.11 };
        double[] amps = { 1.0, 0.7, 0.55, 0.4, 0.3, 0.2 };
        double[] decay = { 0.32, 0.22, 0.16, 0.12, 0.08, 0.06 };
        for (int i = start; i < s.Length; i++) {
            double t = (i - start) / (double)Rate, v = 0.0;
            for (int k = 0; k < ratios.Length; k++) {
                double wob = 1.0 + 0.002 * Math.Sin(2.0 * Math.PI * 6.0 * t + k);       // a slight beating, like real metal
                v += amps[k] * Math.Sin(2.0 * Math.PI * f * ratios[k] * wob * t + k * 0.7) * Math.Exp(-t / decay[k]);
            }
            double click = t < 0.004 ? (rnd.NextDouble() * 2.0 - 1.0) * (1.0 - t / 0.004) * 0.6 : 0.0;
            s[i] += gain * (Math.Min(1.0, t / 0.0008) * v + click);
        }
    }

    public static void Get(string path) {
        var s = new double[(int)(0.85 * Rate)];
        var rnd = new Random(31);
        Clink(s, 0.000, 2210.0, 0.55, rnd);     // the first touch
        Clink(s, 0.055, 2380.0, 0.40, rnd);     // a second, lighter bounce
        // The shimmer: band-passed noise, soft, swelling a little and fading.
        double lpA = 0.0, lpB = 0.0;
        for (int i = 0; i < s.Length; i++) {
            double t = i / (double)Rate, w = rnd.NextDouble() * 2.0 - 1.0;
            lpA += 0.55 * (w - lpA);
            lpB += 0.2 * (lpA - lpB);
            double env = Math.Min(1.0, t / 0.06) * Math.Exp(-Math.Max(0.0, t - 0.06) / 0.25);
            s[i] += 0.10 * (lpA - lpB) * env;
        }
        // A few tiny random glints in the tail (no tune).
        for (int c = 0; c < 5; c++) {
            double at = 0.12 + 0.45 * rnd.NextDouble(), f = 4200.0 + 2600.0 * rnd.NextDouble();
            int start = (int)(at * Rate);
            for (int i = start; i < s.Length; i++) {
                double t = (i - start) / (double)Rate;
                s[i] += 0.035 * Math.Sin(2.0 * Math.PI * f * t) * Math.Exp(-t / 0.05);
            }
        }
        int fade = (int)(0.1 * Rate);
        for (int i = 0; i < fade; i++) s[s.Length - 1 - i] *= (double)i / fade;
        Write(path, s, 0.75);
    }
}
'@
[CoinSounds2]::Get((Join-Path $outDir 'S_CoinGet.wav'))
Get-Item (Join-Path $outDir 'S_CoinGet.wav') | Select-Object Name, Length
