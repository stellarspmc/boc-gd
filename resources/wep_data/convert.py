import csv
import os
import re

CSV_PATH = "weapons.csv"
WEP_DATA_PATH = "res://common/data/weapon_data.gd"

SHOTGUN_AMMO_INDICES = {26, 27, 28, 30}
AMMO_MAP = [
    "5.56x45mm nato", "5.45x39mm", ".223 remington",
    "7.62x51mm nato", "7.62x39mm", ".308 winchester", ".30-06 springfield", ".300 blackout", ".300 lapua",
    ".50 bmg", "12.7x55mm", "9x19mm", "9x39mm", "9x18mm", "9x25mm",
    ".338 lapua",
    ".408 cheytac",
    "6.5x50mm",
    ".32 acp",
    "7.92x57mm",
    "4.73x33mm",
    "5.7x28mm",
    "20x42mm", "20x102mm",
    "7.62x54mmr", ".303 british",
    "12 gauge (8p)", "20 gauge", ".410 bore",
    ".69 nw", "shotgun shell", "grenades"
]

SLOT_MAP = {"primaries": "prim", "secondaries": "secn", "melee": "mele", "grenades": "gren"}
SUBCAT_MAP = {
    # prim
    "assault rifles": "ar", "smg": "smg", "dmr": "dmr", "pother": "prim_other", "pdev": "prim_dev",
    "carbines": "carbine", "shotguns": "shotgun", "snipers": "sniper", "lmg": "lmg",
    # secn
    "machine pistols": "mpistol", "derringers": "derringer", "mini shotguns": "msg", "sother": "secn_others", "sdev": "secn_dev",
    "pistols": "pistol", "revolvers": "revolver", "launchers": "launcher", "bows": "bow",
    # mele
    "swords": "sword", "close range": "crange", "blunt": "blunt", "mother": "mele_others", "mdev": "mele_dev", 
    "daggers": "dagger", "katanas": "katana", "bludgeoning": "bgeon", "hybrid": "hybrid",
    # gren
    "incendiary": "inc", "flash": "flash", "light": "light", "gother": "gren_others", "gdev": "gren_dev",
    "frag": "frag", "smoke": "smoke", "gas": "gas", "remote controlled": "rc",
}

PRESERVED_KEYS = (
    "anim_idle", "anim_reload", "anim_sprint", "anim_jammed", "anim_inspect",
    "model_scale", "model_rotation",
    "aim_position", "aim_rotation", 
)

def clean_str(val) -> str:
    if val is None: return ""
    s = str(val).strip()
    if s.upper() in ("#REF!", "#VALUE!", "#NAME?", "#N/A", "N/A", "NAN"): return ""
    return s

def normalize_decimals(s: str) -> str: return re.sub(r"(?<![\w.])\.(\d+)", r"0.\1", s)
def parse_float(val):
    s = normalize_decimals(clean_str(val))
    if not s: return None
    m = re.search(r"-?\d+(?:\.\d+)?", s)
    return float(m.group(0)) if m else None

def parse_int(val):
    f = parse_float(val)
    return int(round(f)) if f is not None else None

def parse_rpm_and_action(val):
    """
    Parses '$C' into (rpm_dict, is_bolted, is_pumped).
    PUMP <rpm> / BOLT <rpm> sets semi-auto ("S") RPM and toggles the action flag.
    """
    s = clean_str(val)
    if not s: return None, False, False

    rpm_dict = {}
    is_bolted = False
    is_pumped = False

    for part in s.split("/"):
        part = part.strip()
        m = re.match(r"^([A-Za-z]+)\s*(\d+)?$", part)
        if not m: continue
        token = m.group(1).upper()
        rpm = int(m.group(2)) if m.group(2) else 700

        if token == "BOLT":
            is_bolted = True
            rpm_dict["S"] = rpm
        elif token == "PUMP":
            is_pumped = True
            rpm_dict["S"] = rpm
        else:
            for ch in token:
                if ch in ("A", "S", "B", "C"): rpm_dict[ch] = rpm

    return (rpm_dict or None), is_bolted, is_pumped

def parse_mag(val):
    """Parses '30 + 1 / 120' into (mag_size, chamber, reserve_ammo)."""
    s = clean_str(val)
    if not s: return None, None, None
    chamber = bool(re.search(r"\+\s*1\b", s))
    if "/" in s: left, right = s.split("/", 1)
    else: left, right = s, ""
    mag_m = re.search(r"\d+", left)
    res_m = re.search(r"\d+", right)
    mag = int(mag_m.group(0)) if mag_m else None
    res = int(res_m.group(0)) if res_m else None
    return mag, chamber, res

