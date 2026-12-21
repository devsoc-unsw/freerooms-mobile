# Data

## Fetching data from the server

Instead of using `LLDB` to extract data the running application, use the `ServicesCLI` target in order get data.

To fetch building data:
```bash
swift run ServicesCLI \
    --model-type Building \
    --output-path "./data/preview_buildings.json"
```

To fetch room data:
```bash
swift run ServicesCLI \
    --model-type Room \
    --output-path "./data/preview_rooms.json"
```

## Generating preview sources

Use the `convert_preview_data.py` script to turn data into `.swift` source files. Below are some usage examples (assuming running from **package** root):

To generate buildings:
```bash
python3 ./scripts/convert_preview_data.py \
    --model Building \
    --input "./data/preview_buildings.json" \
    --output "./Sources/Models/Buildings/Building+PreviewData.swift"
```

To generate rooms:
```bash
python3 ./scripts/convert_preview_data.py \
    --model Room \
    --input "./data/preview_rooms.json" \
    --output "./Sources/Models/Rooms/Room+PreviewData.swift"
```
