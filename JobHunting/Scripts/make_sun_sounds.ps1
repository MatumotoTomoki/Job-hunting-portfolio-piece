# The sun's sounds (the user, 2026-11-29: the old SunLaf laugh "doesn't fit the face, creepy" - no voices, effects
# that act out its faces). Mono 16-bit 44.1 kHz into SourceArt/Sounds, synthesized here:
#   S_SunAim.wav     (#°Д°)   aiming: a tense "mm!" - a quick rising squeeze of a buzzy tone, the flames flaring up (~0.45 s)
#   S_SunCharge.wav  (╯‵□′)╯  charging: a ball of fire rushing past, "goh!" - a noise whoosh sweeping down, a low rumble (~0.9 s)
#   S_SunLand.wav             landing: a heavy "dosun" - a low thump, a short boom tail, a scatter of embers (~0.9 s)
#   S_SunSigh.wav    (´Д`)    rising back, deflated: "pshuuu..." - a falling slide-whistle tone and a steamy hiss (~1.3 s)
#   S_SunGrab.wav    ω        caught you: a bouncy "pon!" and a quick smug up-down blip (~0.5 s)
# No melodic motifs from known games; cartoony but not voices. Run: powershell -File make_sun_sounds.ps1
$ErrorActionPreference = 'Stop'
$outDir = Join-Path (Split-Path -Parent $PSScriptRoot) 'SourceArt\Sounds'
New-Item -ItemType Directory -Force $outDir | Out-Null

Add-Type -TypeDefinition @'
using System;
using System.IO;

public static class SunSounds {
    const int Rate = 44100;
    static Random rnd = new Random(29);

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
    static double Noise() { return rnd.NextDouble() * 2.0 - 1.0; }
    static void FadeTail(double[] s, double seconds) {
        int fade = (int)(seconds * Rate);
        for (int i = 0; i < fade && i < s.Length; i++) s[s.Length - 1 - i] *= (double)i / fade;
    }
    // Fire: band-passed noise whose band and level follow the given curves (t 0..1).
    static void Fire(double[] s, int start, int len, Func<double, double> centre, Func<double, double> level, double gain) {
        double lp1 = 0, lp2 = 0, hp = 0, prev = 0;
        for (int i = 0; i < len && start + i < s.Length; i++) {
            double t = (double)i / len, f = centre(t);
            double a = Math.Min(1.0, 2.0 * Math.PI * f / Rate * 1.5);
            double w = Noise();
            lp1 += a * (w - lp1); lp2 += a * (lp1 - lp2);
            hp = 0.97 * (hp + lp2 - prev); prev = lp2;
            double crackle = rnd.NextDouble() < 0.002 ? Noise() * 3.0 : 0.0;
            s[start + i] += gain * level(t) * (hp + crackle * 0.3);
        }
    }

    public static void Aim(string path) {
        var s = new double[(int)(0.45 * Rate)];
        double ph = 0;
        int n = (int)(0.22 * Rate);
        for (int i = 0; i < n; i++) {
            double t = (double)i / n;
            double f = 140.0 + 260.0 * t * t;                 // a squeeze up
            ph += 2.0 * Math.PI * f / Rate;
            double buzz = Math.Sin(ph) + 0.5 * Math.Sin(2 * ph) + 0.33 * Math.Sin(3 * ph) + 0.25 * Math.Sin(4 * ph);
            double env = Math.Min(1.0, t / 0.08) * (1.0 - 0.3 * t);
            s[i] += 0.35 * env * buzz;
        }
        Fire(s, (int)(0.05 * Rate), (int)(0.4 * Rate), t => 900 + 2200 * t, t => Math.Sin(Math.PI * Math.Min(1, t * 1.4)) * (1 - t), 1.6);
        FadeTail(s, 0.05);
        Write(path, s, 0.75);
    }

    public static void Charge(string path) {
        var s = new double[(int)(0.95 * Rate)];
        Fire(s, 0, s.Length, t => 2600 - 2000 * t, t => Math.Min(1.0, t / 0.12) * Math.Exp(-Math.Max(0, t - 0.3) * 3.0), 2.2);
        double ph = 0;
        for (int i = 0; i < s.Length; i++) {
            double t = (double)i / s.Length;
            ph += 2.0 * Math.PI * (70.0 - 25.0 * t) / Rate;
            s[i] += 0.3 * Math.Sin(ph) * Math.Min(1.0, t / 0.1) * Math.Exp(-t * 2.5);
        }
        FadeTail(s, 0.1);
        Write(path, s, 0.8);
    }

