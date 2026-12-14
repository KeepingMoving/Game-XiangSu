"""Create the two OFL subsets used by the fifth lease. No system dependencies at runtime."""
from pathlib import Path
from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont
import argparse
import hashlib

BASE = Path(__file__).resolve().parents[2]/"room404-zaohua"
SOURCES = {
    "sans": ("a3041811a78c361b1de50f953c805e0244951c21c5bd412f7232ef0d899af0da",560),
    "song": ("050080d9255a86808f2945bffac582b31ef32bc36411ce29563b4961670c66f9",820)
}

def charset():
    text = set("零壹贰叁肆伍陆柒捌玖拾佰仟捺押账酬拮据橱橙铜锈宵宵匙匙务赢签簿梯盘匙饺团警锡蒸烫卤扉窗搪瓷雾冷濛湿污垢证佐阔雾榆磨襟盏拧铁楷泊油漂恶尘水渍斑湿眯餐厨扫暖水壶桶取放织摁左室友邻焊推糊缝壶门缝守灯闸撬杠拿房租金线索柜签票封挡绳留余开倒着器")
    for folder in ("scripts","autoload","data","scenes","room404"):
        for path in (BASE/folder).rglob("*"):
            if path.suffix in (".gd",".tscn",".json") and "test" not in path.name:
                text.update(path.read_text(encoding="utf8"))
    return {ord(c) for c in text if ord(c)>=32}|set(range(32,127))|set(map(ord,"¥·＋－×÷…—–→！？《》：，。「」｜／【】0123456789"))

def main():
    parser = argparse.ArgumentParser()
    for key in SOURCES: parser.add_argument("--"+key,type=Path)
    args=parser.parse_args()
    points=charset()
    for key,(digest,weight) in SOURCES.items():
        target=BASE/"room404/assets"/(key+".ttf")
        source=getattr(args,key)
        if source:
            if hashlib.sha256(source.read_bytes()).hexdigest()!=digest:
                raise ValueError("unexpected "+key+" font revision")
            font=TTFont(source,recalcTimestamp=False)
            keeper=subset.Subsetter()
            keeper.populate(unicodes=points|set(range(160,256))|set(range(0xff01,0xffef)))
            keeper.subset(font)
            if "fvar" in font:
                instantiateVariableFont(font,{"wght":weight},inplace=True)
            font.save(target)
        actual=TTFont(target).getBestCmap()
        missing=sorted(points-actual.keys())
        if missing:
            print(key,"unmapped"," ".join(chr(n) for n in missing))
            if any(0x3400<=n<=0x9fff for n in missing): raise ValueError("missing Chinese glyphs")
        print(key,len(actual),"glyphs",target.stat().st_size,"bytes")

if __name__=="__main__": main()
