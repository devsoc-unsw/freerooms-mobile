import os
import subprocess
from argparse import ArgumentParser
from pathlib import Path

# MARK: - Config

# MARK: DocC

DOCC_PLUGIN_FLAGS: list[str] = [

    # Feature flags
    "--experimental-documentation-coverage",

    # Source locations
    "--source-service", "github",
    "--source-service-base-url", "https://github.com/devsoc-unsw/freerooms-mobile/blob/139-story5-19-adopt-visor-package/ios/FreeroomsKit",
]

DOCC_PLUGIN_ENV: dict[str, str] = {
    "DOCC_JSON_PRETTYPRINT": "YES",
}

DOCC_PREVIEW_FLAGS: list[str] = DOCC_PLUGIN_FLAGS + [

]

DOCC_GENERATE_FLAGS: list[str] = DOCC_PLUGIN_FLAGS + [

    # Feature flags
    "--enable-experimental-combined-documentation",

    # Hosting
    "--transform-for-static-hosting",
    "--hosting-base-path", "ios",
]

SUPPORTED_ACCESS_LEVELS: list[str] = [
    "open",
    "public",
    "internal",
    "fileprivate",
    "private",
]

# MARK: Targets

DOC_TARGETS: list[str] = [

    # Package
    "FreeroomsCompatability",
    "FreeroomsModels",
    "FreeroomsServices",
    "FreeroomsViewModels",
    "FreeroomsViews",

    # Generated Targets
    "DevSocAPI"
]

class Config:
    access_level: str | None

    def flags(self) -> list[str]:
        flags: list[str] = []

        if self.access_level is not None:
            flags += ["--symbol-graph-minimum-access-level", self.access_level]
        
        return flags

# MARK: - Main

def main() -> None:

    # MARK: Arguments

    argument_parser = ArgumentParser()

    argument_group  = argument_parser.add_mutually_exclusive_group(required=True)
    argument_group.add_argument(
        "-t", "--target",
        help="Specify the target to preview",
        type=str
    )
    argument_group.add_argument(
        "-g", "--generate",
        help="Generate documentation at the provided location",
        type=Path
    )

    argument_parser.add_argument(
        "-a", "--access",
        help="The minimum access level to include in documentation",
        choices=SUPPORTED_ACCESS_LEVELS
    )

    # Required args
    arguments = argument_parser.parse_args()
    target = arguments.target
    output_path = arguments.generate
    assert target is None or output_path is None, "Inconsistent arguments"

    # Extra arguments
    config = Config()
    config.access_level = arguments.access

    # Package Location
    package_location = Path(__file__).parent.parent

    if target is not None:
        preview_documentation(package_location, target, config)
    elif output_path is not None:
        generate_documentation(package_location, output_path.resolve(), config)

# MARK: - Preview Documentation

def preview_documentation(package_location: Path, target: str, config: Config) -> None:

    # The set of flags to preview a target
    base_flags: list[str] = [
        "swift", "package",
        "--package-path", str(package_location),
        "--disable-sandbox",
        "preview-documentation",
        "--target", target,
        "--checkout-path", str(package_location),
    ]

    try:
        subprocess.run(
            base_flags + config.flags() + DOCC_PREVIEW_FLAGS,
            env=os.environ | DOCC_PLUGIN_ENV
        )
    except KeyboardInterrupt:
        pass

# MARK: - Generate Documentation

def generate_documentation(package_location: Path, output_path: Path, config: Config) -> None:

    # The set of flags to generate documentation
    base_flags: list[str] = [
        "swift", "package",
        "--package-path", str(package_location),
        "--allow-writing-to-directory", str(output_path),
        "generate-documentation",
        "--output-path", str(output_path),
        "--checkout-path", str(package_location),
    ]

    # Add target flags to not include dependencies
    base_flags += generate_target_flags(DOC_TARGETS)

    try:
        subprocess.run(
            base_flags + config.flags() + DOCC_GENERATE_FLAGS,
            env=os.environ | DOCC_PLUGIN_ENV
        )
    except KeyboardInterrupt:
        pass

# MARK: - Utility

def generate_target_flags(targets: list[str]) -> list[str]:
    res: list[str] = []
    for target in targets:
        res.append("--target")
        res.append(target)
    return res

if __name__ == "__main__":
    main()
