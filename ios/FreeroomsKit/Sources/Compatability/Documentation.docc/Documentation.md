# ``FreeroomsCompatability``

A set of compatability and utility functions for use in other `FreeroomsKit` targets

## Topics

### Image Handling

Contains uility functions for image loading and thumbnail generation
in a platform-independent way.

- ``PlatformImage``
- ``SwiftUICore/Image/init(platformImage:)``
- ``UIKit/UIImage/loadImage(in:withName:)``
- ``UIKit/UIImage/createThumbnail(maxPixelSize:)``
- ``UIKit/UIImage/createThumbnail(from:maxPixelSize:)``
- ``UIKit/UIImage/createThumbnailSync(maxPixelSize:)``
- ``UIKit/UIImage/createThumbnailSync(from:maxPixelSize:)``
- ``AppKit/NSImage/loadImage(in:withName:)``
- ``AppKit/NSImage/createThumbnail(maxPixelSize:)``
- ``AppKit/NSImage/createThumbnail(from:maxPixelSize:)``
- ``AppKit/NSImage/createThumbnailSync(maxPixelSize:)``
- ``AppKit/NSImage/createThumbnailSync(from:maxPixelSize:)``
- ``CoreGraphics/CGImage/createThumbnail(from:maxPixelSize:)-(Data,_)``
- ``CoreGraphics/CGImage/createThumbnail(from:maxPixelSize:)-(URL,_)``
- ``CoreGraphics/CGImage/createThumbnailSync(from:maxPixelSize:)-(Data,_)``
- ``CoreGraphics/CGImage/createThumbnailSync(from:maxPixelSize:)-(URL,_)``

### Polyfills

Some functionality isn't available until very new OS releases,
so they are replicated here.

- ``RandomAccessEnumeratedCollection``
- ``Swift/RandomAccessCollection/polyfillEnumerated()``

### CF Support

Utility functions to make using APIs that use `Core Foundation` types easier
and safer.

- ``CoreFoundation/CFError/captureAndThrowError(_:)``

### Logging

Utility functions for logging

- ``objectLogString(_:)``
