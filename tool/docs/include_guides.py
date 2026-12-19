"""Publish selected repository guides and keep their source files canonical."""

from pathlib import Path, PurePosixPath
from posixpath import normpath
import re

from mkdocs.structure.files import File


REPOSITORY = "https://github.com/rukafe0x/starknet-dart-ffi"
ROOT = Path(__file__).resolve().parents[2]
GUIDES = {
    "docs/how-to-contribute.mdx": "how-to-contribute.md",
    "docs/http-provider.md": "http-provider.md",
    "docs/http-rpc-compatibility.md": "http-rpc-compatibility.md",
    "docs/write-rpc-compatibility.md": "write-rpc-compatibility.md",
    "docs/security-design.md": "security-design.md",
}
MARKDOWN_LINK = re.compile(r"(\]\()([^)\s]+)(\))")
FENCE = re.compile(r"^\s*(\x60{3,}|~{3,})")


def site_markdown(source: str) -> str:
    def rewrite(match: re.Match[str]) -> str:
        target = match[2]
        if target.startswith(("#", "/")) or ":" in target.split("/", 1)[0]:
            return match[0]
        path, separator, fragment = target.partition("#")
        repo_path = normpath(str(PurePosixPath(source).parent / path))
        if repo_path in GUIDES:
            url = GUIDES[repo_path]
        else:
            local = ROOT / repo_path
            route = "tree" if local.is_dir() else "blob"
            url = f"{REPOSITORY}/{route}/main/{repo_path}"
        return f"{match[1]}{url}{separator}{fragment}{match[3]}"

    lines = []
    fence = None
    for line in (ROOT / source).read_text(encoding="utf-8").splitlines(keepends=True):
        marker = FENCE.match(line)
        if marker:
            token = marker[1]
            if fence is None:
                fence = token
            elif token[0] == fence[0] and len(token) >= len(fence):
                fence = None
            lines.append(line)
        elif fence:
            lines.append(line)
        else:
            lines.append(MARKDOWN_LINK.sub(rewrite, line))
    return "".join(lines)


def on_files(files, *, config):
    for source, destination in GUIDES.items():
        files.append(File.generated(config, destination, content=site_markdown(source)))
    return files