    public static void Land(string path) {
        var s = new double[(int)(0.9 * Rate)];
        double ph = 0;
        for (int i = 0; i < s.Length; i++) {
            double t = (double)i / Rate;
            ph += 2.0 * Math.PI * (95.0 * Math.Exp(-t * 6.0) + 38.0) / Rate;
            s[i] += 0.9 * Math.Sin(ph) * Math.Min(1.0, t / 0.003) * Math.Exp(-t * 6.5);
        }
        double lp = 0;
        for (int i = 0; i < (int)(0.08 * Rate); i++) { lp += 0.25 * (Noise() - lp); s[i] += 0.6 * lp * (1.0 - i / (0.08 * Rate)); }
        Fire(s, (int)(0.02 * Rate), (int)(0.6 * Rate), t => 3000 - 1500 * t, t => Math.Exp(-t * 5.0), 0.8);
        for (int c = 0; c < 14; c++) {                        // embers popping
            int at = (int)((0.05 + 0.6 * rnd.NextDouble()) * Rate);
            for (int i = 0; i < 300 && at + i < s.Length; i++) s[at + i] += 0.12 * Noise() * Math.Exp(-i / 60.0);
        }
        FadeTail(s, 0.15);
        Write(path, s, 0.85);
    }

    public static void Sigh(string path) {
        var s = new double[(int)(1.3 * Rate)];
        double ph = 0;
        int n = (int)(1.1 * Rate);
        for (int i = 0; i < n; i++) {
            double t = (double)i / n;
            double f = 900.0 * Math.Pow(0.32, t) * (1.0 + 0.012 * Math.Sin(2 * Math.PI * 6.0 * t * 1.1));   // sliding down, a little wobble
            ph += 2.0 * Math.PI * f / Rate;
            double env = Math.Min(1.0, t / 0.06) * Math.Pow(1.0 - t, 0.8);
            s[i] += 0.32 * env * (Math.Sin(ph) + 0.15 * Math.Sin(2 * ph));
        }
        double lp = 0, hp = 0, prev = 0;                       // the steam
        for (int i = 0; i < s.Length; i++) {
            double t = (double)i / s.Length;
            lp += 0.6 * (Noise() - lp); hp = 0.9 * (hp + lp - prev); prev = lp;
            s[i] += 0.22 * hp * Math.Min(1.0, t / 0.05) * Math.Exp(-t * 2.2);
        }
        FadeTail(s, 0.2);
        Write(path, s, 0.7);
    }

    public static void Grab(string path) {
        var s = new double[(int)(0.5 * Rate)];
        double ph = 0;
        int n = (int)(0.12 * Rate);
        for (int i = 0; i < n; i++) {                          // "pon": a round pop, pitch dropping fast
            double t = (double)i / Rate;
            ph += 2.0 * Math.PI * (520.0 * Math.Exp(-t * 18.0) + 180.0) / Rate;
            s[i] += 0.7 * Math.Sin(ph) * Math.Min(1.0, t / 0.002) * Math.Exp(-t * 30.0);
        }
        double[] blip = { 760.0, 1010.0, 850.0 };              // a smug little up-down wiggle (no known tune)
        for (int k = 0; k < blip.Length; k++) {
            int at = (int)((0.13 + 0.07 * k) * Rate);
            double q = 0;
            for (int i = 0; i < (int)(0.09 * Rate) && at + i < s.Length; i++) {
                double t = (double)i / Rate;
                q += 2.0 * Math.PI * blip[k] / Rate;
                s[at + i] += 0.25 * Math.Sin(q) * Math.Min(1.0, t / 0.004) * Math.Exp(-t * 28.0);
            }
        }
        FadeTail(s, 0.08);
        Write(path, s, 0.75);
    }
}
'@
[SunSounds]::Aim((Join-Path $outDir 'S_SunAim.wav'))
[SunSounds]::Charge((Join-Path $outDir 'S_SunCharge.wav'))
[SunSounds]::Land((Join-Path $outDir 'S_SunLand.wav'))
[SunSounds]::Sigh((Join-Path $outDir 'S_SunSigh.wav'))
[SunSounds]::Grab((Join-Path $outDir 'S_SunGrab.wav'))
Get-ChildItem $outDir -Filter 'S_Sun*.wav' | Select-Object Name, Length
