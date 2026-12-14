import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
// 64x48 düz renkli JPEG; ImageIO ile EXIF tarih + GPS (Lizbon) yazar.
// İsteğe bağlı ikinci argüman EXIF yönü (1-8), ör. 6 = telefon dik tutulmuş.
let out = URL(fileURLWithPath: CommandLine.arguments[1])
let w = 64, h = 48
let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
  space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
ctx.setFillColor(red: 0.78, green: 0.26, blue: 0.17, alpha: 1)
ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
let img = ctx.makeImage()!
let dest = CGImageDestinationCreateWithURL(out as CFURL, UTType.jpeg.identifier as CFString, 1, nil)!
var props: [CFString: Any] = [
  kCGImagePropertyExifDictionary: [kCGImagePropertyExifDateTimeOriginal: "2026:09:14 23:32:05"],
  kCGImagePropertyTIFFDictionary: [kCGImagePropertyTIFFMake: "Apple", kCGImagePropertyTIFFModel: "iPhone 15"],
  kCGImagePropertyGPSDictionary: [
    kCGImagePropertyGPSLatitude: 38.7077, kCGImagePropertyGPSLatitudeRef: "N",
    kCGImagePropertyGPSLongitude: 9.1368, kCGImagePropertyGPSLongitudeRef: "W"],
]
if CommandLine.arguments.count > 2, let o = Int(CommandLine.arguments[2]) {
  props[kCGImagePropertyOrientation] = o
}
CGImageDestinationAddImage(dest, img, props as CFDictionary)
print(CGImageDestinationFinalize(dest))