def parse_pair(val):
    """Parses two numbers from a range/pair string such as '34 - 19', '14 - 25.7', or '45,110'."""
    s = normalize_decimals(clean_str(val))
    if not s: return None
    nums = [float(x) for x in re.findall(r"-?\d+(?:\.\d+)?", s)]
    if len(nums) >= 2: return (nums[0], nums[1])
    if len(nums) == 1: return (nums[0], nums[0])
    return None

def parse_reload_jam(val):
    """Splits '$I' into (reload_time, jam_time)."""
    s = clean_str(val)
    if not s: return None, None
    parts = s.split("/", 1)
    rl = parse_float(parts[0])
    jam = parse_float(parts[1]) if len(parts) > 1 else None
    return rl, jam

def parse_directional_vec2(val, pos_dirs: set, neg_dirs: set):
    """
    Parses directional recoil strings:
      - 'D1-1.2' with neg_dirs={'D'} -> (-1, -1.2)
      - 'U1-D1' with pos_dirs={'U'}, neg_dirs={'D'} -> (1, -1)
      - 'L1-1.2' with pos_dirs={'L'} -> (1, 1.2)
      - 'L1-R1' with pos_dirs={'L'}, neg_dirs={'R'} -> (1, -1)
    """
    s = normalize_decimals(clean_str(val))
    if not s: return None

    m_two_dir = re.match(r"^([A-Za-z])\s*(-?\d+(?:\.\d+)?)\s*-\s*([A-Za-z])\s*(-?\d+(?:\.\d+)?)$", s)
    if m_two_dir:
        d1, n1 = m_two_dir.group(1).upper(), abs(float(m_two_dir.group(2)))
        d2, n2 = m_two_dir.group(3).upper(), abs(float(m_two_dir.group(4)))
        v1 = n1 if d1 in pos_dirs else (-n1 if d1 in neg_dirs else n1)
        v2 = n2 if d2 in pos_dirs else (-n2 if d2 in neg_dirs else n2)
        return (v1, v2)

    m_one_dir = re.match(r"^([A-Za-z])\s*(.+)$", s)
    if m_one_dir:
        d = m_one_dir.group(1).upper()
        nums = [abs(float(x)) for x in re.findall(r"-?\d+(?:\.\d+)?", m_one_dir.group(2))]
        if len(nums) >= 2:
            a, b = nums[0], nums[1]
            if d in neg_dirs: return (-a, -b)
            return (a, b)
        if len(nums) == 1:
            a = nums[0]
            if d in neg_dirs: return (-a, -a)
            return (a, a)

    return parse_pair(s)

def map_ammo_index(val) -> int | None:
    s = clean_str(val)
    if not s: return 29
    try: return AMMO_MAP.index(s.lower().replace("×", "x"))
    except ValueError: return 29

def read_preserved_lines(tres_path: str) -> list[str]:
    if not os.path.exists(tres_path): return []
    preserved = []
    with open(tres_path, "r", encoding="utf-8") as f:
        for line in f:
            stripped = line.strip()
            for key in PRESERVED_KEYS:
                if stripped.startswith(f"{key} ="):
                    preserved.append(stripped)
                    break
    return preserved

def escape_tres_str(s: str) -> str: return s.replace("\\", "\\\\").replace('"', '\\"')
def fmt_num(n) -> str:
    if isinstance(n, float) and n.is_integer(): return str(int(n))
    return f"{n:g}"

