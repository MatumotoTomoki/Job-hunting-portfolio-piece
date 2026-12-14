# The hidden little room under area 4's dark tower with the "do not touch" button in it (the user, 2026-12-14): where
# everything is. Read by build_forbidden_room_blender.py (the look) and setup_forbidden_room.py (the collision, the button).
# Only for those with the wings (the user: take the wings and glide in from there): no way on foot. The room hangs under
# the tower's east end, its doorway and a porch to land on looking east, towards heaven's gate: from the islands after the
# wings its red light shows when looking back. The way out is to jump off: the fall ends at the flag by the wings.
# The tower itself is not cut or changed; the underside of its floor is the ceiling.
TOWER_X, TOWER_END, LY, TF = 27974.64, 31974.64, -17032.41, 32830.0     # area4_layout.py: the tower's ends, the way's middle, its floor
YC = LY
FLOOR = TF - 650.0
CEILING = TF - 200.0
DOOR_HALF, DOOR_TOP = 210.0, FLOOR + 340.0
X0, X1 = TOWER_END - 900.0, TOWER_END                                   # the room outside its walls; 700 x 700 inside
Y0, Y1 = YC - 450.0, YC + 450.0
W = 100.0
TOP = CEILING + 10.0                  # the walls end inside the tower's floor, not level with its underside
PORCH = 450.0
BLOCKS = [
    ("Porch", "floor", X1, X1 + PORCH, YC - 320.0, YC + 320.0, FLOOR - 60.0, FLOOR),
    ("Floor", "floor", X0, X1, Y0, Y1, FLOOR - 100.0, FLOOR),
    ("Wall South", "wall", X0, X1, Y0, Y0 + W, FLOOR, TOP),
    ("Wall North", "wall", X0, X1, Y1 - W, Y1, FLOOR, TOP),
    ("Wall West", "wall", X0, X0 + W, Y0 + W, Y1 - W, FLOOR, TOP),
    ("Door South", "wall", X1 - W, X1, Y0 + W, YC - DOOR_HALF, FLOOR, TOP),
    ("Door North", "wall", X1 - W, X1, YC + DOOR_HALF, Y1 - W, FLOOR, TOP),
    ("Door Lintel", "wall", X1 - W, X1, YC - DOOR_HALF, YC + DOOR_HALF, DOOR_TOP, TOP),
]
BUTTON = (X0 + 220.0, YC, FLOOR, 0.0)                                   # at the back, facing the door
LIGHTS = [("Red", (X0 + 260.0, YC, FLOOR + 400.0), (255, 50, 30), 900.0, 900.0, 0.15),       # place, colour, strength, reach, halo
          ("Sign", (X0 + 570.0, YC, FLOOR + 340.0), (255, 215, 170), 300.0, 600.0, 0.15),
          ("Beacon", (X1 + 60.0, YC, DOOR_TOP + 60.0), (255, 40, 25), 2500.0, 1400.0, 1.0)]  # seen from the gate's islands
