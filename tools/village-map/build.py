"""Bundle the local map editor as one offline HTML file using only Python's standard library."""

import argparse
from html.parser import HTMLParser
from pathlib import Path
import re
import tempfile


SOURCE = Path(__file__).resolve().parent


class InlineAssets(HTMLParser):
    def __init__(self, html):
        super().__init__(convert_charrefs=False)
        self.offsets = [0] + [match.end() for match in re.finditer(r"\n", html)]
        self.edits = []
        self.assets = []

    def handle_starttag(self, tag, attributes):
        attrs = dict(attributes)
        if tag == "script" and "src" in attrs:
            filename = attrs["src"]
            if set(attrs) != {"src"}:
                raise ValueError(f"Unsupported external script attributes: {filename}")
            embed = "script"
        elif tag == "link" and attrs.get("rel") == "stylesheet":
            filename = attrs.get("href")
            if set(attrs) != {"rel", "href"}:
                raise ValueError(f"Unsupported stylesheet attributes: {filename}")
            embed = "style"
        else:
            return

        if not filename or not re.fullmatch(r"[\w.-]+", filename):
            raise ValueError(f"Expected a local asset beside index.html: {filename!r}")
        asset = (SOURCE / filename).read_text(encoding="utf-8")
        if re.search(fr"</{embed}\b", asset, re.IGNORECASE):
            raise ValueError(f"Literal HTML closing tag in {filename}; escape it before bundling")
        if embed == "style":
            urls = re.findall(r"url\(\s*([^)]*)\)", asset, re.IGNORECASE)
            if re.search(r"@import\b", asset, re.IGNORECASE) or any(
                not url.strip().strip("'\"").lower().startswith(("data:", "#")) for url in urls
            ):
                raise ValueError(f"External stylesheet dependency in {filename}")
        # Keep the original </script> in the document; a link has no end tag.
        replacement = f"<{embed}>\n{asset.rstrip()}\n" + ("</style>" if embed == "style" else "")
        line, column = self.getpos()
        start = self.offsets[line - 1] + column
        self.edits.append((start, start + len(self.get_starttag_text()), replacement))
        self.assets.append(filename)


def bundle():
    html = (SOURCE / "index.html").read_text(encoding="utf-8")
    parser = InlineAssets(html)
    parser.feed(html)
    parser.close()
    if not parser.edits:
        raise ValueError("index.html has no assets to bundle")
    for start, end, replacement in reversed(parser.edits):
        html = html[:start] + replacement + html[end:]
    return html, parser.assets


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("destination", nargs="?", type=Path, help="output HTML file")
    cli.add_argument("--output", type=Path, help="output HTML file (alternative spelling)")
    args = cli.parse_args()
    if bool(args.destination) == bool(args.output):
        cli.error("provide one output path")
    output = (args.destination or args.output).resolve()
    if output.suffix.lower() != ".html" or output == SOURCE / "index.html":
        cli.error("use a different .html file from the source index.html")
    try:
        html, assets = bundle()
        output.parent.mkdir(parents=True, exist_ok=True)
        pending = None
        try:
            with tempfile.NamedTemporaryFile(dir=output.parent, delete=False) as stream:
                pending = Path(stream.name)
                stream.write(html.encode("utf-8"))
            pending.replace(output)
        finally:
            if pending is not None:
                pending.unlink(missing_ok=True)
    except (OSError, ValueError) as error:
        cli.exit(1, f"Bundle failed: {error}\n")
    print(f"{output} ({len(assets)} embedded assets, {output.stat().st_size:,} bytes)")


if __name__ == "__main__":
    main()