def main():
    script_dir = os.path.dirname(os.path.abspath(__file__))
    os.chdir(script_dir)

    with open(CSV_PATH, newline="", encoding="utf-8") as f:
        reader = csv.reader(f)
        _header = next(reader, None) # column titles
        _sub = next(reader, None) # skip

        current_slot = "prim"
        current_subcat = ""
        current_base_id = ""
        written = 0

        for row in reader:
            if not row: continue

            col_a = clean_str(row[0]) if len(row) > 0 else ""
            col_q = clean_str(row[16]) if len(row) > 16 else ""  # $Q: weapon_id / file name

            if not col_a and not col_q: continue

            lower_a = col_a.lower()
            if lower_a in SLOT_MAP and not col_q:
                current_slot = SLOT_MAP[lower_a]
                current_subcat = ""
                current_base_id = ""
                continue

            if lower_a in SUBCAT_MAP and not col_q:
                current_subcat = SUBCAT_MAP[lower_a]
                current_base_id = ""
                continue

            if not col_q: continue

            is_variant = col_a.startswith("-")
            weapon_name = re.sub(r"^-\s*", "", col_a).strip()
            weapon_id = col_q

            if not is_variant: current_base_id = weapon_id
            group_id = current_base_id if current_base_id else weapon_id

            folder_parts = [current_slot]
            if current_subcat: folder_parts.append(current_subcat)
            folder_parts.append(group_id)

            out_dir = os.path.join(*folder_parts)
            os.makedirs(out_dir, exist_ok=True)
            out_path = os.path.join(out_dir, f"{weapon_id}.tres")
            preserved = read_preserved_lines(out_path)

            rank = parse_int(row[1]) if len(row) > 1 else None
            rpm_dict, is_bolted, is_pumped = (parse_rpm_and_action(row[2]) if len(row) > 2 else (None, False, False))
            mag_size, chamber, reserve_ammo = parse_mag(row[3]) if len(row) > 3 else (None, None, None)
            dmg_pair = parse_pair(row[4]) if len(row) > 4 else None
            head_mul = parse_float(row[5]) if len(row) > 5 else None
            range_pair = parse_pair(row[6]) if len(row) > 6 else None
            muzzle_vel = parse_float(row[7]) if len(row) > 7 else None
            reload_time, jam_time = parse_reload_jam(row[8]) if len(row) > 8 else (None, None)
            ammo_idx = map_ammo_index(row[9]) if len(row) > 9 else None
            ads_time = parse_float(row[10]) if len(row) > 10 else None
            yaw_vec = parse_directional_vec2(row[11], pos_dirs={"U"}, neg_dirs={"D"}) if len(row) > 11 else None
            tilt_vec = parse_directional_vec2(row[12], pos_dirs={"L"}, neg_dirs={"R"}) if len(row) > 12 else None
            spread_pair = parse_pair(row[13]) if len(row) > 13 else None
            weight = parse_float(row[14]) if len(row) > 14 else None
            weapon_source = clean_str(row[15]) if len(row) > 15 else ""
            desc = clean_str(row[17]) if len(row) > 17 else ""

            lines = [
                '[gd_resource type="Resource" script_class="WeaponData" load_steps=2 format=3]',
                "",
                f'[ext_resource type="Script" path="{WEP_DATA_PATH}" id="1_wdata"]',
                "",
                "[resource]",
                'script = ExtResource("1_wdata")',
            ]

            lines.append(f'weapon_id = "{escape_tres_str(weapon_id)}"')
            if rank is not None: lines.append(f"rank = {rank}")
            if weapon_name: lines.append(f'name = "{escape_tres_str(weapon_name)}"')
            if desc: lines.append(f'description = "{escape_tres_str(desc)}"')
            if weight is not None: lines.append(f"weight = {fmt_num(weight)}")

            if ads_time is not None: lines.append(f"ads_time = {fmt_num(ads_time)}")
            if muzzle_vel is not None: lines.append(f"muzzle_velocity = {fmt_num(muzzle_vel)}")

            if ammo_idx is not None: lines.append(f"ammo_type = {ammo_idx}")
            if mag_size is not None: lines.append(f"mag_size = {mag_size}")
            if reserve_ammo is not None: lines.append(f"reserve_ammo = {reserve_ammo}")
            if reload_time is not None: lines.append(f"reload_time = {fmt_num(reload_time)}")
            if jam_time is not None: lines.append(f"jam_time = {fmt_num(jam_time)}")
            if chamber is not None: lines.append(f"chamber = {'true' if chamber else 'false'}")

            if rpm_dict:
                rpm_str = ", ".join(f'"{k}": {v}' for k, v in rpm_dict.items())
                lines.append(f"rpm_fm = {{{rpm_str}}}")
            if current_subcat == "shotgun" or (ammo_idx in SHOTGUN_AMMO_INDICES): lines.append("pellet_count = 8") # edit to match soon
            if is_bolted: lines.append("is_bolted = true")
            if is_pumped: lines.append("is_pumped = true")

            if dmg_pair: lines.append(f"base_damage = Vector2({fmt_num(dmg_pair[0])}, {fmt_num(dmg_pair[1])})")
            if range_pair: lines.append(f"damage_falloff = Vector2({fmt_num(range_pair[0])}, {fmt_num(range_pair[1])})")
            if head_mul is not None: lines.append(f"head_multiplier = {fmt_num(head_mul)}")

            if spread_pair:
                lines.append(f"spread = Vector2({fmt_num(spread_pair[0])}, {fmt_num(spread_pair[1])})")
            if yaw_vec or tilt_vec:
                y = yaw_vec if yaw_vec else (-2.2, 3.2)
                t = tilt_vec if tilt_vec else (-1.8, 2.2)
                lines.append(
                    f'recoil = {{"Tilt": Vector2({fmt_num(t[0])}, {fmt_num(t[1])}), '
                    f'"Yaw": Vector2({fmt_num(y[0])}, {fmt_num(y[1])})}}'
                )

            lines.append(f'model = "res://resources/weapons/models/{weapon_id}.glb"')
            if weapon_source: lines.append(f'weapon_source = "{escape_tres_str(weapon_source)}"')
            if preserved: lines.extend(preserved)

            with open(out_path, "w", encoding="utf-8") as out_f:
                out_f.write("\n".join(lines) + "\n")
            written += 1

    print(f"Generated {written} .tres weapon resources in {script_dir}")

if __name__ == "__main__": main()