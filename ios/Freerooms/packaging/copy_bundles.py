#! /usr/bin/env python3

from typing import TypeGuard, Any, cast
from config import Config, Action, Platform
from pathlib import Path
import json

def main() -> None:
    config = Config.from_env()
    bundles = get_bundles()

    for framework, bundles in bundles.items():
        move_bundles_to_framework(config, framework, bundles)

def get_bundles() -> dict[str,list[str]]:
    """
    Loads declared bundles from the bundles file
    """

    bundles_file = Path(__file__).parent / "bundles.json"

    with open(bundles_file, "r") as f:
        obj = json.load(f)

    def check_structure(o: Any) -> TypeGuard[dict[str,list[str]]]:
        if not isinstance(o, dict):
            return False
        for k, v in cast(dict[Any,Any], o).items():
            if not isinstance(k, str):
                return False
            if not isinstance(v, list):
                return False
            for e in cast(list[Any], v):
                if not isinstance(e, str):
                    return False
        return True

    assert check_structure(obj)
    return obj

def move_bundles_to_framework(
    config: Config,
    framework_name: str, 
    bundle_names: list[str]
) -> None:
    built_products_dir = config.built_products_dir
    action = config.action
    platform = config.platform
    assert built_products_dir is not None
    assert action is not None
    assert platform is not None

    if action == Action.INSTALL:
        framework_path = built_products_dir / f"{framework_name}.framework"
    else:
        framework_path = built_products_dir / "PackageFrameworks" / f"{framework_name}.framework"

    # macOS has a different bundle structure
    if platform == Platform.MAC_OS:
        framework_path /= "Resources"
    
    for bundle_name in bundle_names:
        bundle_path = built_products_dir / f"{bundle_name}.bundle"

        if not bundle_path.exists():
            print(f"warning: {bundle_name}.bundle not found at {bundle_path}")
            continue

        bundle_path.copy_into(framework_path)

if __name__ == "__main__":
    main()
