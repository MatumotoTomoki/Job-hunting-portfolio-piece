# The sun's old laugh (/Game/Sound/SE/SunLaf, played by BP_TowerSun's PlaySound2D) silenced (the user, 2026-11-29:
# the voice doesn't fit; the sun now has BPC_SunSounds). Only BP_TowerSun uses it, so its volume is set to 0 rather
# than editing the sun's graph. To bring it back, set VOLUME = 1.0 and run again. From the Output Log (Python):
#   exec(open(r'C:\Git\Job-hunting-portfolio-piece\JobHunting\Scripts\mute_sun_laugh.py', encoding='utf-8').read())
import unreal

PATH = "/Game/Sound/SE/SunLaf"
VOLUME = 0.0
sound = unreal.load_asset(PATH)
if sound is None:
    raise RuntimeError("No " + PATH)
sound.set_editor_property("volume", VOLUME)
unreal.EditorAssetLibrary.save_asset(PATH, False)
unreal.log("{} volume = {}".format(PATH, sound.get_editor_property("volume")))
