import sys
import json
from datetime import datetime
from argparse import ArgumentParser
from typing import Any, TypeGuard, cast

# MARK: - Config

SUPPORTED_MODELS: list[str] = [
    "Building",
    "Room",
]

MODEL_PROPERTY_ORDER: dict[str, list[str]] = {
    "Building": [
        "name",
        "id",
        "latitude",
        "longitude",
        "aliases",
        "numberOfAvailableRooms",
        "overallRating",
    ],
    "Room": [
        "abbreviation",
        "accessibility",
        "audioVisual",
        "buildingId",
        "capacity",
        "floor",
        "id",
        "infoTechnology",
        "latitude",
        "longitude",
        "microphone",
        "name",
        "school",
        "seating",
        "usage",
        "service",
        "writingMedia",
        "status",
        "endTime",
        "overallRating",
    ],
}

# MARK: - Main

def main() -> None:

    # MARK: Arguments
    argument_parser = ArgumentParser()

    argument_parser.add_argument(
        "-m", "--model", 
        required=True,
        choices=SUPPORTED_MODELS,
        help="The model type to to generate a preview data file for"
    )

    argument_parser.add_argument(
        "-i", "--input",
        required=False,
        default=None,
        help="The file to read from. Defaults to stdin."
    )

    argument_parser.add_argument(
        "-o", "--output",
        required=False,
        default=None,
        help="The file to write to. Defaults to stdout."
    )

    options = argument_parser.parse_args()
    model = options.model
    input_file = options.input
    output_file = options.output

    # MARK: Reading input

    if input_file is not None:
        with open(input_file, "r") as f:
            input = json.load(f)
    else:
        input = json.load(sys.stdin)
    if not is_json_object_list(input):
        raise RuntimeError("Input data must be a list of json objects.")

    # MARK: File Generation
    contents = generate_file(model, input)

    # MARK: Writing File
    if output_file is not None:
        with open(output_file, "w") as f:
            f.write(contents)
    else:
        print(contents)

def generate_file(model: str, input: list[dict[str, Any]]) -> str:
    unavailable_message = "Preview data is not available. Define FREEROOMS_INCLUDE_PREVIEW_DATA to include."
    return f"""{generate_header(model)}

extension {model} {{

  #if FREEROOMS_INCLUDE_PREVIEW_DATA
  /// A collection of preview ``{model}``s
  ///
  /// These rooms represent a snapshot of real ``{model}``s at a specific point in time.
  /// Use this property for offline previews and testing.
  ///
  /// - Warning:
  ///   Do not use this property in shipping code, only for testing and previews.
  ///   It is **not guaranteed to exist** when building the shipping application.
  public static let previewData: [{model}] = {{
    return {generate_array_str(model, input)}
  }}()
  #else
  @available(*, unavailable, message: "{unavailable_message}")
  public static var previewData: [{model}] {{
    preconditionFailure("{unavailable_message}")
  }}
  #endif

}}
"""

# MARK: - Utility

def is_json_object_list(o: Any) -> TypeGuard[list[dict[str, Any]]]:
    """
    Checks if the provided object is a list of json objects
    """

    if not isinstance(o, list):
        return False
    for e in cast(list[Any], o):
        if not isinstance(e, dict):
            return False
        for k in cast(dict[Any, Any], e):
            if not isinstance(k, str):
                return False

    return True

def generate_header(model: str) -> str:
    return f"""//
//  {model}+PreviewData.swift
//  FreeroomsModels
//
//  Generated {datetime.now().strftime("%d/%m/%Y")}
//

//
//  This file was automatically generated and should not be edited.
//"""

def generate_array_str(model: str, objects: list[dict[str, Any]]) -> str:
    key_order = MODEL_PROPERTY_ORDER[model]

    buffer = "[\n"
    for object in objects:
        buffer += f"      {model}(\n"
        for key in key_order:
            if key not in object:
                continue
            buffer += f"        {key}: {swift_value_rep(model, key, object[key])},\n"
        buffer += "      ),\n"
    buffer += "    ]"

    return buffer

def swift_value_rep(model: str, key: str, value: Any) -> str:

    # Check if the key requires special handling
    if model == "Room" and key == "status":
        return f".{value}"

    if isinstance(value, str):
        return f"\"{value.replace("\n", "\\n")}\""
    
    if isinstance(value, list):
        res = "["
        for e in cast(list[Any], value):
            res += f"{swift_value_rep(model, key, e)}, "
        res += "]"
        return res
    
    return str(value)

if __name__ == "__main__":
    main()
