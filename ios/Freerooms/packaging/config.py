from pathlib import Path
from enum import Enum
import os

class Action(Enum):
    BUILD = "build"
    CLEAN = "clean"
    INSTALL = "install"

    @staticmethod
    def from_str(s: str) -> Action:
        match s:
            case "build":
                return Action.BUILD
            case "clean":
                return Action.CLEAN
            case "install":
                return Action.INSTALL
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

    def __init__(
        self,
        product_name: str | None = None,
        built_products_dir: Path | None = None,
        action: Action | None = None,
        platform: Platform | None = None,
    ):
        self.__product_name = product_name
        self.__built_products_dir = built_products_dir
        self.__action = action
        self.__platform = platform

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

    @staticmethod
    def from_env(env: dict[str, str] | None = None) -> Config:
        """
        Create a configuration from environment variables
        """

        if env is None:
            env = dict(os.environ)

        product_name = env.get("PRODUCT_NAME")
        built_products_dir = Config.__path_or_none(env.get("BUILT_PRODUCTS_DIR"))
        action = Config.__action_or_none(env.get("ACTION"))
        platform_name = Config.__platform_name_or_none(env.get("PLATFORM_NAME"))

        return Config(product_name, built_products_dir, action, platform_name)

    @staticmethod
    def __path_or_none(s: str | None) -> Path | None:
        if s is None:
            return None
        return Path(s)

    @staticmethod
    def __action_or_none(s: str | None) -> Action | None:
        if s is None:
            return None
        return Action.from_str(s)

    @staticmethod
    def __platform_name_or_none(s: str | None) -> Platform | None:
        if s is None:
            return None
        return Platform.from_str(s)
