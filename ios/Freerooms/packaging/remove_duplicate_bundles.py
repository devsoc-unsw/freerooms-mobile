#! /usr/bin/env python3

from config import Config, Platform, get_bundles
from pathlib import Path
import shutil

def main() -> None:
    config = Config.from_env()
    bundles = get_bundles()
    remove_duplicate_bundles(config, bundles)

def remove_duplicate_bundles(
    config: Config,
    bundles: dict[str,list[str]],
) -> None:
    built_products_dir = config.built_products_dir
    platform = config.platform
    executable_folder_path = config.executable_folder_path
    assert built_products_dir is not None
    assert platform is not None
    assert executable_folder_path is not None

    # Collect all accounted for bundles
    bundle_set: set[str] = set()
    for bundle_list in bundles.values():
        for bundle in bundle_list:
            bundle_set.add(f"{bundle}.bundle")

    def remove_bundles_from_resources(resources_dir: Path) -> None:
        for bundle in resources_dir.glob('*.bundle'):
            if bundle.name in bundle_set:
                shutil.rmtree(bundle)

    def remove_bundles(root_dir: Path) -> None:

        # Handle plugins if they exist
        plugin_dir = root_dir / "PlugIns"
        if plugin_dir.exists():
            if platform == Platform.MAC_OS:
                for plugin in plugin_dir.iterdir():
                    remove_bundles(plugin / "Contents")
            else:
                for plugin in plugin_dir.iterdir():
                    remove_bundles(plugin)

        # On macOS, resources have their own directory
        if platform == Platform.MAC_OS:
            remove_bundles_from_resources(root_dir / "Resources")
        else:
            remove_bundles_from_resources(root_dir)

    # Start at application root
    if platform == Platform.MAC_OS:
        remove_bundles(built_products_dir / executable_folder_path / "..")
    else:
        remove_bundles(built_products_dir / executable_folder_path)

if __name__ == "__main__":
    main()
