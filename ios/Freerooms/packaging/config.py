from typing import Any, TypeGuard, cast
from pathlib import Path
from enum import Enum
import os
import json

class Action(Enum):
    BUILD = "build"
    CLEAN = "clean"
    INSTALL = "install"
    DOCBUILD = "docbuild"

    @staticmethod
    def from_str(s: str) -> Action:
        match s:
            case "build":
                return Action.BUILD
            case "clean":
                return Action.CLEAN
            case "install":
                return Action.INSTALL
            case "docbuild":
                return Action.DOCBUILD
            case _:
                raise RuntimeError(f"Unknown action: {s}")

class Platform(Enum):
    IOS = "iphoneos"
    IOS_SIMULATOR = "iphonesimulator"
    MAC_OS = "macosx"
    TV_OS = "appletvos"
    WATCH_OS = "watchos"
    WATCH_OS_SIMULATOR = "watchsimulator"
    VISION_OS = "xros"
    VISION_OS_SIMULATOR = "xrsimulator"
    DRIVER_KIT = "driverkit"

    @staticmethod
    def from_str(s: str) -> Platform:
        match s:
            case "iphoneos":
                return Platform.IOS
            case "iphonesimulator":
                return Platform.IOS_SIMULATOR
            case "macosx":
                return Platform.MAC_OS
            case "appletvos":
                return Platform.TV_OS
            case "watchos":
                return Platform.WATCH_OS
            case "watchsimulator":
                return Platform.WATCH_OS_SIMULATOR
            case "xros":
                return Platform.VISION_OS
            case "xrsimulator":
                return Platform.VISION_OS_SIMULATOR
            case "driverkit":
                return Platform.DRIVER_KIT
            case _:
                raise RuntimeError(f"Unknown platform name: {s}")

class Config():
    __product_name: str | None
    __built_products_dir: Path | None
    __action: Action | None
    __platform: Platform | None
    __executable_folder_path: Path | None

    def __init__(
        self,
        product_name: str | None = None,
        built_products_dir: Path | None = None,
        action: Action | None = None,
        platform: Platform | None = None,
        executable_folder_path: Path | None = None,
    ):
        self.__product_name = product_name
        self.__built_products_dir = built_products_dir
        self.__action = action
        self.__platform = platform
        self.__executable_folder_path = executable_folder_path

    @property
    def product_name(self) -> str | None:
        """
        `PRODUCT_NAME`
        """
        return self.__product_name
    
    @property
    def built_products_dir(self) -> Path | None:
        """
        `BUILT_PRODUCTS_DIR`
        """
        return self.__built_products_dir

    @property
    def action(self) -> Action | None:
        """
        `ACTION`
        """
        return self.__action

    @property
    def platform(self) -> Platform | None:
        """
        `PLATFORM_NAME`
        """
        return self.__platform

    @property
    def executable_folder_path(self) -> Path | None:
        """
        `EXECUTABLE_FOLDER_PATH`
        """
        return self.__executable_folder_path

    @staticmethod
    def from_env(env: dict[str, str] | None = None) -> Config:
        """
        Create a configuration from environment variables
        """

        if env is None:
            env = dict(os.environ)

        def path_or_none(s: str | None) -> Path | None:
            if s is None:
                return None
            return Path(s)

        def action_or_none(s: str | None) -> Action | None:
            if s is None:
                return None
            return Action.from_str(s)

        def platform_or_none(s: str | None) -> Platform | None:
            if s is None:
                return None
            return Platform.from_str(s)

        product_name            = env.get("PRODUCT_NAME")
        built_products_dir      = path_or_none(env.get("BUILT_PRODUCTS_DIR"))
        action                  = action_or_none(env.get("ACTION"))
        platform_name           = platform_or_none(env.get("PLATFORM_NAME"))
        executable_folder_path  = path_or_none(env.get("EXECUTABLE_FOLDER_PATH"))

        return Config(
            product_name, 
            built_products_dir, 
            action, 
            platform_name, 
            executable_folder_path
        )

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
