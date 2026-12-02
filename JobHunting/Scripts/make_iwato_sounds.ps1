# Writes the Iwato's chain-break sound into SourceArt/Sounds (mono 16-bit 44.1 kHz), synthesized here (the user,
# 2026-12-02). The chains are light, not iron: they flare and crumble away in about 1 s (M_IwatoChain), then the door
# sinks (its own BP_Mechanism rumble). Our own sound, not after any game's.
#   S_IwatoChainBreak.wav  ~2.6 s: a short rising hum as the light gathers, a sharp glassy crack (the seal breaks),
#                          a scatter of small glass and metal-link tinkles thinning out over the second the chains
#                          crumble, a soft low thump under the crack for weight, and an airy shimmer fading away.
# setup_iwato_sounds.py imports it. Run: powershell -File make_iwato_sounds.ps1
$ErrorActionPreference = 'Stop'
$outDir = Join-Path (Split-Path -Parent $PSScriptRoot) 'SourceArt\Sounds'
New-Item -ItemType Directory -Force $outDir | Out-Null

Add-Type -TypeDefinition @'
using System;
using System.IO;

public static class IwatoSounds {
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

    // A struck piece: inharmonic partials (glass or a metal link), each ringing a little shorter than the last.
    static void Strike(double[] s, double at, double f, double gain, double ring, double[] ratios) {
        int start = (int)(at * Rate);
        int end = Math.Min(s.Length, start + (int)(ring * 6.0 * Rate));
        for (int i = start; i < end; i++) {
            double t = (i - start) / (double)Rate, v = 0.0;
            for (int k = 0; k < ratios.Length; k++)
                v += Math.Sin(2.0 * Math.PI * f * ratios[k] * t + k) * Math.Exp(-t / (ring / (1.0 + 0.8 * k))) / (1.0 + 0.6 * k);
            s[i] += gain * Math.Min(1.0, t / 0.0008) * v;
        }
    }

    public static void ChainBreak(string path) {
        var s = new double[(int)(2.6 * Rate)];
        var rnd = new Random(711);
        double[] glass = { 1.0, 2.32, 4.25, 6.63 };
        double[] link = { 1.0, 2.76, 5.40, 8.93 };
        const double crack = 0.16;
        // 1. The gathering: a hum rising 330 -> 990 Hz with a faint fifth, swelling into the crack.
        double ph1 = 0.0, ph2 = 0.0;
        for (int i = 0; i < (int)(crack * Rate) + 400; i++) {
            double t = i / (double)Rate, u = Math.Min(1.0, t / crack);
            double f = 330.0 * Math.Pow(3.0, u);
            ph1 += 2.0 * Math.PI * f / Rate;
            ph2 += 2.0 * Math.PI * f * 1.5 / Rate;
            double env = u * u * (t > crack ? Math.Exp(-(t - crack) / 0.004) : 1.0);
            s[i] += 0.22 * env * (Math.Sin(ph1) + 0.35 * Math.Sin(ph2));
        }
        // 2. The crack: a hard burst of bright noise and a cluster of high glass strikes.
        double hp = 0.0, prev = 0.0;
        int c0 = (int)(crack * Rate);
        for (int i = c0; i < c0 + (int)(0.12 * Rate); i++) {
            double t = (i - c0) / (double)Rate, w = rnd.NextDouble() * 2.0 - 1.0;
            hp = 0.85 * (hp + w - prev); prev = w;
            s[i] += 0.9 * hp * Math.Exp(-t / 0.018);
        }
        foreach (double f in new double[] { 2350.0, 3120.0, 4480.0, 5900.0 }) Strike(s, crack, f, 0.28, 0.22, glass);
        // 3. The weight: a soft low thump under the crack.
        for (int i = c0; i < c0 + (int)(0.6 * Rate); i++) {
            double t = (i - c0) / (double)Rate;
            s[i] += 0.55 * Math.Sin(2.0 * Math.PI * (70.0 - 25.0 * Math.Min(1.0, t / 0.3)) * t) * Math.Exp(-t / 0.14) * Math.Min(1.0, t / 0.004);
        }
        // 4. The crumbling: tinkles thinning out over ~1.1 s - mostly glass, some links.
        for (int c = 0; c < 70; c++) {
            double u = rnd.NextDouble();
            double at = crack + 0.02 + 1.15 * u * u;                 // dense at first, sparse later
            bool isLink = rnd.NextDouble() < 0.3;
            double f = isLink ? 700.0 + 700.0 * rnd.NextDouble() : 2200.0 + 4200.0 * rnd.NextDouble();
            double gain = (0.06 + 0.1 * rnd.NextDouble()) * (1.0 - 0.6 * u);
            Strike(s, at, f, gain, isLink ? 0.09 : 0.06 + 0.08 * rnd.NextDouble(), isLink ? link : glass);
        }
        // 5. The shimmer: airy high noise with a light tremolo, rising after the crack and floating away.
        double lpA = 0.0, lpB = 0.0;
        for (int i = c0; i < s.Length; i++) {
            double t = (i - c0) / (double)Rate, w = rnd.NextDouble() * 2.0 - 1.0;
            lpA += 0.55 * (w - lpA);
            lpB += 0.1 * (lpA - lpB);
            double env = Math.Min(1.0, t / 0.2) * Math.Exp(-Math.Max(0.0, t - 0.2) / 0.6);
            s[i] += 0.14 * (lpA - lpB) * env * (0.65 + 0.35 * Math.Sin(2.0 * Math.PI * 7.0 * t));
        }
        int fade = (int)(0.25 * Rate);
        for (int i = 0; i < fade; i++) s[s.Length - 1 - i] *= (double)i / fade;
        Write(path, s, 0.85);
    }
}
'@
[IwatoSounds]::ChainBreak((Join-Path $outDir 'S_IwatoChainBreak.wav'))
Get-Item (Join-Path $outDir 'S_IwatoChainBreak.wav') | Select-Object Name, Length
