#! /usr/bin/env python3

from config import Config, Action, Platform, get_bundles
import sys

def main() -> None:
    framework = sys.argv[1]
    config = Config.from_env()
    bundles = get_bundles()[framework]
    move_bundles_to_framework(config, framework, bundles)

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
        bundle_name += ".bundle"
        bundle_path = built_products_dir / bundle_name

        if not bundle_path.exists():
            print(f"warning: {bundle_name} not found at {bundle_path}")
            continue

        if not (framework_path / bundle_name).exists():
            bundle_path.copy_into(framework_path)

if __name__ == "__main__":
    main()
