"""Check the optional v5 director's reference sheets against shipped IDs.

Rows are indexed by the proposed sample ID (or scene for finales) so moving
a row in a sheet does not move a binding. No reference media is imported.
"""
import csv
from pathlib import Path

EQUIPMENT = {
    "wall_air": "room_hum", "guard_knock_1": "knock_guard", "guard_knock_2": "knock_guard",
    "guard_knock_3": "knock_guard", "chalk_write": "guard_chalk", "chalk_erase": "guard_erase",
    "rail_tank": "guard_rail", "slit": "door_chain", "stamp": "forfeit_stamp",
    "cup_pour": "pour_flask", "mop_tile": "mop_stain", "hot_air": "fog_glass",
    "vent_screw": "vent_turn", "lease_sheet": "calendar_flip", "bed_steel": "bed_warning",
    "mirror_tap": "mirror_warning", "walnut": "ceiling_nut",
}
FINALE = {
    "入场门板": "audit_entry", "算盘": "abacus", "扣押金": "debit", "老化电表": "wall_collapse",
    "声控灯": "hall_light", "反光镜转向": "mirror_turn", "小刘支援": "flash_relay",
    "友方出餐": "bowl_drop", "林晓雪干扰": "ad_jam", "铁核桃": "walnut_roll",
    "合同解印": "seal_release", "碎块": "chips", "合同撕裂": "lease_tear", "违约转场": "breach_crack",
    "荣誉楼长": "refund", "拿钱跑路": "corridor_step", "联合检查": "grid_toggle",
    "产权变更": "honor_stamp", "倒戈": "slide_switch", "永久续租": "pencil_sign",
}
SIZES = {"Voice_inventory": 22, "01_Visitor_Interview": 88, "02_Visitor_Resolution": 51,
         "Story_VO": 44, "Device_VO": 34, "FX_inventory": 76, "Room404_Foley": 81,
         "Equipment_SFX": 34, "Finale_SFX": 20, "BGM": 6}


def voice(filename, caption, lines):
    if filename.startswith("guard_"):
        key = Path(filename).stem
        return "knock_guard" if key == "guard_knocks" else key
    actor, key = Path(filename).stem.split("-", 1)
    if key == "dv_news_00":
        return ""
    if key == "v04_open_alt":
        key = "bargain"
    if lines[key][:2] != [actor, caption]:
        raise ValueError("Actor or caption mismatch in kit: "+filename)
    return key


def link(sheet, cells, lines):
    name = Path(cells[0]).stem
    if sheet == "FX_inventory":
        return "fx/"+name
    if sheet == "BGM":
        return name if cells[0].endswith(".ogg") else ""
    if sheet == "Finale_SFX":
        return FINALE[name]
    if sheet == "Equipment_SFX":
        return EQUIPMENT.get(name, name)
    if sheet == "Room404_Foley":
        return cells[5]
    if sheet == "Voice_inventory":
        return voice(cells[0], cells[3], lines)
    if sheet == "Story_VO":
        return voice(cells[1], cells[4], lines)
    if sheet == "Device_VO":
        return voice(cells[4], cells[7], lines)
    return voice(cells[8], cells[6], lines)


def crosswalk(kit, lines, status):
    for name, size in SIZES.items():
        path, = (kit/"references").rglob(name+".csv")
        with path.open(encoding="utf-8-sig", newline="") as f:
            table = list(csv.reader(f))[1:]
        if len(table) != size:
            raise ValueError("Changed reference sheet: "+name)
        for index, row in enumerate(table, 2):
            key = link(name, row, lines)
            state = status[key] if key else ("有意无乐" if name == "BGM" else "备用·未排程未制作")
            if name.startswith(("01_", "02_")) and row[8].startswith("guard_"):
                state = "动作·不读字幕"
            yield dict(sheet=name, row=index, request=row[0], event_id=key, status=state)
