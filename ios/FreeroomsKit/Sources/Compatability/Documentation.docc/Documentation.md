# ``FreeroomsCompatability``

A set of compatability and utility functions for use in other `FreeroomsKit` targets

## Topics

### Loading Images

Contains uility functions for image loading in a platform-independent way.

- ``PlatformImage``
- ``SwiftUICore/Image/init(platformImage:)``
- ``UIKit/UIImage/loadImage(in:withName:)``
- ``AppKit/NSImage/loadImage(in:withName:)``

### Generating Thumbnails

Unified API for generating thumbnails across platforms. 
`NSImage` and `CGImage` both use the `ImageIO` framework directly to generate thumbnails.
Prefer to use `@concurrent` alternatives unless already running on the global concurrent executor.

- ``UIKit/UIImage/createThumbnail(maxPixelSize:)``
- ``UIKit/UIImage/createThumbnailSync(maxPixelSize:)``
- ``UIKit/UIImage/createThumbnail(from:maxPixelSize:)-(Data,_)``
- ``UIKit/UIImage/createThumbnail(from:maxPixelSize:)-(URL,_)``
- ``UIKit/UIImage/createThumbnailSync(from:maxPixelSize:)-(Data,_)``
- ``UIKit/UIImage/createThumbnailSync(from:maxPixelSize:)-(URL,_)``
- ``AppKit/NSImage/createThumbnail(maxPixelSize:)``
- ``AppKit/NSImage/createThumbnailSync(maxPixelSize:)``
- ``AppKit/NSImage/createThumbnail(from:maxPixelSize:)-(Data,_)``
- ``AppKit/NSImage/createThumbnail(from:maxPixelSize:)-(URL,_)``
- ``AppKit/NSImage/createThumbnailSync(from:maxPixelSize:)-(Data,_)``
- ``AppKit/NSImage/createThumbnailSync(from:maxPixelSize:)-(URL,_)``
- ``CoreGraphics/CGImage/createThumbnail(from:maxPixelSize:)-(Data,_)``
- ``CoreGraphics/CGImage/createThumbnail(from:maxPixelSize:)-(URL,_)``
- ``CoreGraphics/CGImage/createThumbnailSync(from:maxPixelSize:)-(Data,_)``
- ``CoreGraphics/CGImage/createThumbnailSync(from:maxPixelSize:)-(URL,_)``

### Polyfills

Some functionality isn't available until very new OS releases,
so they are replicated here.

- ``RandomAccessEnumeratedCollection``
- ``Swift/RandomAccessCollection/polyfillEnumerated()``
<!--- ``TabDescribing``-->
<!--- ``TabDescriptor``-->
  
### ViewModifiers

Additional `SwiftUI` utility `ViewModifier`s

- ``SwiftUICore/View/onFirstAppear(perform:)``

### CF Support

Utility functions to make using APIs that use `Core Foundation` types easier
and safer.

- ``CoreFoundation/CFError/captureAndThrow(_:)``

### Logging

Utility functions for logging

- ``objectLogString(_:)``

### Utility

General utility functions and types

- ``SharedBox``
