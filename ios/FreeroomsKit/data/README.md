# Data

## Generating preview sources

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
