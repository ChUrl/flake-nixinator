import fileinput
import re

# This dict gets defined before.
# The code is templated by nix to fill the color values automatically.
# colors: dict[str, str] = {
#     "rosewater": "f5e0dc",
#     "flamingo": "f2cdcd",
# }
colors: dict[str, str]

# We don't want the accent aliases here
del colors["accent"]
del colors["accentHl"]
del colors["accentDim"]
del colors["accentText"]


def applyColorToLine(
    line: str,
    name: str,
    value: str,
) -> str:
    """Apply a single color to a single line"""
    rgb = f"{int(value[0:2], 16)},{int(value[2:4], 16)},{int(value[4:6], 16)}"
    rules: list[tuple[str, str]] = [
        (f'"#{value}"', f"${{color.hexS.{name}}}"),
        (f"'#{value}'", f"${{color.hexS.{name}}}"),
        (f"#{value}", f"${{color.hexS.{name}}}"),
        (f'"{value}"', f"${{color.hex.{name}}}"),
        (f"'{value}'", f"${{color.hex.{name}}}"),
        (f"{value}", f"${{color.hex.{name}}}"),
        ("#${color.hex.", "${color.hexS."),
        (rgb, f"${{color.rgbS.{name}}}"),
    ]

    result: str = line
    for pattern, replacement in rules:
        result = re.sub(
            re.escape(pattern),
            lambda _, repl=replacement: repl,
            result,
            flags=re.IGNORECASE,
        )

    return result


def applyColorsToLine(
    line: str,
) -> None:
    """Apply all defined colors to a single line"""
    result: str = line
    for name, value in colors.items():
        result = applyColorToLine(result, name, value)

    # Print to stdout
    print(result)


# Apply transformation to every line from stdin
for line in fileinput.input():
    applyColorsToLine(line.rstrip())
